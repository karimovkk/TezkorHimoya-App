import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/ui/assigned_urgent_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_urgent_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_view.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Tezkor so'rovlar (2026-11-21, advokat v3 "A"): alohida ro'yxat (kapsula
// filtr va ish kartalari) va so'rov sahifasi (ish kartasi, bitta asosiy amal,
// kapsulalar). Tarmoq — soxta ApiClient.

String _at(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, dynamic> _live() => {
  'id': 'u-live',
  'service_kind': 'express_video_consultation',
  'status': 'meeting_active',
  'client': {'id': 'c-1', 'name': 'Bobur Rasulov', 'phone': '+998935550011', 'phone_visible': true},
  'payload': {
    'work_id': 'LGT-1',
    'call_channel': 'audio',
    'secure_chat_room_id': 'room-1',
    'meeting_call_id': 'call-1',
    'price': 150000,
    'status_history': [
      {'from': 'scheduled', 'to': 'meeting_active', 'changed_at': _at(const Duration(minutes: -4))},
    ],
  },
};

Map<String, dynamic> _scheduled() => {
  'id': 'u-sched',
  'service_kind': 'video_consultation',
  'status': 'scheduled',
  'client': {'id': 'c-2', 'name': 'Nodira Saidova'},
  'payload': {'work_id': 'LGT-2', 'secure_chat_room_id': 'room-2', 'scheduled_at': _at(const Duration(hours: 3))},
};

Map<String, dynamic> _chat() => {
  'id': 'u-chat',
  'service_kind': 'chat_consultation',
  'status': 'in_progress',
  'client': {'id': 'c-3', 'name': 'Aziz', 'phone': '+998901112233', 'phone_visible': true},
  'can_manage': false,
  'payload': {
    'work_id': 'LGT-3',
    'channel': 'chat',
    'need': "Ish joyidan bo'shatishdi",
    'secure_chat_room_id': 'room-3',
  },
};

Map<String, dynamic> _done() => {
  'id': 'u-done',
  'service_kind': 'second_opinion_single',
  'status': 'completed',
  'client': {'id': 'c-4', 'name': 'Shoira'},
  'payload': {'work_id': 'LGT-4', 'result_summary': 'Apellyatsiya uchun asos bor'},
};

Map<String, dynamic> _cancelled() => {
  'id': 'u-cancel',
  'service_kind': 'traffic_accident_consultation',
  'status': 'cancelled',
  'client': {'id': 'c-5', 'name': 'Ulug\'bek'},
  'payload': {'work_id': 'LGT-5', 'cancel_reason': "Mijoz so'rovni bekor qildi"},
};

FakeWorkApi _api({Map<String, WorkRoute> extra = const {}}) => FakeWorkApi({
  'GET /urgent-advokat/requests/assigned': (_, _) => {
    'items': [_done(), _chat(), _cancelled(), _scheduled(), _live()],
  },
  for (final r in [_live(), _scheduled(), _chat(), _done(), _cancelled()])
    'GET /urgent-advokat/requests/${r['id']}': (_, _) => r,
  ...extra,
});

/// Taymerlar har soniyada yangilanadi — pumpAndSettle o'rniga kadrlar.
Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget screen,
  FakeWorkApi api, {
  List<String> hidden = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 2600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(appHarness(screen, overrides: workOverrides(api, hidden: hidden)));
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(screen.runtimeType)));
}

void main() {
  group('UrgentJobView', () {
    test('lawyer journey: request → meeting → in progress → result; cancelled has no track', () {
      expect(UrgentJobView.step('claimed'), 1);
      expect(UrgentJobView.step('open_pool'), 1);
      expect(UrgentJobView.step('scheduled'), 2);
      expect(UrgentJobView.step('meeting_active'), 3);
      expect(UrgentJobView.step('in_progress'), 3);
      expect(UrgentJobView.step('completed'), 4);
      expect(UrgentJobView.step('cancelled'), 0);
      expect(UrgentJobView.step('expired'), 0);
    });

    test('channel glyph follows the call and the chat; closed and live', () {
      final live = AssignedUrgent.fromJson(_live());
      final chat = AssignedUrgent.fromJson(_chat());
      final sched = AssignedUrgent.fromJson(_scheduled());
      expect(UrgentJobView.channelOf(live), 'audio');
      expect(UrgentJobView.channelOf(chat), 'chat');
      expect(UrgentJobView.channelOf(sched), 'video');
      expect(UrgentJobView.glyphs(live)[2], UrgentJobView.glyphAudio);
      expect(UrgentJobView.glyphs(chat)[2], UrgentJobView.glyphChat);
      expect(UrgentJobView.glyphs(sched), hasLength(4));
      expect(UrgentJobView.live(live), isTrue);
      expect(UrgentJobView.live(chat), isFalse);
      expect(UrgentJobView.closed(AssignedUrgent.fromJson(_done())), isTrue);
      expect(UrgentJobView.closed(AssignedUrgent.fromJson(_cancelled())), isTrue);
      expect(UrgentJobView.closed(chat), isFalse);
    });
  });

  group('list', () {
    testWidgets('capsule filter with counts; active cards first (live on top), closed ones compact', (tester) async {
      final l = await _pump(tester, const SellerUrgentListScreen(), _api());
      final bar = tester.widget<CapsuleFilterBar<UrgentJobFilter>>(find.byType(CapsuleFilterBar<UrgentJobFilter>));
      expect(bar.items.map((i) => i.count), [5, 3, 2]);
      expect(bar.items.map((i) => i.label), [l.commonAll, l.sellerWorkStageActive, l.sellerWorkStageCompleted]);

      final cards = tester.widgetList<UrgentJobCard>(find.byType(UrgentJobCard)).map((c) => c.request.id).toList();
      expect(cards, ['u-live', 'u-sched', 'u-chat'], reason: 'attention order: live meeting, scheduled, in progress');
      expect(find.byType(CaseCompactCard), findsNWidgets(2));
      // Bitta amal: jonli uchrashuvda — kirish, qolganida — chat.
      expect(find.text(l.sellerWorkUrgentJoinMeeting), findsOneWidget);
      expect(find.text(l.sellerWorkOpenChat), findsNWidgets(2));
      expect(find.text(l.sellerKitLiveTitle), findsOneWidget);
      expect(find.text(l.sellerWorkV3UrgentScheduled), findsOneWidget);
      // Eski shovqin yo'q.
      expect(find.text(l.sellerWorkUrgentReadOnly), findsNothing);
      expect(tester.takeException(), isNull);

      final completed = find.descendant(
        of: find.byType(CapsuleFilterBar<UrgentJobFilter>),
        matching: find.text(l.sellerWorkStageCompleted),
      );
      await tester.ensureVisible(completed);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(completed);
      await _frames(tester, 6);
      expect(find.byType(UrgentJobCard), findsNothing);
      expect(find.byType(CaseCompactCard), findsNWidgets(2));
      expect(find.text(l.sellerWorkStatusCancelled), findsOneWidget);
    });

    testWidgets('the section is closed for the account (403): a calm lock, not an error', (tester) async {
      final api = FakeWorkApi({
        'GET /urgent-advokat/requests/assigned': (_, _) => throw ApiError.fromResponse(403, {'detail': 'no'}),
      });
      final l = await _pump(tester, const SellerUrgentListScreen(), api);
      expect(find.text(l.sellerWorkUrgentUnavailable), findsOneWidget);
      expect(find.text(l.commonRetry), findsNothing);
    });

    testWidgets('nothing assigned yet: empty state', (tester) async {
      final api = FakeWorkApi({
        'GET /urgent-advokat/requests/assigned': (_, _) => const {'items': []},
      });
      final l = await _pump(tester, const SellerUrgentListScreen(), api);
      expect(find.text(l.sellerWorkUrgentEmptyTitle), findsOneWidget);
    });

    testWidgets('urgent_jobs hidden by the role policy: lock, no request', (tester) async {
      final api = _api();
      final l = await _pump(tester, const SellerUrgentListScreen(), api, hidden: const ['urgent_jobs']);
      expect(find.text(l.sellerWorkUrgentUnavailable), findsOneWidget);
      expect(api.calls, isEmpty);
    });
  });

  group('page', () {
    testWidgets('chat consultation: "Complete chat" pinned at the bottom, one "Open chat" on the card, masked phone', (
      tester,
    ) async {
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-chat'), _api());
      expect(find.text(l.sellerWorkKindChatConsultation), findsOneWidget, reason: 'the page title');
      expect(find.textContaining('#LGT-3'), findsOneWidget);
      expect(find.byType(CaseStepTrack), findsOneWidget);
      final card = find.byType(UrgentJobCard);
      expect(find.descendant(of: card, matching: find.text(l.sellerWorkOpenChat)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(l.sellerWorkUrgentCompleteChat)), findsNothing);
      // Bosqich amali — pastki panelda (buyurtma sahifasidagidek), asosiy tugma.
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.bottomNavigationBar, isNotNull);
      expect(find.widgetWithText(FilledButton, l.sellerWorkUrgentCompleteChat), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinMeeting), findsNothing);
      expect(find.text(l.sellerWorkUrgentReadOnly), findsNothing);
      expect(find.byType(InfoCapsule), findsNWidgets(2));

      // Telefon faqat yashirilgan ko'rinishda (kapsula ichida).
      await tester.tap(find.text(l.sellerWorkV3UrgentDetails));
      await _frames(tester, 6);
      expect(find.text('+998 90 *** ** 33'), findsOneWidget);
      expect(find.text('+998901112233'), findsNothing);
      expect(find.text("Ish joyidan bo'shatishdi"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('complete chat: summary in a bottom sheet (no dialog) → POST with the summary', (tester) async {
      final api = _api(
        extra: {'POST /urgent-advokat/requests/u-chat/chat/complete': (_, _) => const <String, dynamic>{}},
      );
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-chat'), api);
      await tester.tap(find.text(l.sellerWorkUrgentCompleteChat));
      await _frames(tester, 6);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentCompleteConfirm), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Maslahat berildi  ');
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(FilledButton)));
      await _frames(tester, 10);
      expect(api.count('POST /urgent-advokat/requests/u-chat/chat/complete'), 1);
      expect(api.bodies['POST /urgent-advokat/requests/u-chat/chat/complete'], {'summary': 'Maslahat berildi'});
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkUrgentCompleted), findsOneWidget);
    });

    testWidgets('complete chat refused (403): the sheet closes, the button hides, the reason shows', (tester) async {
      final api = _api(
        extra: {
          'POST /urgent-advokat/requests/u-chat/chat/complete': (_, _) =>
              throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
        },
      );
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-chat'), api);
      await tester.tap(find.text(l.sellerWorkUrgentCompleteChat));
      await _frames(tester, 6);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(FilledButton)));
      await _frames(tester, 10);
      expect(api.count('POST /urgent-advokat/requests/u-chat/chat/complete'), 1);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkUrgentCompleteChat), findsNothing);
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text("Ruxsat yo'q")), findsOneWidget);
    });

    testWidgets('live meeting: "Join" is the primary action; chat is secondary; join asks for a token', (tester) async {
      // Qo'shilib bo'lmaydigan sessiya — qo'ng'iroq ekrani ochilmaydi, xabar chiqadi.
      final api = _api(
        extra: {'GET /secure-chats/room-1/calls/call-1/join-token': (_, _) => const <String, dynamic>{}},
      );
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-live'), api);
      expect(find.widgetWithText(FilledButton, l.sellerWorkUrgentJoinMeeting), findsOneWidget);
      expect(find.text(l.sellerKitLiveTitle), findsOneWidget);
      expect(find.text(l.sellerWorkOpenChat), findsOneWidget);

      await tester.tap(find.text(l.sellerWorkUrgentJoinMeeting));
      await _frames(tester, 6);
      expect(api.count('GET /secure-chats/room-1/calls/call-1/join-token'), 1);
      expect(find.text(l.sellerWorkUrgentJoinFailed), findsOneWidget);
    });

    testWidgets('a minimized meeting of this request: the button is «Back to call» — no new token, no spinner', (
      tester,
    ) async {
      final api = _api();
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-live'), api);
      final container = ProviderScope.containerOf(tester.element(find.byType(AssignedUrgentScreen)), listen: false);
      const live = CallSession(
        sessionId: 'call-1',
        url: 'wss://lk.test',
        token: 't',
        room: 'lk',
        callType: 'video',
        roomId: 'room-1',
      );
      final pending = container.read(activeCallProvider.notifier).open(live);
      container.read(activeCallProvider.notifier).screenShown(container.read(activeCallProvider)!.id, false);
      await _frames(tester, 4);
      expect(find.text(l.callsBackToCall), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinMeeting), findsNothing);
      final seq = container.read(activeCallProvider)!.showSeq;
      await tester.tap(find.text(l.callsBackToCall));
      await _frames(tester, 4);
      expect(container.read(activeCallProvider)!.showSeq, seq + 1, reason: 'the call screen is shown again');
      expect(api.count('GET /secure-chats/room-1/calls/call-1/join-token'), 0);
      container.read(activeCallProvider.notifier).finish(live);
      await pending;
    });

    testWidgets('scheduled, not opened yet: the date, the time left and who starts the meeting', (tester) async {
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-sched'), _api());
      expect(find.text(l.sellerWorkV3UrgentScheduled), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinPending), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinMeeting), findsNothing);
    });

    testWidgets('finished: the result capsule is open; no meeting or completion buttons', (tester) async {
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-done'), _api());
      expect(find.text('Apellyatsiya uchun asos bor'), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinMeeting), findsNothing);
      expect(find.text(l.sellerWorkUrgentCompleteChat), findsNothing);
      expect(find.byType(UrgentJobStateBar), findsOneWidget);
    });

    testWidgets('the record is not available (404): lock, not an error', (tester) async {
      final api = FakeWorkApi({});
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'nope'), api);
      expect(find.text(l.sellerWorkUrgentUnavailable), findsOneWidget);
    });

    testWidgets('urgent_jobs hidden: lock, no request', (tester) async {
      final api = _api();
      final l = await _pump(
        tester,
        const AssignedUrgentScreen(requestId: 'u-chat'),
        api,
        hidden: const ['urgent_jobs'],
      );
      expect(find.text(l.sellerWorkUrgentUnavailable), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('one stage action pinned at the bottom (like the order page); the card carries one chat button', (
      tester,
    ) async {
      final api = _api();
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-live'), api);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.bottomNavigationBar, isNotNull, reason: 'joining the meeting is pinned at the bottom');
      final card = find.byType(UrgentJobCard);
      // Kartada bitta chat tugmasi (och — asosiy amal pastda) va boshqa tugma yo'q.
      expect(find.descendant(of: card, matching: find.text(l.sellerWorkOpenChat)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(l.sellerWorkUrgentCompleteChat)), findsNothing);
      expect(find.descendant(of: card, matching: find.byType(FilledButton)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('2026-11-23: search, filters, sort and read-only', () {
    testWidgets('search by client, number or need; the kind filter; nothing found — the filter text', (tester) async {
      final l = await _pump(tester, const SellerUrgentListScreen(), _api());
      expect(find.byType(UrgentJobCard), findsNWidgets(3));
      await tester.enterText(find.byType(TextField).first, 'bo\'shatishdi');
      await _frames(tester, 4);
      expect(find.byType(UrgentJobCard), findsOneWidget, reason: 'the chat request by its need');
      await tester.enterText(find.byType(TextField).first, 'LGT-2');
      await _frames(tester, 4);
      expect(find.text('Nodira Saidova'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await _frames(tester, 4);

      await tester.tap(find.byIcon(AppIcons.filters));
      await _frames(tester, 6);
      expect(find.text(l.aiWorkOwner), findsOneWidget);
      expect(find.text(l.aiWorkKind), findsOneWidget);
      expect(find.text(l.aiWorkPeriod), findsOneWidget);
      expect(find.text(l.aiWorkSort), findsOneWidget);
      await tester.tap(find.text(l.sellerWorkKindChatConsultation).last);
      await _frames(tester, 2);
      await tester.tap(find.text(l.aiWorkFilterShow));
      await _frames(tester, 6);
      expect(find.byType(UrgentJobCard), findsOneWidget);
      expect(find.byType(CaseCompactCard), findsNothing);

      // Filtrni tozalash.
      await tester.tap(find.byIcon(AppIcons.filters));
      await _frames(tester, 6);
      await tester.tap(find.text(l.aiWorkFilterReset));
      await _frames(tester, 6);
      expect(find.byType(UrgentJobCard), findsNWidgets(3));
    });

    testWidgets('owner: taken by me / not taken', (tester) async {
      final api = _api(
        extra: {
          'GET /urgent-advokat/requests/assigned': (_, _) => {
            'items': [
              {..._chat(), 'claimed_by_user_id': 'u-adv'},
              {..._scheduled(), 'claimed_by_user_id': 'someone'},
              _live(),
            ],
          },
        },
      );
      final l = await _pump(tester, const SellerUrgentListScreen(), api);
      await tester.tap(find.byIcon(AppIcons.filters));
      await _frames(tester, 6);
      await tester.tap(find.text(l.aiWorkOwnerMine).last);
      await _frames(tester, 2);
      await tester.tap(find.text(l.aiWorkFilterShow));
      await _frames(tester, 6);
      expect(find.byType(UrgentJobCard), findsOneWidget);
      expect(find.text('Aziz'), findsOneWidget);
    });

    testWidgets('voice messages play inside the app (the player, not a file row)', (tester) async {
      final api = _api(
        extra: {
          'GET /urgent-advokat/requests/u-chat': (_, _) => {
            ..._chat(),
            'payload': {
              ...(_chat()['payload'] as Map<String, dynamic>),
              'voice_messages': [
                {'id': 'v1', 'name': 'ovoz.m4a', 'url': '/files/voice-1', 'duration_seconds': 42},
              ],
            },
          },
        },
      );
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-chat'), api);
      await tester.tap(find.text(l.sellerWorkV3UrgentDetails));
      await _frames(tester, 6);
      expect(find.byType(VoiceNotePlayerView), findsOneWidget);
      expect(find.text('ovoz.m4a'), findsNothing, reason: 'no download row for a voice');
      expect(api.calls.where((c) => c.contains('voice-1')), isEmpty, reason: 'loaded only when played');
    });

    testWidgets('group second opinion (web): the other advocates are listed, I am marked "(you)"', (tester) async {
      Map<String, dynamic> group() => {
        ..._scheduled(),
        'id': 'u-group',
        'service_kind': 'second_opinion_group',
        'lawyer_count': 3,
        'group_lawyers': [
          {'id': 'u-adv', 'name': 'Men Advokat'},
          {'id': 'g-2', 'name': 'Dilshod Karimov'},
          {'id': 'g-3', 'name': 'Malika Tosheva'},
        ],
      };
      final api = _api(
        extra: {
          'GET /urgent-advokat/requests/assigned': (_, _) => {
            'items': [group()],
          },
          'GET /urgent-advokat/requests/u-group': (_, _) => group(),
        },
      );
      var l = await _pump(tester, const SellerUrgentListScreen(), api);
      final others = l.sellerWorkUrgentPanelOthers('Dilshod Karimov, Malika Tosheva');
      expect(find.text(others), findsOneWidget, reason: 'list card: the panel minus me');

      l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-group'), api);
      expect(find.text(others), findsOneWidget);
      expect(find.text(l.sellerWorkUrgentJoinPending), findsOneWidget, reason: 'no meeting yet — a note, not a button');
      await tester.tap(find.text(l.sellerWorkV3UrgentDetails));
      await _frames(tester, 6);
      expect(
        find.textContaining(l.sellerWorkUrgentPanelYou('Men Advokat')),
        findsOneWidget,
        reason: 'the panel row marks the viewer instead of hiding them',
      );
    });

    testWidgets('the detail of a participant (can_manage false) says it is read-only', (tester) async {
      final l = await _pump(tester, const AssignedUrgentScreen(requestId: 'u-chat'), _api());
      expect(find.text(l.aiWorkReadOnly), findsOneWidget);
    });
  });
}
