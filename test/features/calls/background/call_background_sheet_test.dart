import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/call_background.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_background_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_more_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../modules/module_fakes.dart';
import 'call_background_test.dart' show FakeBackgroundChannel;

final _png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

class _Track implements lk.VideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void _expectWhole(WidgetTester tester, String why) {
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$why: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$why: "$text" splits a word',
    );
  }
}

/// Izoh ko'rinadimi (hamma izohlar joy uchun daraxtda — ko'rinadigani faqat bittasi).
bool _shown(WidgetTester tester, String text) =>
    tester
        .widget<AnimatedOpacity>(find.ancestor(of: find.text(text), matching: find.byType(AnimatedOpacity)))
        .opacity ==
    1;

void main() {
  setUpAll(loadPreviewFonts);

  final session = moduleSession();

  Future<(ProviderContainer, FakeBackgroundChannel)> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(393, 852),
    EdgeInsets pad = const EdgeInsets.only(top: 59, bottom: 34),
    String lang = 'uz',
    double scale = 1,
    bool camOn = true,
    FakeBackgroundChannel? channel,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final fake = channel ?? FakeBackgroundChannel();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        retry: (_, _) => null,
        overrides: [
          ...moduleOverrides(
            api: FakeCallApi(),
            data: FakeDataChannel(),
            call: CallViewState(phase: CallPhase.live, micOn: true, camOn: camOn, localVideo: camOn ? _Track() : null),
          ),
          prefsProvider.overrideWithValue(prefs),
          callBackgroundChannelProvider.overrideWithValue(fake),
          callBackdropRendererProvider.overrideWithValue((_) async => _png),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale), padding: pad, viewPadding: pad, disableAnimations: true),
            child: c!,
          ),
          home: Scaffold(
            backgroundColor: AppColors.callShade,
            body: CallVideoScope(
              builder: (_, _) => const ColoredBox(key: ValueKey('fake-camera'), color: Color(0xFF556677)),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Theme(data: AppTheme.dark(), child: child),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first), listen: false);
    return (container, fake);
  }

  Finder tile(CallBackground b) => find.byKey(ValueKey('call-bg-${b.id}'));

  testWidgets('choosing a blur and a background: native gets it, the tile shows ✓, the note explains', (tester) async {
    final (c, fake) = await pump(tester, CallBackgroundSheet(session: session));
    final l = lookupAppLocalizations(const Locale('uz'));
    expect(find.byKey(const ValueKey('fake-camera')), findsOneWidget, reason: 'live self preview');
    expect(_shown(tester, l.callBackgroundHint), isTrue);
    expect(_shown(tester, l.callBackgroundPrivate), isFalse);
    for (final b in [CallBackground.none, CallBackground.blurLight, CallBackground.blur]) {
      expect(tile(b), findsOneWidget);
    }
    for (final b in CallBackdrop.values) {
      expect(tile(CallBackground.image(b)), findsOneWidget);
    }

    await tester.tap(tile(CallBackground.blur));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.effects, ['blur']);
    expect(c.read(callBackgroundProvider).selected, CallBackground.blur);
    expect(_shown(tester, l.callBackgroundPrivate), isTrue);
    expect(_shown(tester, l.callBackgroundHint), isFalse);
    expect(tester.getSemantics(tile(CallBackground.blur)), isSemantics(isSelected: true));

    await tester.tap(tile(CallBackground.image(CallBackdrop.studio)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.effects.last, 'image');
    expect(fake.lastImage, _png);
    expect(c.read(callBackgroundProvider).selected, CallBackground.image(CallBackdrop.studio));

    // Tanlanganini qayta bosish — hech narsa yuborilmaydi.
    final sent = fake.effects.length;
    await tester.tap(tile(CallBackground.image(CallBackdrop.studio)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.effects.length, sent);
  });

  testWidgets('notes: camera off, back camera, rejected choice', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    await pump(tester, CallBackgroundSheet(session: session), camOn: false);
    expect(_shown(tester, l.callBackgroundCameraOff), isTrue);
    expect(find.byKey(const ValueKey('fake-camera')), findsNothing);

    final (c, _) = await pump(tester, CallBackgroundSheet(session: session));
    await c.read(callBackgroundProvider.notifier).setFrontCamera(false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_shown(tester, l.callBackgroundBackCamera), isTrue);

    await pump(
      tester,
      CallBackgroundSheet(session: session),
      channel: FakeBackgroundChannel(reject: {'blur_light'}),
    );
    await tester.tap(tile(CallBackground.blurLight));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_shown(tester, l.callBackgroundFailed), isTrue);
  });

  testWidgets('"Yana": the effects row only when offered; it opens the sheet', (tester) async {
    await pump(tester, CallMoreSheet(session: session));
    expect(find.byKey(const ValueKey('call-more-effects')), findsNothing);

    final (c, _) = await pump(tester, CallMoreSheet(session: session, effects: true));
    final l = lookupAppLocalizations(const Locale('uz'));
    expect(find.byKey(const ValueKey('call-more-effects')), findsOneWidget);
    expect(find.text(l.callBackgroundOff), findsOneWidget, reason: 'the current effect under the title');
    await c.read(callBackgroundProvider.notifier).select(CallBackground.blurLight);
    await tester.pump();
    expect(find.text(l.callBackgroundBlurLightName), findsOneWidget);
  });

  const screens = [
    (Size(320, 568), EdgeInsets.only(top: 20)),
    (Size(375, 667), EdgeInsets.only(top: 20)),
    (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
    (Size(430, 932), EdgeInsets.only(top: 59, bottom: 34)),
  ];
  for (final (size, pad) in screens) {
    for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        final tag = '${size.width.toInt()}×${size.height.toInt()}, $lang, text ×$scale';
        testWidgets('background sheet fits ($tag)', (tester) async {
          await pump(
            tester,
            CallBackgroundSheet(session: session),
            size: size,
            pad: pad,
            lang: lang,
            scale: scale,
          );
          expect(tester.takeException(), isNull, reason: tag);
          _expectWhole(tester, tag);
          final all = [
            CallBackground.none,
            CallBackground.blurLight,
            CallBackground.blur,
            for (final b in CallBackdrop.values) CallBackground.image(b),
          ];
          for (final b in all) {
            final r = tester.getRect(find.descendant(of: tile(b), matching: find.byType(GestureDetector)).first);
            expect(r.width, greaterThanOrEqualTo(48), reason: '$tag ${b.id} width');
            expect(r.height, greaterThanOrEqualTo(48), reason: '$tag ${b.id} height');
          }
          // "Yana" qatori ham sig'adi.
          await pump(
            tester,
            CallMoreSheet(session: session, effects: true),
            size: size,
            pad: pad,
            lang: lang,
            scale: scale,
          );
          expect(tester.takeException(), isNull, reason: '$tag more');
          _expectWhole(tester, '$tag more');
        });
      }
    }
  }
}
