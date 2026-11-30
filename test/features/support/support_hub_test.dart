import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/support/data/models/business_hours.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_call_ring.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/data/support_repository.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_search.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_ticket_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_call_ring_card.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_contact_card.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_ticket_tile.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../profile/account_test_kit.dart';
import 'support_fakes.dart';

// Yordam qo'shimchalari (2026-11-23, web `SupportHub` / `SupportChat`): ish
// vaqti belgisi (`GET /calendar/business-hours`), «Qo'ng'iroq qilish», suhbatlar
// ichida qidiruv va murojaat ichidagi operator qo'ng'irog'i kartasi
// (`support.call_created` → «Qo'shilish»; `call.ended` / `participant_joined`
// yoki qo'ng'iroq holati — yopiladi).

Map<String, dynamic> _callEvent({
  String ticket = 't1',
  String call = 'c1',
  String status = 'ringing',
  String type = 'video',
}) => {
  'event': 'support.call_created',
  'ticket_id': ticket,
  'message': {
    'call_id': call,
    'room_id': 'room-9',
    'call': {'id': call, 'call_type': type, 'status': status},
  },
};

void main() {
  group('BusinessHours', () {
    test('reads days, hours and flags; odd values fall back', () {
      final at = DateTime.utc(2026, 11, 23, 5);
      final bh = BusinessHours.fromJson({
        'timezone': 'Asia/Tashkent',
        'working_days': [
          'monday',
          {'day': 'Tue'},
          'wed',
          {'day': 'thursday', 'closed': true},
          'fri',
        ],
        'hours': {'from': '08:30', 'to': '18:00'},
        'current': {'is_working_day': true, 'is_business_hours': false},
        'server_time': '2026-11-23T10:00:00+05:00',
      }, fetchedAt: at);
      expect(bh.days, [1, 2, 3, 5]);
      expect(bh.start, '08:30');
      expect(bh.end, '18:00');
      expect(bh.isWorkingDay, isTrue);
      expect(bh.isWorkingTime, isFalse);
      expect(bh.serverNow, DateTime.utc(2026, 11, 23, 5));
      final odd = BusinessHours.fromJson({
        'days': [1, 2, 3],
        'start': '25:00',
        'end': 'x',
        'server_time': '2026-11-23T10:00:00',
        'status': 'open',
      }, fetchedAt: at);
      expect(odd.days, BusinessHours.fallback.days, reason: 'numeric days are ambiguous');
      expect(odd.start, '09:00');
      expect(odd.end, '19:00');
      expect(odd.serverNow, isNull, reason: 'a naive timestamp is ignored');
      expect(odd.isWorkingTime, isTrue);
    });

    test('status in Tashkent time (UTC+5): open, closed, day off', () {
      const bh = BusinessHours.fallback;
      // Dushanba 2026-11-23.
      expect(businessStatusOf(bh, DateTime.utc(2026, 11, 23, 5)), BusinessStatus.open); // 10:00
      expect(businessStatusOf(bh, DateTime.utc(2026, 11, 23, 3, 59)), BusinessStatus.closed); // 08:59
      expect(businessStatusOf(bh, DateTime.utc(2026, 11, 23, 14)), BusinessStatus.closed); // 19:00
      expect(businessStatusOf(bh, DateTime.utc(2026, 11, 22, 6)), BusinessStatus.dayOff); // yakshanba
      expect(businessStatusOf(bh, DateTime.utc(2026, 11, 28, 6)), BusinessStatus.open); // shanba 11:00
    });

    test('fresh server flags that disagree win for 30 minutes', () {
      final fetched = DateTime.utc(2026, 11, 23, 5); // dushanba 10:00
      final bh = BusinessHours.fromJson({'is_working_day': false, 'is_business_hours': false}, fetchedAt: fetched);
      expect(businessStatusOf(bh, fetched.add(const Duration(minutes: 5))), BusinessStatus.dayOff);
      expect(businessStatusOf(bh, fetched.add(const Duration(minutes: 31))), BusinessStatus.open);
    });

    test('schedule text: a run of days or a list', () {
      final l = kitL10n('uz');
      expect(supportScheduleText(l, BusinessHours.fallback), l.supportHoursSchedule('Du–Sha', '09:00', '19:00'));
      expect(
        supportScheduleText(l, const BusinessHours(days: [1, 3, 5])),
        l.supportHoursSchedule('Du, Cho, Ju', '09:00', '19:00'),
      );
    });
  });

  group('call ring model', () {
    test('support.call_created, directly or inside a notification', () {
      final r = SupportCallRing.fromEvent(_callEvent())!;
      expect((r.ticketId, r.callId, r.roomId, r.isVideo), ('t1', 'c1', 'room-9', true));
      final n = SupportCallRing.fromEvent({
        'event': 'notification.created',
        'notification': {
          'data': {
            'event': 'support.call_created',
            'ticket': {'id': 't2'},
            'call_id': 'c2',
            'room_id': 'room-2',
            'call': {'call_type': 'audio'},
          },
        },
      })!;
      expect((n.ticketId, n.callId, n.isVideo), ('t2', 'c2', false));
      expect(SupportCallRing.fromEvent({'event': 'support.ticket_message', 'ticket_id': 't1'}), isNull);
      expect(SupportCallRing.fromEvent({'event': 'support.call_created', 'ticket_id': 't1'}), isNull);
    });

    test('closing events and the call check', () {
      final r = SupportCallRing.fromEvent(_callEvent())!;
      expect(r.closedBy({'event': 'call.ended', 'call_id': 'c1'}), isTrue);
      expect(
        r.closedBy({
          'event': 'call.participant_joined',
          'call': {'id': 'c1'},
        }),
        isTrue,
      );
      expect(
        r.closedBy({
          'event': 'call.updated',
          'call': {'id': 'c1', 'status': 'missed'},
        }),
        isTrue,
      );
      expect(r.closedBy({'event': 'call.ended', 'call_id': 'other'}), isFalse);
      expect(r.closedBy({'event': 'call.updated', 'call_id': 'c1', 'status': 'ringing'}), isFalse);
      expect(SupportCallCheck.fromJson({'status': 'ended'}, 'me').closesRing, isTrue);
      expect(
        SupportCallCheck.fromJson({
          'call': {
            'status': 'active',
            'participants': [
              {'user_id': 'me', 'status': 'joined'},
            ],
          },
        }, 'me').closesRing,
        isTrue,
      );
      expect(
        SupportCallCheck.fromJson({
          'status': 'ringing',
          'participants': [
            {
              'user': {'id': 'me'},
              'status': 'invited',
            },
          ],
        }, 'me').closesRing,
        isFalse,
      );
      expect(SupportCallCheck.fromJson({'status': 'ringing'}, 'me').closesRing, isFalse);
    });
  });

  group('search', () {
    test('title, last message, work id, category label and operator; every word', () {
      final t = SupportTicket.fromJson(
        ticketJson('t1', subject: 'Karta ishlamayapti', lastMessage: 'Tekshiryapmiz', operatorName: 'Dilshod'),
      );
      expect(supportTicketMatches(t, ''), isTrue);
      expect(supportTicketMatches(t, 'KARTA'), isTrue);
      expect(supportTicketMatches(t, 'sup-t1'), isTrue);
      expect(supportTicketMatches(t, "to'lov", categoryLabel: 'To‘lov'), isTrue);
      expect(supportTicketMatches(t, 'dilshod karta'), isTrue);
      expect(supportTicketMatches(t, 'dilshod tarif'), isFalse);
    });
  });

  group('screens', () {
    late FakeSupportApi api;
    late FakeUserSocket socket;

    List<Override> overrides() => [
      sessionProvider.overrideWith(() => KitSession()),
      userSocketProvider.overrideWithValue(socket),
      supportRepositoryProvider.overrideWithValue(SupportRepository(api)),
    ];

    setUp(() {
      api = FakeSupportApi();
      socket = FakeUserSocket();
    });

    testWidgets('list: contact card with hours and the hotline; search narrows, no match → clear', (tester) async {
      final l = kitL10n('uz');
      api.ticketRows.addAll([
        ticketJson('t1', subject: 'Karta ishlamayapti', at: '2026-11-12T09:00:00Z'),
        ticketJson(
          't2',
          subject: 'Tarif savoli',
          status: 'resolved',
          category: 'subscription',
          at: '2026-11-11T09:00:00Z',
        ),
      ]);
      await pumpAccount(tester, const SupportScreen(), overrides: overrides(), height: 1400);
      expect(find.byType(SupportContactCard), findsOneWidget);
      expect(find.text(l.supportCallCenter), findsOneWidget);
      expect(find.text(l.supportHoursSchedule('Du–Sha', '09:00', '19:00')), findsOneWidget);
      expect(find.textContaining('+998'), findsOneWidget);
      expect(find.text(l.supportCallUs), findsOneWidget);
      expect(find.byType(SupportTicketTile), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'tarif');
      await tester.pumpAndSettle();
      expect(find.byType(SupportTicketTile), findsOneWidget);
      expect(find.text('Tarif savoli'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'mavjud emas');
      await tester.pumpAndSettle();
      expect(find.text(l.supportSearchEmptyTitle), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, l.supportSearchClear));
      await tester.pumpAndSettle();
      expect(find.byType(SupportTicketTile), findsNWidgets(2));
      await closeAccount(tester);
    });

    testWidgets('ticket: an operator call shows the card; join → join-token → call; ended → card gone', (tester) async {
      final l = kitL10n('uz');
      api.details['t1'] = ticketJson('t1', subject: 'Karta ishlamayapti', status: 'claimed', operatorName: 'Dilshod');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      await pumpAccount(tester, const SupportTicketScreen(ticketId: 't1'), overrides: overrides(), height: 1200);
      expect(find.text(l.supportCallIncoming), findsNothing);

      // Boshqa murojaatning qo'ng'irog'i — karta yo'q.
      socket.frames.add(_callEvent(ticket: 't9'));
      await tester.pumpAndSettle();
      expect(find.text(l.supportCallIncoming), findsNothing);

      socket.frames.add(_callEvent());
      await tester.pumpAndSettle();
      expect(find.text(l.supportCallIncoming), findsOneWidget);
      expect(find.text(l.supportCallVideo), findsOneWidget);

      // Qo'ng'iroq tugadi — karta yopiladi.
      socket.frames.add({'event': 'call.ended', 'call_id': 'c1'});
      await tester.pumpAndSettle();
      expect(find.text(l.supportCallIncoming), findsNothing);

      // Yana qo'ng'iroq — «Qo'shilish».
      socket.frames.add(_callEvent(call: 'c2', type: 'audio'));
      await tester.pumpAndSettle();
      expect(find.text(l.supportCallAudio), findsOneWidget);
      await tester.tap(find.text(l.supportCallJoin));
      await tester.pumpAndSettle();
      expect(api.callCalls, ['join room-9/c2']);
      expect(find.text(l.supportCallIncoming), findsNothing);
      final container = ProviderScope.containerOf(tester.element(find.byType(SupportTicketScreen)));
      final active = container.read(activeCallProvider);
      expect(active?.session.sessionId, 'c2');
      expect(active?.session.roomId, 'room-9');
      expect(active?.session.token, 'token-1');
      await closeAccount(tester);
    });

    testWidgets('ring card: on resume the call check closes it when I am no longer invited', (tester) async {
      final l = kitL10n('uz');
      api.details['t1'] = ticketJson('t1', status: 'claimed');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      api.callBody = {
        'status': 'active',
        'participants': [
          {'user_id': 'me', 'status': 'joined'},
        ],
      };
      await pumpAccount(tester, const SupportTicketScreen(ticketId: 't1'), overrides: overrides(), height: 1200);
      socket.frames.add(_callEvent());
      await tester.pumpAndSettle();
      expect(find.text(l.supportCallIncoming), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(api.callCalls, ['call room-9/c1']);
      expect(find.text(l.supportCallIncoming), findsNothing);
      await closeAccount(tester);
    });

    testWidgets('ring card: "×" hides it', (tester) async {
      final l = kitL10n('uz');
      api.details['t1'] = ticketJson('t1', status: 'claimed');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      await pumpAccount(tester, const SupportTicketScreen(ticketId: 't1'), overrides: overrides(), height: 1200);
      socket.frames.add(_callEvent());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l.supportCallDismiss));
      await tester.pumpAndSettle();
      expect(find.byType(SupportCallRingCard), findsOneWidget);
      expect(find.text(l.supportCallIncoming), findsNothing);
      await closeAccount(tester);
    });

    group('layout', () {
      setUpAll(loadPreviewFonts);
      for (final width in kitWidths) {
        for (final lang in kitLangs) {
          for (final scale in kitScales) {
            testWidgets('support list and ring card are whole ($width pt, $lang, ×$scale)', (tester) async {
              api.ticketRows.addAll([
                ticketJson(
                  't1',
                  subject: 'Karta ishlamayapti',
                  status: 'waiting_operator',
                  priority: 'high',
                  unread: 2,
                ),
                ticketJson('t2', subject: 'Tarif savoli', status: 'resolved', category: 'subscription'),
              ]);
              final height = 1800 * scale + 600;
              await pumpAccount(
                tester,
                const SupportScreen(),
                overrides: overrides(),
                width: width,
                height: height,
                lang: lang,
                scale: scale,
              );
              expectNothingCut(tester, 'list $width $lang ×$scale');
              expectTapTargets(tester, 'list');
              await closeAccount(tester);

              api.details['t1'] = ticketJson('t1', status: 'claimed', operatorName: 'Dilshod Rahimov');
              api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
              await pumpAccount(
                tester,
                const SupportTicketScreen(ticketId: 't1'),
                overrides: overrides(),
                width: width,
                height: height,
                lang: lang,
                scale: scale,
              );
              socket.frames.add(_callEvent());
              await tester.pumpAndSettle();
              expectNothingCut(tester, 'ring $width $lang ×$scale');
              expectTapTargets(tester, 'ring');
              await closeAccount(tester);
            });
          }
        }
      }

      testWidgets('dark theme', (tester) async {
        api.ticketRows.add(ticketJson('t1', subject: 'Karta ishlamayapti'));
        await pumpAccount(
          tester,
          const SupportScreen(),
          overrides: overrides(),
          dark: true,
          width: 320,
          height: 2400,
          scale: 1.3,
        );
        expectNothingCut(tester, 'dark');
        await closeAccount(tester);
      });
    });
  });
}
