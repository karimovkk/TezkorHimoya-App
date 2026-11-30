// «Uchrashuvlar» (advokat va yurist) va qo'ng'iroq sahnasi — ilovadagi
// haqiqiy vidjetlar, soxta ma'lumot bilan (tarmoqsiz, LiveKit'siz):
//   flutter test test_preview/meetings_preview_test.dart
//   → build/previews/meetings_*.png
//
// Uchrashuvlar: ro'yxat (qaytish kartasi, faol / rejalashtirilgan / o'tgan),
// bo'sh holat, yopiq bo'lim, «Yangi uchrashuv» (bo'sh, odam tanlash oynasi,
// to'ldirilgan), «Qo'ng'iroqlar tarixi», taklif bo'yicha qo'shilish
// (ulanmoqda, tugagan); tor ekran va katta matn, kirill, ruscha, inglizcha,
// qorong'i.
// Sahna (haqiqiy `CallScreen`): ekran ulashish (kamera oynasi va pastki
// qator), kattalashtirilgan ekran, panjara, mahkamlangan so'zlovchi, ekran
// ulashish paytida mahkamlangan odam; «Internet sust» izohi (komponent).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_screen_share_stage.dart';
import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/call_history_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_join_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_new_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meetings_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_people_sheet.dart';

import 'fakes/base_fakes.dart';
import 'fakes/call_frame.dart';
import 'fakes/meetings_fakes.dart';
import 'preview_harness.dart';

// ── Uchrashuvlar ──────────────────────────────────────────────────────────

/// Tasdiqlanmagan advokat (bo'lim yopiq).
class _PendingSeller extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-seller', 'role': 'advokat', 'name': 'Dilnoza Rahimova'}),
    seller: SellerAccess.fromJson(const {'limited_access': true}),
  );
}

/// join-token hech qachon kelmaydi — «ulanmoqda» holati.
class _HoldRepo extends PreviewMeetingsRepo {
  _HoldRepo(super.items);

  @override
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) => Completer<CallSession>().future;
}

Future<void> _meet(
  WidgetTester tester,
  String name,
  Widget page, {
  MeetingsRepository? repo,
  SessionController Function()? session,
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 852),
  double textScale = 1,
  Future<void> Function(WidgetTester tester)? then,
}) async {
  await savePreview(
    tester,
    'meetings_$name',
    page,
    overrides: meetingsPreviewOverrides(repo: repo, session: session),
    lang: lang,
    dark: dark,
    size: size,
    textScale: textScale,
  );
  if (then != null) {
    await then(tester);
    await captureCurrent(tester, 'meetings_$name');
  }
  expect(tester.takeException(), isNull, reason: '$name: no overflow');
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// [i] — kapsula tartibi: 0 «Hammasi» (kirishda), 1 Faol, 2 Rejalashtirilgan, 3 O'tgan.
Future<void> _tapFilter(WidgetTester tester, int i) async {
  final pills = find.byWidgetPredicate((w) => w is InkWell && w.customBorder is StadiumBorder);
  await tester.ensureVisible(pills.at(i));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(pills.at(i));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('meeting-add-people')));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.byKey(const ValueKey('meeting-add-people')));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.enterText(find.byType(TextField).last, 'a');
  await tester.pump(const Duration(milliseconds: 350));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _pickTwo(WidgetTester tester) async {
  await _openSheet(tester);
  final sheet = find.byType(MeetingPeopleSheet);
  await tester.tap(find.descendant(of: sheet, matching: find.text('Aziz Karimov')));
  await tester.pump();
  await tester.tap(find.descendant(of: sheet, matching: find.text('Akmal Rasulov')));
  await tester.pump();
}

// ── Qo'ng'iroq sahnasi ────────────────────────────────────────────────────

class _Call extends CallController {
  _Call(super.session, this.fixed);

  final CallViewState fixed;

  @override
  CallViewState build() => fixed;
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

/// Video kadri o'rnida: [src] — rasm bo'lagi; [screen] — ulashilgan ekran
/// (butun hujjat banneri, `contain`).
class _Frame implements lk.VideoTrack {
  _Frame(this.src, {this.screen = false});

  final Rect src;
  final bool screen;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _people = 'assets/images/banners/lawyers.jpg';
const _peopleSize = Size(1200, 400);
const _doc = 'assets/images/banners/lawyers.jpg';

Widget _crop(Rect src) => LayoutBuilder(
  builder: (context, box) {
    final w = box.maxWidth;
    final h = box.maxHeight;
    final s = math.max(w / src.width, h / src.height);
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -(src.center.dx * s - w / 2),
            top: -(src.center.dy * s - h / 2),
            width: _peopleSize.width * s,
            height: _peopleSize.height * s,
            child: Image.asset(_people, fit: BoxFit.fill, filterQuality: FilterQuality.high),
          ),
        ],
      ),
    );
  },
);

Widget _video(Widget child) => CallVideoScope(
  builder: (_, t) => t is _Frame && t.screen
      ? const ColoredBox(
          color: AppColors.callShade,
          child: Center(
            child: Image(image: AssetImage(_doc), fit: BoxFit.contain, filterQuality: FilterQuality.high),
          ),
        )
      : _crop(t is _Frame ? t.src : Rect.zero),
  child: child,
);

final _camA = _Frame(const Rect.fromLTWH(905, 0, 186, 400));
final _camB = _Frame(const Rect.fromLTWH(704, 2, 180, 240));
final _camC = _Frame(const Rect.fromLTWH(320, 0, 220, 400));
final _screenB = _Frame(Rect.zero, screen: true);

const _session = CallSession(
  sessionId: 'call-live1',
  url: 'wss://lk.example',
  token: 'preview',
  room: 'lk-room',
  callType: 'video',
  title: 'Mehnat nizosi bo\'yicha maslahat',
  roomId: 'room-live1',
  isCaller: true,
);

CallViewState _live(List<CallPeer> peers) => CallViewState(
  phase: CallPhase.live,
  videoAllowed: true,
  micOn: true,
  camOn: true,
  speakerOn: true,
  canSwitchSpeaker: true,
  canSwitchCamera: true,
  startedAt: DateTime.now().subtract(const Duration(minutes: 12, seconds: 41)),
  peers: peers,
  localVideo: _Frame(const Rect.fromLTWH(10, 0, 200, 260)),
);

List<CallPeer> _trio({bool share = true}) => [
  CallPeer(identity: 'u-a', name: 'Aziz Karimov', speaking: false, micMuted: false, video: _camA),
  CallPeer(
    identity: 'u-b',
    name: 'Malika Yusupova',
    speaking: true,
    micMuted: false,
    video: _camB,
    screen: share ? _screenB : null,
  ),
  CallPeer(identity: 'u-c', name: 'Olim Yo\'ldoshev', speaking: false, micMuted: true, video: _camC),
];

Future<void> _stage(
  WidgetTester tester,
  String name,
  CallViewState state, {
  String lang = 'uz',
  Future<void> Function(WidgetTester tester)? then,
}) async {
  const d = CallPreviewDevice.pro;
  await savePreview(
    tester,
    'meetings_$name',
    CallPreviewFrame(
      device: d,
      child: _video(const CallScreen(session: _session)),
    ),
    overrides: [
      sessionProvider.overrideWith(PreviewSellerSession.new),
      incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
      callControllerProvider.overrideWith2((s) => _Call(s, state)),
      callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
    ],
    size: d.size,
    dark: true,
    lang: lang,
  );
  if (then != null) {
    await then(tester);
    await captureCurrent(tester, 'meetings_$name');
  }
  expect(tester.takeException(), isNull, reason: '$name: no overflow');
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  group('meetings', () {
    testWidgets('list, filters, empty, closed', (tester) async {
      await _meet(tester, 'list', const MeetingsScreen());
      await _meet(tester, 'list_dark', const MeetingsScreen(), dark: true);
      await _meet(tester, 'scheduled', const MeetingsScreen(), then: (t) => _tapFilter(t, 2));
      await _meet(tester, 'past', const MeetingsScreen(), then: (t) => _tapFilter(t, 3));
      await _meet(tester, 'past_dark', const MeetingsScreen(), dark: true, then: (t) => _tapFilter(t, 3));
      await _meet(tester, 'empty', const MeetingsScreen(), repo: PreviewMeetingsRepo(const []));
      await _meet(tester, 'closed', const MeetingsScreen(), session: _PendingSeller.new);
      await _meet(tester, 'list_cyrl', const MeetingsScreen(), lang: 'uz_Cyrl');
      await _meet(
        tester,
        'list_ru_320_x13',
        const MeetingsScreen(),
        lang: 'ru',
        size: const Size(320, 640),
        textScale: 1.3,
      );
      await _meet(tester, 'list_en_x2', const MeetingsScreen(), lang: 'en', textScale: 2);
    });

    testWidgets('new meeting: empty, picker, filled', (tester) async {
      await _meet(tester, 'new_empty', const MeetingNewScreen());
      await _meet(tester, 'new_sheet', const MeetingNewScreen(), then: _pickTwo);
      await _meet(
        tester,
        'new_filled',
        const MeetingNewScreen(),
        then: (t) async {
          await _pickTwo(t);
          await t.tap(find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.text('Tayyor · 2')));
          await t.pump(const Duration(milliseconds: 500));
        },
      );
      await _meet(
        tester,
        'new_filled_dark',
        const MeetingNewScreen(),
        dark: true,
        then: (t) async {
          await _pickTwo(t);
          await t.tap(find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.text('Tayyor · 2')));
          await t.pump(const Duration(milliseconds: 500));
        },
      );
      await _meet(
        tester,
        'new_ru_320',
        const MeetingNewScreen(),
        lang: 'ru',
        size: const Size(320, 640),
        then: (t) async {
          await _pickTwo(t);
          await t.tap(find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.text('Готово · 2')));
          await t.pump(const Duration(milliseconds: 500));
        },
      );
    });

    testWidgets('history and join by invite', (tester) async {
      await _meet(tester, 'history', const CallHistoryScreen());
      await _meet(tester, 'history_dark', const CallHistoryScreen(), dark: true);
      await _meet(
        tester,
        'join',
        const MeetingJoinScreen(roomId: 'room-live2', callId: 'call-live2'),
        repo: _HoldRepo(previewMeetings()),
      );
      await _meet(tester, 'join_ended', const MeetingJoinScreen(roomId: 'room-end1', callId: 'call-end1'));
    });
  });

  group('call stage', () {
    testWidgets('screen share, zoom, grid, pinned speaker, pinned during a share', (tester) async {
      await _stage(tester, 'stage_share', _live(_trio()));
      await _stage(
        tester,
        'stage_share_zoomed',
        _live(_trio()),
        then: (t) async {
          final c = t.getCenter(find.byType(CallScreenShareStage));
          await t.tapAt(c);
          await t.pump(const Duration(milliseconds: 60));
          await t.tapAt(c);
          await t.pump(const Duration(milliseconds: 500));
        },
      );
      await _stage(tester, 'stage_grid', _live(_trio(share: false)));
      await _stage(
        tester,
        'stage_speaker',
        _live(_trio(share: false)),
        then: (t) async {
          await t.tap(find.byKey(const ValueKey('u-a')));
          await t.pump(const Duration(milliseconds: 400));
        },
      );
      await _stage(
        tester,
        'stage_pinned_share',
        _live(_trio()),
        then: (t) async {
          await t.tap(find.byKey(const ValueKey('u-c')));
          await t.pump(const Duration(milliseconds: 400));
        },
      );
      await _stage(tester, 'stage_share_ru', _live(_trio()), lang: 'ru');
    });

    testWidgets('weak-link note (the component the call screen shows)', (tester) async {
      await savePreview(
        tester,
        'meetings_quality_notice',
        Builder(
          builder: (context) {
            final l = AppLocalizations.of(context);
            return Material(
              color: AppColors.callShade,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CallNotice(icon: AppIcons.offline, text: l.callQualityVideoPaused),
                    const SizedBox(height: 12),
                    CallNotice(icon: AppIcons.videoFill, text: l.callQualityVideoBack, live: true),
                  ],
                ),
              ),
            );
          },
        ),
        dark: true,
        size: const Size(393, 300),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
