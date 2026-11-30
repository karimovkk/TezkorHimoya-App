// Bosh sahifa tanishtiruvi (maskot oynasi va ko'rsatkichlar):
// flutter test test_preview/home_tour_preview_test.dart → build/previews/tour_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_tour.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/home_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  Future<void> tour(
    WidgetTester tester,
    String tag, {
    String lang = 'uz',
    bool dark = false,
    Size? size,
    double textScale = 1,
    bool swipes = false,
  }) async {
    // test_preview/ — test papkasi emas, lekin bu ham test.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final overrides = [
      ...basePreviewOverrides(),
      ...homePreviewOverrides(),
      prefsProvider.overrideWithValue(prefs),
      homeTourEnabledProvider.overrideWithValue(true),
    ];
    // Sahifa ochiladi, 1,2 s dan keyin tanishtiruv o'zi boshlanadi.
    await savePreview(
      tester,
      'tour_${tag}_0',
      const HomeScreen(),
      overrides: overrides,
      lang: lang,
      dark: dark,
      size: size ?? const Size(393, 852),
      textScale: textScale,
    );
    await captureCurrent(tester, 'tour_${tag}_1_sheet', frames: 4);
    // Salomdan keyin — kaftlar bilan "tushuntiradi".
    await captureCurrent(tester, 'tour_${tag}_1b_sheet', frames: 8);
    final l = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
    final coach = find.byType(CoachMarkView);
    // 2026-11-21, egasi: ko'rsatkich ostida "Orqaga" va "Keyin ko'raman" yo'q ("kerak emas, dizaynni buzyapti") —
    // faqat oq "Keyingisi" / "Tushunarli"; oldingi qadamga — o'ngga surish.
    void onlyAction(String shot) {
      expect(coach, findsOneWidget, reason: shot);
      for (final gone in [l.homeTourLater, l.commonBack]) {
        expect(
          find.descendant(of: coach, matching: find.text(gone)),
          findsNothing,
          reason: '$shot: "$gone"',
        );
      }
    }

    await tester.tap(find.text(l.homeTourStart));
    await captureCurrent(tester, 'tour_${tag}_2_ai', frames: 9);
    onlyAction('2_ai');
    // 2026-11-21 tartibi: AI → "Xizmatlar" kartasi → "Avtoavariya (YTH)" → "Tezkor navbatchi advokat" → SOS.
    await tester.tap(find.text(l.homeTourNext));
    await captureCurrent(tester, 'tour_${tag}_3_services', frames: 10);
    onlyAction('3_services');
    if (swipes) {
      // Barmoq chapga surmoqda (hali qo'yib yuborilmagan): matn, tugmalar va robot ergashadi, strelka so'nadi.
      final g = await tester.startGesture(tester.getCenter(coach));
      await g.moveBy(const Offset(-20, 0));
      await g.moveBy(const Offset(-60, 0));
      await captureCurrent(tester, 'tour_${tag}_3a_swiping', frames: 1);
      await g.up();
      await captureCurrent(tester, 'tour_${tag}_3b_traffic', frames: 10);
      onlyAction('3b_traffic');
      // O'ngga surish — oldingi qadam: sahifa "Xizmatlar" kartasiga qaytadi; keyin yana chapga.
      await tester.drag(coach, const Offset(170, 0));
      await captureCurrent(tester, 'tour_${tag}_3c_back', frames: 10);
      expect(find.text(l.homeTourServicesText), findsOneWidget, reason: '3c_back');
      onlyAction('3c_back');
      await tester.drag(coach, const Offset(-170, 0));
      await captureCurrent(tester, 'tour_${tag}_3d_traffic_again', frames: 10);
      onlyAction('3d_traffic_again');
    } else {
      await tester.tap(find.text(l.homeTourNext));
      await captureCurrent(tester, 'tour_${tag}_3b_traffic', frames: 10);
      onlyAction('3b_traffic');
    }
    await tester.tap(find.text(l.homeTourNext));
    await captureCurrent(tester, 'tour_${tag}_4_urgent', frames: 10);
    onlyAction('4_urgent');
    await tester.tap(find.text(l.homeTourNext));
    await captureCurrent(tester, 'tour_${tag}_4b_sos', frames: 10);
    onlyAction('4b_sos');
    await tester.tap(find.text(l.homeTourDone));
    await captureCurrent(tester, 'tour_${tag}_5_after', frames: 4);
    expect(prefs.homeTourDone, isTrue);
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('home tour (uz, swipes)', (tester) => tour(tester, 'uz', swipes: true));
  testWidgets('home tour (ru, dark)', (tester) => tour(tester, 'ru', lang: 'ru', dark: true));
  testWidgets('home tour (en, 320 pt)', (tester) => tour(tester, 'en320', lang: 'en', size: const Size(320, 640)));
  testWidgets(
    'home tour (uz_Cyrl, 375 pt, text x1.3)',
    (tester) => tour(tester, 'cyrl375x13', lang: 'uz_Cyrl', size: const Size(375, 667), textScale: 1.3),
  );
  // Eng tor ekran va eng katta matn: matn joyiga sig'masa — kesilmaydi, o'z joyida suriladi.
  testWidgets(
    'home tour (uz, 320x568, text x2)',
    (tester) => tour(tester, 'uz320x2', size: const Size(320, 568), textScale: 2),
  );
}
