import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/availability_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/onboarding_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/practice_area_picker_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';

import '../../../../test_preview/fakes/seller_profile_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Advokat profili va ichki sahifalari (v3 "A", 2026-11-21) haqiqiy shriftlar
// bilan: 320–430 pt × uz / uz_Cyrl / ru / en (+ yangi lotin) × tizim matni
// ×1 / ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z o'rtasidan
// bo'linmaydi, toshib ketmaydi; bosiladigan joylar ≥ 48 pt. Ma'lumot —
// xotiradagi soxta omborlar (tarmoq yo'q).

late Prefs _prefs;

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  String role = 'advokat',
  bool limited = false,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: sellerProfileOverrides(prefs: _prefs, role: role, limited: limited),
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Daraxt yopiladi: taymerlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan
/// (matn maydonlarining ichki yozuvlari — [_expectFieldsWhole] da).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Matn maydonlarining yorlig'i, izohi va xatosi ham "…" bilan kesilmaydi.
void _expectFieldsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Ochiladigan kapsulalarning hammasini ochadi (ichi ham tekshirilsin).
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  final n = capsules.evaluate().length;
  for (var i = 0; i < n; i++) {
    // Ochiq turganlari (initiallyOpen) yopilmasin.
    if (tester.widget<InfoCapsule>(capsules.at(i)).initiallyOpen) continue;
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    await tester.ensureVisible(inks.first);
    await tester.pumpAndSettle();
    await tester.tap(inks.first);
    await tester.pumpAndSettle();
  }
}

final _achievementConfig = AchievementConfig.fromJson(const {
  'process_stages': [
    {'value': 'pre_investigation', 'label': 'Tergovgacha tekshiruv'},
    {'value': 'inquiry', 'label': 'Surishtiruv'},
    {'value': 'preliminary_investigation', 'label': 'Dastlabki tergov'},
    {'value': 'court', 'label': 'Sud'},
  ],
  'result_scopes': [
    {'value': 'full', 'label': "To'liq oqlov"},
    {'value': 'partial', 'label': 'Qisman yutuq'},
  ],
  'evidence': {
    'required': true,
    'min_files': 1,
    'max_files': 5,
    'max_file_size_bytes': 10485760,
    'allowed_extensions': ['pdf', 'jpg', 'png'],
  },
  'description': {'min_length': 30, 'max_length': 2000},
});

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    _prefs = await previewPrefs();
  });

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  // Prototipdagi sahifalar — to'liq jadval.
  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('profile tab and profile edit: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            const SellerProfileScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 2600 * scale + 600,
          );
          _expectWhole(tester, 'profile');
          await _close(tester);

          await _pump(
            tester,
            const SellerProfileEditScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 2800 * scale + 600,
          );
          _expectWhole(tester, 'edit');
          _expectFieldsWhole(tester, 'edit');
          await _close(tester);
        });
      }
    }
  }

  // Qolgan sahifalar — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin) va matn kattaligida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('inner pages: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          Future<void> page(String where, Widget screen, {double tall = 1800, bool limited = false}) async {
            await _pump(
              tester,
              screen,
              width: width,
              lang: lang,
              scale: scale,
              height: tall * scale + 600,
              limited: limited,
            );
            await _openCapsules(tester);
            _expectWhole(tester, where);
            await _close(tester);
          }

          await page('profile (limited)', const SellerProfileScreen(), tall: 2700, limited: true);
          await page('public', const SellerPublicProfileScreen(), tall: 2300);
          await page('public (hidden)', const SellerPublicProfileScreen(), tall: 1800, limited: true);
          await page('availability', const AvailabilityScreen(), tall: 2100);
          await page('licence', const LicenseScreen(), tall: 1700);
          await page('achievements', const AchievementsScreen(), tall: 2600);
          await page('experience', const ExperienceScreen(), tall: 2200);
          await page('verification', const OnboardingScreen(), tall: 1400, limited: true);
        });
      }
    }
  }

  // Formalar, tanlash sahifasi va pastki oynalar (yorliq va izohlar ham butun).
  for (final width in [320.0, 430.0]) {
    for (final lang in langs) {
      for (final scale in [1.3, 2.0]) {
        testWidgets('forms and sheets: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          Future<void> form(String where, Widget screen) async {
            await _pump(tester, screen, width: width, lang: lang, scale: scale, height: 1800 * scale + 600);
            _expectWhole(tester, where);
            _expectFieldsWhole(tester, where);
            await _close(tester);
          }

          await form('licence form', const LicenseFormScreen());
          await form('achievement form', AchievementFormScreen(config: _achievementConfig));
          await form('experience form', const ExperienceFormScreen(kind: ExperienceItem.categoryKind));
          await form('pre-advocate form', const ExperienceFormScreen(kind: ExperienceItem.preAdvocateKind));

          // Yo'nalishlar sahifasi (bitta guruh ochiq).
          await _pump(
            tester,
            const PracticeAreaPickerScreen(selected: ['family-divorce'], advocate: false),
            width: width,
            lang: lang,
            scale: scale,
            height: 2400 * scale,
          );
          await tester.tap(find.text(l.sellerCabinetPaFamily));
          await tester.pumpAndSettle();
          _expectWhole(tester, 'areas');
          await _close(tester);

          // Profil tahriri oynalari: hudud va tillar.
          Future<void> sheet(String where, String row) async {
            await _pump(tester, const SellerProfileEditScreen(), width: width, lang: lang, scale: scale, height: 1000);
            final f = find.text(row);
            // Sahifa dangasa ro'yxat (F.I.Sh. va to'liqlik qatori tepada) — qator
            // ekrandan uzoqda bo'lsa hali qurilmagan: surib topiladi.
            await tester.scrollUntilVisible(f, 240, scrollable: find.byType(Scrollable).first);
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
            expect(find.byType(BottomSheet), findsOneWidget, reason: where);
            _expectWhole(tester, where);
            _expectFieldsWhole(tester, where);
            await _close(tester);
          }

          await sheet('region sheet', l.sellerCabinetRegion);
          await sheet('languages sheet', l.sellerCabinetLanguages);

          // Javob muddati oynasi.
          // «Ish vaqti nima beradi» kartasi (2026-11-28) sahifani uzaytirdi — muddat qatori ham quriladigan balandlik.
          await _pump(tester, const AvailabilityScreen(), width: width, lang: lang, scale: scale, height: 2100 * scale);
          final dl = find.text(l.sellerProfileV3Minutes(30));
          await tester.ensureVisible(dl);
          await tester.pumpAndSettle();
          await tester.tap(dl);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'deadline sheet');
          _expectFieldsWhole(tester, 'deadline sheet');
          await _close(tester);
        });
      }
    }
  }

  testWidgets('tap targets are at least 48 pt', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (name, screen, tall, limited) in <(String, Widget, double, bool)>[
      ('profile', const SellerProfileScreen(), 2600, false),
      ('profile (limited)', const SellerProfileScreen(), 2700, true),
      ('edit', const SellerProfileEditScreen(), 2800, false),
      ('public', const SellerPublicProfileScreen(), 2300, false),
      ('availability', const AvailabilityScreen(), 1500, false),
      ('licence', const LicenseScreen(), 1700, false),
      ('achievements', const AchievementsScreen(), 2600, false),
      ('experience', const ExperienceScreen(), 2200, false),
      ('verification', const OnboardingScreen(), 1400, true),
    ]) {
      await _pump(tester, screen, width: 393, lang: 'uz', height: tall, limited: limited);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: name);
      await _close(tester);
    }
    semantics.dispose();
  });
}
