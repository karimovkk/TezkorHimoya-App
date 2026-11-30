import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_screen_share_stage.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_self_view.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_stage.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Ekran ulashish sahnasi, so'zlovchi/panjara ko'rinishi va mahkamlash (web
/// `CallRoom.tsx` 2005-2018, 2367-2447): ustuvorlik — mahkamlangan > ekran
/// ulashish > gapirayotgan > birinchi.

/// Video kadri o'rnida (LiveKit'siz) — [CallVideoScope] rangli quti chizadi.
class _Track implements lk.VideoTrack {
  _Track(this.tag);

  final String tag;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CallPeer _peer(String id, {String? name, bool cam = false, bool screen = false, bool speaking = false}) {
  final camera = cam ? _Track('$id:cam') : null;
  final share = screen ? _Track('$id:screen') : null;
  return CallPeer(
    identity: id,
    name: name ?? 'Ism $id',
    speaking: speaking,
    micMuted: false,
    video: camera ?? share,
    screen: share,
  );
}

Widget _app(Widget child, {String lang = 'uz', double scale = 1, bool reduce = false}) => MaterialApp(
  theme: AppTheme.dark(),
  locale: previewLocale(lang),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduce),
      child: CallVideoScope(
        builder: (_, t) => ColoredBox(
          key: ValueKey('video-${(t as _Track).tag}'),
          color: t.tag.endsWith('screen') ? Colors.blueGrey : Colors.brown,
        ),
        child: Scaffold(backgroundColor: Colors.black, body: child),
      ),
    ),
  ),
);

CallStage _stage(List<CallPeer> peers, {CallLayout layout = CallLayout.grid}) =>
    CallStage(peers: peers, padding: const EdgeInsets.only(top: 96, bottom: 100), initialLayout: layout);

CallStageState _state(WidgetTester tester) => tester.state<CallStageState>(find.byType(CallStage));

void main() {
  group('pickStage priority', () {
    final a = _peer('a', cam: true);
    final b = _peer('b', cam: true, screen: true);
    final c = _peer('c');

    test('grid: nothing pinned, nobody sharing', () {
      final p = pickStage([a, c]);
      expect(p.isGrid, isTrue);
      expect(p.strip, [a, c]);
    });

    test('a screen share wins over the layout; its sharer is not in the strip', () {
      final p = pickStage([a, b, c]);
      expect(p.stage, b);
      expect(p.share, isTrue);
      expect(p.strip, [a, c]);
      expect(p.shares, isEmpty);
      expect(pickStage([a, b, c], layout: CallLayout.speaker, speaker: 'a').stage, b);
    });

    test('pinned wins over a share; the share goes to the strip as its own tile', () {
      final p = pickStage([a, b, c], pinned: const CallPin('c'));
      expect(p.stage, c);
      expect(p.share, isFalse);
      expect(p.strip, [a, b]);
      expect(p.shares, [b]);
      final screen = pickStage([a, b, c], pinned: const CallPin('b', screen: true));
      expect(screen.stage, b);
      expect(screen.share, isTrue);
      final cam = pickStage([a, b, c], pinned: const CallPin('b'));
      expect(cam.share, isFalse, reason: 'the sharer\'s camera pinned');
      expect(cam.shares, [b], reason: 'their screen is still a tile');
    });

    test('a pin that no longer applies is ignored', () {
      expect(pickStage([a, c], pinned: const CallPin('gone')).isGrid, isTrue);
      expect(pickStage([a, c], pinned: const CallPin('a', screen: true)).isGrid, isTrue, reason: 'not sharing now');
    });

    test('speaker view: the last speaker, else the first participant', () {
      expect(pickStage([a, c], layout: CallLayout.speaker, speaker: 'c').stage, c);
      expect(pickStage([a, c], layout: CallLayout.speaker, speaker: 'gone').stage, a);
      expect(pickStage([a, c], layout: CallLayout.speaker).strip, [c]);
      expect(pickStage(const [], layout: CallLayout.speaker).isGrid, isTrue);
    });

    test('camera vs screen on a peer', () {
      expect(b.camera, isNotNull);
      expect(b.screen, isNotNull);
      expect(identical(b.camera, b.screen), isFalse);
      final shareOnly = _peer('s', screen: true);
      expect(shareOnly.video, isNotNull, reason: 'video still falls back to the screen');
      expect(shareOnly.camera, isNull);
      expect(_peer('n').camera, isNull);
    });
  });

  group('stage widget', () {
    setUp(() {
      final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(393, 852) * 3;
      view.devicePixelRatio = 3;
    });
    tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset());

    testWidgets('one person on camera — full screen, as before; no layout toggle', (tester) async {
      await tester.pumpWidget(_app(_stage([_peer('a', cam: true)])));
      expect(find.byKey(const ValueKey('video-a:cam')), findsOneWidget);
      expect(find.byType(CallPeerTile), findsNothing);
      expect(find.byTooltip('Panjara ko\'rinishi'), findsNothing);
    });

    testWidgets('grid → tap a tile pins it (speaker view) → tap again unpins → grid toggle', (tester) async {
      final peers = [_peer('a', cam: true), _peer('b'), _peer('c', cam: true)];
      await tester.pumpWidget(_app(_stage(peers)));
      expect(find.byType(CallPeerTile), findsNWidgets(3));
      for (final t in ['Panjara ko\'rinishi', 'So\'zlovchi ko\'rinishi']) {
        final r = tester.getRect(find.byTooltip(t));
        expect(r.width, greaterThanOrEqualTo(48));
        expect(r.height, greaterThanOrEqualTo(48));
      }

      await tester.tap(find.text('Ism b'));
      await tester.pumpAndSettle();
      expect(_state(tester).pinned, const CallPin('b'));
      expect(_state(tester).layout, CallLayout.speaker);
      final big = find.byKey(const ValueKey('b#stage'));
      expect(big, findsOneWidget);
      expect(tester.widget<CallPeerTile>(big).pinned, isTrue);
      expect(tester.widget<CallPeerTile>(find.byKey(const ValueKey('a'))).compact, isTrue);
      expect(tester.widget<CallPeerTile>(find.byKey(const ValueKey('c'))).compact, isTrue);

      await tester.tap(big);
      await tester.pumpAndSettle();
      expect(_state(tester).pinned, isNull);
      expect(_state(tester).layout, CallLayout.speaker, reason: 'speaker view stays, now following the speaker');
      expect(find.byKey(const ValueKey('a#stage')), findsOneWidget, reason: 'no one spoke yet — the first');

      // Gapirayotganni kuzatayotgan katta plitkani bosish — uni mahkamlaydi.
      await tester.tap(find.byKey(const ValueKey('a#stage')));
      await tester.pumpAndSettle();
      expect(_state(tester).pinned, const CallPin('a'));

      await tester.tap(find.byTooltip('Panjara ko\'rinishi'));
      await tester.pumpAndSettle();
      expect(_state(tester).layout, CallLayout.grid);
      expect(_state(tester).pinned, isNull, reason: 'the grid drops the pin');
      expect(find.byType(CallPeerTile), findsNWidgets(3));
    });

    testWidgets('speaker view follows whoever speaks; a pinned person who leaves is unpinned', (tester) async {
      await tester.pumpWidget(_app(_stage([_peer('a'), _peer('b')], layout: CallLayout.speaker)));
      expect(find.byKey(const ValueKey('a#stage')), findsOneWidget);
      await tester.pumpWidget(_app(_stage([_peer('a'), _peer('b', speaking: true)], layout: CallLayout.speaker)));
      expect(find.byKey(const ValueKey('b#stage')), findsOneWidget);
      // Gapirish to'xtadi — sahna o'zgarmaydi (oxirgi gapirgan).
      await tester.pumpWidget(_app(_stage([_peer('a'), _peer('b')], layout: CallLayout.speaker)));
      expect(find.byKey(const ValueKey('b#stage')), findsOneWidget);

      await tester.tap(find.text('Ism a'));
      await tester.pumpAndSettle();
      expect(_state(tester).pinned, const CallPin('a'));
      await tester.pumpWidget(_app(_stage([_peer('b'), _peer('c')], layout: CallLayout.speaker)));
      expect(_state(tester).pinned, isNull);
    });

    testWidgets('a shared screen gets its own stage: caption, sharer camera window, strip, pin and back', (
      tester,
    ) async {
      final sharer = _peer('b', name: 'Dilnoza Rahimova', cam: true, screen: true);
      await tester.pumpWidget(_app(_stage([_peer('a', name: 'Aziz Karimov', cam: true), sharer])));
      expect(find.byType(CallScreenShareStage), findsOneWidget);
      expect(find.text('Dilnoza Rahimova ekranini ko\'rsatmoqda'), findsOneWidget);
      expect(find.byKey(const ValueKey('video-b:screen')), findsOneWidget);
      // Ulashuvchining kamerasi — kichik oyna; qolganlar — pastki qatorda.
      final pip = find.byType(CallSelfView);
      expect(pip, findsOneWidget);
      expect(find.bySemanticsLabel('Dilnoza Rahimova kamerasi'), findsOneWidget);
      expect(tester.widget<CallPeerTile>(find.byKey(const ValueKey('a'))).compact, isTrue);
      expect(find.byTooltip('Panjara ko\'rinishi'), findsNothing, reason: 'the share decides the stage');

      // Pastki qatordagi odamni mahkamlash — u katta, ekran o'z plitkasida.
      await tester.tap(find.text('Aziz Karimov'));
      await tester.pumpAndSettle();
      expect(find.byType(CallScreenShareStage), findsNothing);
      expect(find.byKey(const ValueKey('a#stage')), findsOneWidget);
      expect(find.byKey(const ValueKey('b#screen')), findsOneWidget);
      expect(find.text('Dilnoza Rahimova ekrani'), findsOneWidget);

      // Ekran plitkasi — yana katta ekran.
      await tester.tap(find.byKey(const ValueKey('b#screen')));
      await tester.pumpAndSettle();
      expect(find.byType(CallScreenShareStage), findsOneWidget);
      expect(_state(tester).pinned, const CallPin('b', screen: true));

      // Kamera oynasini bosish — ulashuvchining kamerasi katta.
      await tester.tap(pip);
      await tester.pumpAndSettle();
      expect(_state(tester).pinned, const CallPin('b'));
      expect(find.byKey(const ValueKey('b#stage')), findsOneWidget);
    });

    testWidgets('one sharer without a camera: the screen alone, no window, no strip', (tester) async {
      await tester.pumpWidget(_app(_stage([_peer('b', screen: true)])));
      expect(find.byType(CallScreenShareStage), findsOneWidget);
      expect(find.byType(CallSelfView), findsNothing);
      expect(find.byType(CallPeerTile), findsNothing);
    });

    testWidgets('double tap zooms in, «Actual size» zooms back; pinch scale is bounded 1–4×', (tester) async {
      await tester.pumpWidget(_app(_stage([_peer('b', screen: true)])));
      final share = tester.state<CallScreenShareStageState>(find.byType(CallScreenShareStage));
      expect(share.zoomed, isFalse);
      final view = find.byType(InteractiveViewer);
      expect(tester.widget<InteractiveViewer>(view).maxScale, 4);
      expect(tester.widget<InteractiveViewer>(view).minScale, 1);
      final center = tester.getCenter(view);
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(share.zoomed, isTrue);
      expect(share.transform.value.getMaxScaleOnAxis(), closeTo(CallScreenShareStage.doubleTapScale, 0.01));
      expect(find.text('Asl o\'lcham'), findsOneWidget);
      final reset = tester.getRect(find.bySemanticsLabel('Asl o\'lcham'));
      expect(reset.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Asl o\'lcham'));
      await tester.pumpAndSettle();
      expect(share.zoomed, isFalse);
      expect(find.text('Asl o\'lcham'), findsNothing);
    });

    testWidgets('reduce motion: the zoom jumps (no animation frames)', (tester) async {
      await tester.pumpWidget(_app(_stage([_peer('b', screen: true)]), reduce: true));
      final share = tester.state<CallScreenShareStageState>(find.byType(CallScreenShareStage));
      final center = tester.getCenter(find.byType(InteractiveViewer));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(share.zoomed, isTrue);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    for (final width in const [320.0, 375.0, 393.0, 430.0]) {
      for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('nothing cut: ${width.toInt()} pt, $lang, text ×$scale', (tester) async {
            final size = Size(width, width < 360 ? 568 : 812);
            tester.view.physicalSize = size * 3;
            tester.view.devicePixelRatio = 3;
            addTearDown(tester.view.reset);
            final peers = [
              _peer('a', name: 'Aleksandra Kuznetsova-Rahimova', cam: true),
              _peer('b', name: 'Dilnoza Rahimova', cam: true, screen: true),
              _peer('c', name: 'Muhammadali Abdurahmonov'),
            ];
            // Ekran sahnasi, keyin pastki qatordagilarni mahkamlash (katta plitka va ekran plitkasi).
            for (final pin in const [null, 'a', 'c']) {
              await tester.pumpWidget(_app(_stage(peers), lang: lang, scale: scale));
              if (pin != null) {
                await tester.tap(find.byKey(ValueKey(pin)));
                await tester.pumpAndSettle();
                expect(_state(tester).pinned, CallPin(pin));
              }
              expect(tester.takeException(), isNull, reason: 'pin $pin');
              for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
                expect(p.didExceedMaxLines, isFalse, reason: '"${p.text.toPlainText()}" is cut');
              }
            }
            // Panjara: uch kishi, toggle ko'rinadi va sig'adi.
            await tester.pumpWidget(_app(_stage([peers[0], peers[2], _peer('d')]), lang: lang, scale: scale));
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });
}
