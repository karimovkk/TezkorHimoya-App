// Advokat/yurist profili va ichki sahifalari (v3 "A", 2026-11-21) ko'rinishi:
//   flutter test test_preview/seller_cabinet_preview_test.dart
//   → build/previews/seller_cabinet_*.png
// Profil tabi, "Profilni tahrirlash" (hudud, tillar, yo'nalishlar), "Mijozlar
// sizni qanday ko'radi", Ish vaqti, Guvohnoma, Yutuqlar, Tajriba va
// "Tasdiqdan o'tish". Tarmoq yo'q (soxta omborlar). Pastki oynalar iPhone
// xavfsiz hududi bilan — build/previews/sheets_seller_cabinet_*.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_history.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/availability_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/onboarding_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';

import 'fakes/seller_profile_fakes.dart';
import 'preview_harness.dart';

/// Ekrandagi holatni (masalan, ochilgan oyna yoki sahifa) qayta rasmga oladi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Dangasa ro'yxat (profil tahriri): qator hali qurilmagan bo'lsa — tik
  // ro'yxatni surib topiladi.
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late Prefs prefs;
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
    prefs = await previewPrefs();
  });

  testWidgets('profile tab', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_profile',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_full',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 2450),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_375',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(375, 812),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_dark',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      dark: true,
      size: const Size(393, 1600),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_yurist_full',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, role: 'yurist'),
      size: const Size(393, 2300),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_limited_full',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, limited: true),
      size: const Size(393, 2450),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_profile_ru',
      const SellerProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      lang: 'ru',
      size: const Size(393, 1600),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('profile edit', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_edit',
      const SellerProfileEditScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_edit_full',
      const SellerProfileEditScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 2700),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_edit_dark',
      const SellerProfileEditScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      dark: true,
      size: const Size(393, 2700),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_edit_yurist_full',
      const SellerProfileEditScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, role: 'yurist'),
      size: const Size(393, 2400),
    );
    await tester.pumpWidget(const SizedBox());

    // Hudud — pastdan oyna (viloyat va tuman), tillar — katakchalar, yo'nalishlar — sahifa.
    // Asos sahifa (`seller_cabinet_edit` bilan bir xil) — alohida saqlanmaydi.
    (await savePreview(
      tester,
      'seller_cabinet_edit_top',
      const SellerProfileEditScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
    )).deleteSync();
    await _tap(tester, find.text('Hudud'));
    await _capture(tester, 'seller_cabinet_edit_region');
    await tester.tap(find.text('Bekor qilish').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _tap(tester, find.text('Tillar'));
    await _capture(tester, 'seller_cabinet_edit_languages');
    await tester.tap(find.text('Bekor qilish').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _tap(tester, find.text("Qo'shish"));
    await _capture(tester, 'seller_cabinet_edit_areas');
    await tester.tap(find.text('Oila va nikoh'));
    await _capture(tester, 'seller_cabinet_edit_areas_open');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('how clients see you', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_public_full',
      const SellerPublicProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 2300),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_public_hidden',
      const SellerPublicProfileScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, limited: true),
      size: const Size(393, 1700),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('availability', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_availability_full',
      const AvailabilityScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 1500),
    );
    await _tap(tester, find.text('09:00').first);
    await _capture(tester, 'seller_cabinet_availability_time');
    await tester.tap(find.text('Bekor qilish').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _tap(tester, find.text('30 daqiqa'));
    await _capture(tester, 'seller_cabinet_availability_deadline');
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_availability_dark',
      const AvailabilityScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      dark: true,
      size: const Size(393, 1500),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('licence', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_license_full',
      const LicenseScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 1500),
    );
    await _tap(tester, find.text('Qayta yuborish'));
    await _capture(tester, 'seller_cabinet_license_form');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('achievements', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_achievements_full',
      const AchievementsScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 2600),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_achievements',
      const AchievementsScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
    );
    await _tap(tester, find.text("Yutuq qo'shish"));
    await _capture(tester, 'seller_cabinet_achievement_form');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('experience', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_experience_full',
      const ExperienceScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
      size: const Size(393, 2300),
    );
    await _tap(tester, find.text('Tekshiruvni bekor qilish'));
    await _capture(tester, 'seller_cabinet_experience_cancel');
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_experience',
      const ExperienceScreen(),
      overrides: sellerProfileOverrides(prefs: prefs),
    );
    await _tap(tester, find.text('Oldingi faoliyat'));
    await _capture(tester, 'seller_cabinet_experience_pre');
    await _tap(tester, find.text("Tashkilot qo'shish"));
    await _capture(tester, 'seller_cabinet_experience_form');
    await tester.pumpWidget(const SizedBox());
  });

  // 2026-11-23 (pastki oynalar): iPhone'dagidek xavfsiz hudud bilan — hudud va tillar
  // (tasdiq tugmalari uy chizig'i ustida), ish vaqti g'ildiragi, javob muddati
  // (ChoicePills), yagona qizil "Saqlanmagan o'zgarishlar" va tajriba tarixi
  // (balandligi mazmunga qarab, sarlavhasi Qoidalar oynasidagidek).
  testWidgets('sheets with the iPhone safe area', (tester) async {
    for (final dark in [false, true]) {
      final suffix = dark ? '_dark' : '';
      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_seller_cabinet_host',
        const SellerProfileEditScreen(),
        overrides: sellerProfileOverrides(prefs: prefs),
        dark: dark,
      )).deleteSync();
      await _tap(tester, find.text('Hudud'));
      await _capture(tester, 'sheets_seller_cabinet_region$suffix');
      await tester.tap(find.text('Bekor qilish').last);
      await tester.pump(const Duration(milliseconds: 500));
      await _tap(tester, find.text('Tillar'));
      await _capture(tester, 'sheets_seller_cabinet_languages$suffix');
      await tester.tap(find.text('Bekor qilish').last);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(const SizedBox());

      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_seller_cabinet_host',
        const AvailabilityScreen(),
        overrides: sellerProfileOverrides(prefs: prefs),
        dark: dark,
      )).deleteSync();
      await _tap(tester, find.text('09:00').first);
      await _capture(tester, 'sheets_seller_cabinet_time$suffix');
      await tester.tap(find.text('Bekor qilish').last);
      await tester.pump(const Duration(milliseconds: 500));
      await _tap(tester, find.text('30 daqiqa'));
      await _capture(tester, 'sheets_seller_cabinet_deadline$suffix');
      await tester.tap(find.text('Bekor qilish').last);
      await tester.pump(const Duration(milliseconds: 500));
      // Kun o'chirildi — chiqishda yagona "Saqlanmagan o'zgarishlar" oynasi.
      await _tap(tester, find.byType(Switch).first);
      await _back(tester);
      await _capture(tester, 'sheets_seller_cabinet_discard$suffix');
      await tester.pumpWidget(const SizedBox());

      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_seller_cabinet_host',
        const ExperienceScreen(),
        overrides: [
          ...sellerProfileOverrides(prefs: prefs),
          experienceHistoryProvider.overrideWith(
            (ref, id) async => ExperienceHistory.fromJson({
              'items': [
                {'id': 'v1', 'version': 1, 'status': 'changes_requested', 'submitted_at': '2026-10-02T09:00:00Z'},
                {'id': 'v2', 'version': 2, 'status': 'approved', 'submitted_at': '2026-10-12T09:00:00Z'},
              ],
              'reviews': [
                {
                  'id': 'r1',
                  'decision': 'changes_requested',
                  'reason': "Ish joyidan ma'lumotnoma muhri o'qilmayapti — aniqroq nusxa yuklang.",
                  'reviewed_at': '2026-10-04T11:20:00Z',
                },
                {'id': 'r2', 'decision': 'approved', 'reviewed_at': '2026-10-13T15:05:00Z'},
              ],
            }),
          ),
        ],
        dark: dark,
        size: const Size(393, 852),
      )).deleteSync();
      final history = find.text(lookupAppLocalizations(const Locale('uz')).sellerCabinetHistoryOpen).first;
      await _tap(tester, history);
      await _capture(tester, 'sheets_seller_cabinet_history$suffix');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('verification steps', (tester) async {
    await savePreview(
      tester,
      'seller_cabinet_onboarding_full',
      const OnboardingScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, limited: true),
      size: const Size(393, 1500),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'seller_cabinet_onboarding_dark',
      const OnboardingScreen(),
      overrides: sellerProfileOverrides(prefs: prefs, limited: true),
      dark: true,
      size: const Size(393, 1500),
    );
    await tester.pumpWidget(const SizedBox());
  });
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}

/// "Orqaga" (tizim tugmasi kabi): ildiz navigatorida eng ustidagi oyna yoki sahifa
/// (`PopScope` hisobga olinadi — saqlanmagan o'zgarishda oyna so'raydi).
Future<void> _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
