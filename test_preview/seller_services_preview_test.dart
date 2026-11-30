// "Xizmatlarim" (advokat/yurist tabi, 2026-11-21) ko'rinishi:
//   flutter test test_preview/seller_services_preview_test.dart
//   → build/previews/seller_services_*.png
//
// Tarmoq yo'q — soxta API (`fakes/seller_services_fakes.dart`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';

import 'fakes/seller_services_fakes.dart';
import 'preview_harness.dart';

/// Pastki menyu bilan (SellerShell'dagidek: Bosh sahifa · Buyurtmalar · AI ·
/// Xizmatlarim · Profil; "Xizmatlarim" tanlangan).
class _WithTabs extends StatelessWidget {
  const _WithTabs({this.locked = false});

  final bool locked;

  static const _storeFill = IconData(0xe470, fontFamily: 'PhosphorFill');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: const ServicesScreen(),
      bottomNavigationBar: AppTabBar(
        currentIndex: 3,
        onTap: (_) {},
        items: [
          AppTabItem(label: l.shellCabinet, icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
          AppTabItem(
            label: l.shellRequests,
            icon: AppIcons.ordersNav,
            activeIcon: AppIcons.ordersNavActive,
            badge: locked ? 0 : 2,
            locked: locked,
          ),
          AppTabItem(label: 'AI', icon: AppIcons.ai, activeIcon: AppIcons.aiFill, locked: locked),
          AppTabItem(label: l.sellerV3KitTabServices, icon: AppIcons.store, activeIcon: _storeFill),
          AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
        ],
      ),
    );
  }
}

final _uz = lookupAppLocalizations(const Locale('uz'));

/// Oldingi ko'rinishning daraxti (va ProviderScope holati) yopiladi — har
/// rasm o'z soxta ma'lumoti va sessiyasi bilan chizilsin.
Future<void> _fresh(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Karta hali qurilmagan bo'lishi mumkin (ro'yxat dangasa) — avval pastga,
  // topilmasa tepaga suriladi.
  if (f.evaluate().isEmpty) {
    // Tik ro'yxat (tepadagi filtr qatori ham suriladi — u emas).
    final list = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
    try {
      await tester.scrollUntilVisible(f, 300, scrollable: list, maxScrolls: 20);
    } catch (_) {
      await tester.scrollUntilVisible(f, -300, scrollable: list, maxScrolls: 40);
    }
  }
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await tester.pump(const Duration(milliseconds: 600));
  // Ochilgan karta ko'rinadigan qadar surilishi (ochilish tugagach boshlanadi) yakunlansin.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(loadPreviewFonts);

  // 2026-11-23: ixcham kartalar; bosilgan karta — pastki oyna (holat, sabab, qoidalar, o'chirish).
  testWidgets('list: collapsed cards and the take-orders switch (375×812)', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_list',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      size: const Size(375, 812),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_list_full',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      size: const Size(393, 1600),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_paused_all',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi(acceptingOrders: false)),
      size: const Size(375, 812),
    );
  });

  // Har holatdagi ochiq karta: ko'rinadi, sozlamalar yakunlanmagan, yangi qoidalar, pauzada, nofaol.
  for (final (name, service) in [
    ('visible', "Ajrashish bo'yicha maslahat"),
    ('setup', 'Meros hujjatlarini rasmiylashtirish'),
    ('rules', 'Ijara shartnomasini tekshirish va huquqiy xulosa'),
    ('paused', "Qarzni undirish bo'yicha da'vo tayyorlash"),
    ('inactive', "Ishdan noqonuniy bo'shatish bo'yicha maslahat"),
  ]) {
    testWidgets('expanded: $name (375×812)', (tester) async {
      await _fresh(tester);
      final base = await savePreview(
        tester,
        'seller_services_expanded_${name}_base',
        const _WithTabs(),
        overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
        size: const Size(375, 812),
      );
      base.deleteSync();
      await _tap(tester, find.text(service));
      await tester.pump(const Duration(seconds: 1));
      await captureCurrent(tester, 'seller_services_expanded_$name');
    });
  }

  testWidgets('expanded: dark, 320 ru, Cyrillic ×1.3, English ×2', (tester) async {
    for (final (name, lang, scale, dark, size) in [
      ('seller_services_expanded_dark', 'uz', 1.0, true, const Size(375, 812)),
      ('seller_services_expanded_320_ru', 'ru', 1.0, false, const Size(320, 900)),
      ('seller_services_expanded_cyrl_13', 'uz_Cyrl', 1.3, false, const Size(375, 1300)),
      ('seller_services_expanded_en_20', 'en', 2.0, false, const Size(320, 2400)),
    ]) {
      await _fresh(tester);
      final base = await savePreview(
        tester,
        '${name}_base',
        const _WithTabs(),
        overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
        lang: lang,
        textScale: scale,
        dark: dark,
        size: size,
      );
      base.deleteSync();
      // Nom tilga qarab o'zgaradi (kirill) — karta kaliti bo'yicha.
      await _tap(tester, find.byKey(const ValueKey('svc-svc-divorce')));
      await tester.pump(const Duration(seconds: 1));
      await captureCurrent(tester, name);
    }
  });

  testWidgets('list: dark, 320 ru, Cyrillic ×1.3, English ×2', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_dark',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      dark: true,
      size: const Size(393, 1500),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_320_ru',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      lang: 'ru',
      size: const Size(320, 1900),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_cyrl_13',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      lang: 'uz_Cyrl',
      textScale: 1.3,
      size: const Size(375, 2400),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_en_20',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      lang: 'en',
      textScale: 2,
      size: const Size(320, 4200),
    );
  });

  testWidgets('rules: open, one accepted, all accepted', (tester) async {
    final api = PreviewSellerServicesApi();
    await _fresh(tester);
    // Asos sahifa — faqat oyna ostida (alohida rasm sifatida saqlanmaydi).
    final base = await savePreview(
      tester,
      'seller_services_rules_base',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(api),
    );
    base.deleteSync();
    // Tuzatish kartaning o'zida (karta bosilsa tafsilotlar oynasi ochiladi — bu yerda kerak emas).
    await _tap(tester, find.text(_uz.sellerServicesV3RulesFix).first);
    await captureCurrent(tester, 'seller_services_rules');
    await _tap(tester, find.widgetWithText(FilledButton, _uz.sellerServicesV3RuleAccept).first);
    await captureCurrent(tester, 'seller_services_rules_progress');
    await _tap(tester, find.widgetWithText(FilledButton, _uz.sellerServicesV3RuleAccept).first);
    await captureCurrent(tester, 'seller_services_rules_done');
    await _tap(tester, find.widgetWithText(FilledButton, _uz.sellerServicesV3RulesReady));
    await captureCurrent(tester, 'seller_services_rules_after');
  });

  testWidgets('states: empty, unverified, locked yurist, locked advocate', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_empty',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi(kind: PreviewServicesCase.empty)),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_unverified',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi(kind: PreviewServicesCase.unverified)),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_locked_yurist',
      const _WithTabs(locked: true),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi(), role: PreviewServicesRole.limitedYurist),
    );
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_locked',
      const _WithTabs(locked: true),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi(), role: PreviewServicesRole.limitedAdvocate),
    );
  });

  testWidgets('gate: the row, the review sheet, one accepted, all accepted', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_gate',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
    );
    await _tap(tester, find.text(_uz.sellerServicesCfgGateAction));
    await captureCurrent(tester, 'seller_services_gate_review');
    await _tap(tester, find.widgetWithText(FilledButton, _uz.sellerServicesV3RuleAccept).first);
    await captureCurrent(tester, 'seller_services_gate_progress');
    await _tap(tester, find.widgetWithText(FilledButton, _uz.sellerServicesV3RuleAccept).first);
    await captureCurrent(tester, 'seller_services_gate_done');
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_gate_dark',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
      dark: true,
    );
  });

  testWidgets('search: more than eight services', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_search',
      const _WithTabs(),
      overrides: sellerServicesPreviewOverrides(
        PreviewSellerServicesApi(kind: PreviewServicesCase.many, gateClosed: false),
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'shartnoma');
    await tester.pump(const Duration(milliseconds: 400));
    await captureCurrent(tester, 'seller_services_search_query');
  });
}
