import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';

// So'rov holati qatori (2026-11-21, v3): ish kartasining ichida bitta qator —
// sahifa boshidagi alohida katta holat yo'q. "Advokat qidirilmoqda" — egasi
// tasdiqlagan qidirayotgan jonli lupa (2026-11-19), qolgan holatlar — StateBar
// (glif, nom, jumla, vaqt). Yakunlanganda qator yo'q.

final _now = DateTime.utc(2026, 11, 20, 12);

String _at(Duration d) => _now.add(d).toIso8601String();

UrgentRequest _req(String status, {Map<String, dynamic> payload = const {}, Map<String, dynamic> extra = const {}}) =>
    UrgentRequest.fromJson({'id': 'r-$status', 'status': status, ...extra, 'payload': payload});

/// Jonli audio qo'ng'iroq: uchrashuv 10 daqiqa oldin boshlangan.
UrgentRequest _live({String callStatus = 'active', String channel = 'audio'}) => _req(
  'meeting_active',
  extra: {'created_at': _at(const Duration(minutes: -12))},
  payload: {
    'secure_chat_room_id': 'room-live',
    'call_id': 'call-live',
    'call_status': callStatus,
    'call_channel': channel,
    'status_history': [
      {'to': 'open_pool', 'changed_at': _at(const Duration(minutes: -12))},
      {'to': 'meeting_active', 'changed_at': _at(const Duration(minutes: -10))},
    ],
  },
);

void main() {
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => UrgentCaseCard.debugClock = () => _now);
  tearDown(() => UrgentCaseCard.debugClock = null);

  Widget line(UrgentRequest r) => appHarness(
    Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: UrgentStatusHead(key: ValueKey(r.status), request: r),
      ),
    ),
  );

  group('views', () {
    test('searching: the live magnifier; immediate service — the advocate calls, otherwise the queue', () {
      final queued = UrgentStatusHead.viewOf(
        l,
        _req(
          'open_pool',
          payload: const {'immediate_call': true},
          extra: {'created_at': _at(const Duration(minutes: -3))},
        ),
      )!;
      expect(queued.searching, isTrue);
      expect(queued.icon, AppIcons.duoSearch);
      expect(queued.title, l.urgentHeadOpenPool);
      expect(queued.text, l.urgentReqV3SearchingCall);
      expect(queued.since, DateTime.parse(_at(const Duration(minutes: -3))));
      expect(queued.timeAt(l, _now), '03:00');

      final pool = UrgentStatusHead.viewOf(l, _req('open_pool'))!;
      expect(pool.text, l.urgentReqV3SearchingQueue);
      // Yuborilgan vaqt noma'lum — kutish vaqti yo'q.
      expect(pool.timed, isFalse);
      expect(pool.timeAt(l, _now), '');
      // Yuborilgan vaqt holat tarixidan ham olinadi.
      final fromHistory = _req(
        'open_pool',
        payload: {
          'status_history': [
            {'to': 'open_pool', 'changed_at': _at(const Duration(minutes: -5))},
          ],
        },
      );
      expect(UrgentStatusHead.viewOf(l, fromHistory)!.timeAt(l, _now), '05:00');
    });

    test('live call: call state, the "join now" sentence, channel glyph, time since the meeting started', () {
      final live = UrgentStatusHead.viewOf(l, _live())!;
      expect(live.searching, isFalse);
      expect(live.icon, AppIcons.smartphone);
      expect(live.title, l.urgentCallActive);
      expect(live.text, l.urgentHintMeeting);
      expect(live.tone, StateBarTone.info);
      expect(live.timeAt(l, _now), '10:00', reason: 'counted from the meeting start, not the request');

      final calling = UrgentStatusHead.viewOf(l, _live(callStatus: 'calling', channel: 'video'))!;
      expect(calling.icon, AppIcons.video);
      expect(calling.title, l.urgentCallCalling);
      expect(UrgentStatusHead.showsCall(_live()), isTrue);
    });

    test('accepted, scheduled (time and the countdown), in progress (chat glyph for a chat consultation)', () {
      final claimed = UrgentStatusHead.viewOf(l, _req('claimed'))!;
      expect(claimed.icon, AppIcons.handshake);
      expect(claimed.title, l.urgentHeadClaimed);
      expect(claimed.text, l.urgentHintClaimed);
      expect(claimed.timed, isFalse);

      final when = DateTime.parse(_at(const Duration(hours: 22)));
      final scheduled = UrgentStatusHead.viewOf(
        l,
        _req('scheduled', payload: {'scheduled_at': _at(const Duration(hours: 22))}),
      )!;
      expect(scheduled.icon, AppIcons.calendar);
      expect(scheduled.title, l.urgentHeadScheduled);
      expect(scheduled.text, formatDateTime(when));
      expect(scheduled.until, when);
      expect(scheduled.timeAt(l, _now), l.ordersDueHours(22));
      expect(UrgentStatusHead.viewOf(l, _req('scheduled'))!.text, l.urgentHintClaimed, reason: 'time unknown');

      expect(UrgentStatusHead.viewOf(l, _req('in_progress'))!.icon, AppIcons.experience);
      expect(
        UrgentStatusHead.viewOf(l, _req('in_progress', payload: const {'channel': 'chat'}))!.icon,
        AppIcons.chat,
        reason: 'chat consultation — the chat glyph, as on step 3',
      );
      expect(UrgentStatusHead.viewOf(l, _req('in_progress'))!.title, l.urgentHeadInProgress);
    });

    test('meeting with an ended call: a grey "Call ended" line; without a call — "Meeting started"', () {
      final ended = _req(
        'meeting_active',
        payload: const {'meeting_call_id': 'c1', 'secure_chat_room_id': 'room', 'call_status': 'ended'},
      );
      final view = UrgentStatusHead.viewOf(l, ended)!;
      expect(view.title, l.urgentCallEnded);
      expect(view.tone, StateBarTone.neutral);
      expect(view.icon, AppIcons.video);
      expect(UrgentStatusHead.showsCall(ended), isTrue);

      final noCall = UrgentStatusHead.viewOf(l, _req('meeting_active'))!;
      expect(noCall.title, l.urgentHeadMeeting);
      expect(noCall.tone, StateBarTone.info);
      expect(UrgentStatusHead.showsCall(_req('meeting_active')), isFalse);
    });

    test('closed: completed — no line; cancelled — grey ×, the reason; expired — grey clock', () {
      expect(UrgentStatusHead.viewOf(l, _req('completed')), isNull);
      expect(UrgentStatusHead.showsCall(_req('completed', payload: const {'call_status': 'ended'})), isFalse);

      final cancelled = UrgentStatusHead.viewOf(
        l,
        _req('cancelled', payload: const {'cancel_reason': "Muammo hal bo'ldi"}),
      )!;
      expect(cancelled.icon, AppIcons.cancel);
      expect(cancelled.tone, StateBarTone.neutral);
      expect(cancelled.title, l.urgentHeadCancelled);
      expect(cancelled.text, l.urgentCancelReasonLine("Muammo hal bo'ldi"));
      expect(UrgentStatusHead.viewOf(l, _req('cancelled'))!.text, l.urgentHintCancelled);

      final expired = UrgentStatusHead.viewOf(l, _req('expired'))!;
      expect(expired.icon, AppIcons.schedule, reason: 'the clock glyph, as in the list and the history');
      expect(expired.tone, StateBarTone.neutral);
      expect(expired.text, l.urgentHintExpired);
    });
  });

  testWidgets('searching: the approved magnifier searches — no circle, no two-tone icon; time ticks', (tester) async {
    await tester.pumpWidget(line(_req('open_pool', extra: {'created_at': _at(const Duration(minutes: -3))})));
    await tester.pump();
    final badge = tester.widget<IconBadge>(find.byType(IconBadge));
    expect(badge.icon, AppIcons.duoSearch);
    expect(StateGlyphs.of(badge.icon, motion: badge.motion).motion, StateMotion.search);
    // Lupaning o'zi boshqa qatorlardagi 34 pt glif o'lchamida.
    expect(tester.getSize(find.byType(IconBadge)).width * IconBadge.glyphFraction, closeTo(34, 1));
    expect(find.byType(DuoIcon), findsNothing);
    final circle = find.ancestor(
      of: find.byType(IconBadge),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(circle, findsNothing);
    expect(find.byType(StateBar), findsNothing, reason: 'its own line with the live magnifier');
    expect(find.text(l.urgentHeadOpenPool), findsOneWidget);
    expect(find.text(l.urgentReqV3SearchingQueue), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);

    UrgentCaseCard.debugClock = () => _now.add(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('03:07'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the magnifier line looks exactly like a StateBar (same height and text position)', (tester) async {
    await tester.pumpWidget(line(_req('open_pool', extra: {'created_at': _at(const Duration(minutes: -3))})));
    await tester.pump();
    final searching = tester.getSize(find.byType(UrgentStatusHead));
    final titleLeft = tester.getTopLeft(find.text(l.urgentHeadOpenPool)).dx;
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: StateBar(
              icon: AppIcons.hourglass,
              title: l.urgentHeadOpenPool,
              text: l.urgentReqV3SearchingQueue,
              time: '03:00',
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(StateBar)), searching);
    expect(tester.getTopLeft(find.text(l.urgentHeadOpenPool)).dx, titleLeft);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('live call: a StateBar with the call state and the call time that ticks', (tester) async {
    await tester.pumpWidget(line(_live()));
    await tester.pump();
    final bar = tester.widget<StateBar>(find.byType(StateBar));
    expect(bar.icon, AppIcons.smartphone);
    expect(bar.title, l.urgentCallActive);
    expect(bar.text, l.urgentHintMeeting);
    expect(bar.time, '10:00');
    expect(find.byType(IconBadge), findsNothing);
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 1, seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<StateBar>(find.byType(StateBar)).time, '11:05');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scheduled: the time left counts down and stops when the meeting time passes', (tester) async {
    await tester.pumpWidget(line(_req('scheduled', payload: {'scheduled_at': _at(const Duration(minutes: 40))})));
    await tester.pump();
    expect(tester.widget<StateBar>(find.byType(StateBar)).time, l.ordersDueMinutes(40));
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 39, seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<StateBar>(find.byType(StateBar)).time, l.ordersDueMinutes(1), reason: 'never "0"');
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 41));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<StateBar>(find.byType(StateBar)).time, '', reason: 'past — no time');
    // Soat to'xtadi: vaqt qaytsa ham qayta chizilmaydi.
    UrgentCaseCard.debugClock = () => _now;
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<StateBar>(find.byType(StateBar)).time, '');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('completed: nothing is drawn; a state change cross-fades without errors', (tester) async {
    await tester.pumpWidget(line(_req('completed')));
    await tester.pump();
    expect(find.byType(StateBar), findsNothing);
    expect(find.byType(IconBadge), findsNothing);
    expect(tester.getSize(find.byType(UrgentStatusHead)).height, 0);

    // Holat almashadi (bir xil kalit — sahifadagi kabi o'sha vidjet): qidirilmoqda → olindi.
    Widget same(UrgentRequest r) => appHarness(
      Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: UrgentStatusHead(request: r),
        ),
      ),
    );
    await tester.pumpWidget(same(_req('open_pool')));
    await tester.pump();
    await tester.pumpWidget(same(_req('claimed')));
    await tester.pumpAndSettle();
    expect(find.byType(IconBadge), findsNothing);
    expect(find.text(l.urgentHeadClaimed), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('elapsed: mm:ss, then h:mm:ss, then days; remaining: days, hours, minutes, never 0', () {
    expect(UrgentStatusHead.elapsed(l, Duration.zero), '00:00');
    expect(UrgentStatusHead.elapsed(l, const Duration(seconds: -5)), '00:00');
    expect(UrgentStatusHead.elapsed(l, const Duration(minutes: 3, seconds: 7)), '03:07');
    expect(UrgentStatusHead.elapsed(l, const Duration(hours: 1, minutes: 5, seconds: 9)), '1:05:09');
    expect(UrgentStatusHead.elapsed(l, const Duration(days: 2, hours: 3)), l.ordersDueDays(2));

    expect(UrgentStatusHead.remaining(l, const Duration(days: 1, hours: 3)), l.ordersDueDays(1));
    expect(UrgentStatusHead.remaining(l, const Duration(hours: 22, minutes: 59)), l.ordersDueHours(22));
    expect(UrgentStatusHead.remaining(l, const Duration(minutes: 40)), l.ordersDueMinutes(40));
    expect(UrgentStatusHead.remaining(l, const Duration(seconds: 20)), l.ordersDueMinutes(1));
    expect(UrgentStatusHead.remaining(l, Duration.zero), '');
    expect(UrgentStatusHead.remaining(l, const Duration(minutes: -3)), '');
  });

  group('layout: nothing cut, no word split, no overflow (real fonts)', () {
    setUpAll(loadPreviewFonts);

    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (320.0, 2.0), (430.0, 2.0)]) {
        testWidgets('$lang, $width pt, text ×$scale', (tester) async {
          tester.view.physicalSize = Size(width * 3, 1400 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          for (final r in [
            _req(
              'open_pool',
              payload: const {'immediate_call': true},
              extra: {'created_at': _at(const Duration(minutes: -3))},
            ),
            _live(),
            _req('scheduled', payload: {'scheduled_at': _at(const Duration(hours: 22))}),
            _req('cancelled', payload: const {'cancel_reason': "Muammo kelishuv yo'li bilan hal bo'ldi"}),
          ]) {
            await tester.pumpWidget(
              appHarness(
                Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: UrgentStatusHead(request: r),
                  ),
                ),
                locale: previewLocale(lang),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull, reason: '${r.status} $lang $width ×$scale');
            for (final e in find.byType(RichText).evaluate()) {
              final p = e.renderObject! as RenderParagraph;
              if (!p.attached || !p.hasSize) continue;
              final text = p.text.toPlainText();
              expect(p.didExceedMaxLines, isFalse, reason: '"$text" is cut');
              expect(text.contains('…'), isFalse, reason: '"$text" has an ellipsis');
              expect(
                p.getMinIntrinsicWidth(double.infinity),
                lessThanOrEqualTo(p.size.width + 0.5),
                reason: '"$text" splits a word',
              );
            }
            await tester.pumpWidget(const SizedBox());
          }
        });
      }
    }
  });
}
