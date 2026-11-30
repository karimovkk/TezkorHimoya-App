// "Xizmatlarim" — holat kartaning o'zida (2026-11-24, egasi: `design/
// references/image copy 58.png` — "holatlarni cardning o'ziga ham chiqarish
// kerak; yaxshiroq icon"):
//   flutter test test_preview/seller_services_status_preview_test.dart
//   → build/previews/seller_services_status_*.png (375 × 812, xavfsiz hudud 44/34)
//
// Tarmoq yo'q — soxta API (`fakes/seller_services_fakes.dart`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';

import 'fakes/seller_services_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(375, 812);

/// iPhone 11 Pro xavfsiz hududi (notch 44, uy chizig'i 34).
void _insets(WidgetTester tester) {
  const insets = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

/// Pastki menyu bilan (SellerShell'dagidek; "Xizmatlarim" tanlangan).
class _WithTabs extends StatelessWidget {
  const _WithTabs();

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
          AppTabItem(label: l.shellRequests, icon: AppIcons.ordersNav, activeIcon: AppIcons.ordersNavActive, badge: 2),
          AppTabItem(label: 'AI', icon: AppIcons.ai, activeIcon: AppIcons.aiFill),
          AppTabItem(label: l.sellerV3KitTabServices, icon: AppIcons.store, activeIcon: _storeFill),
          AppTabItem(label: l.shellProfile, icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
        ],
      ),
    );
  }
}

Future<void> _fresh(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder f, {Duration after = const Duration(milliseconds: 600)}) async {
  if (f.evaluate().isEmpty) {
    final list = find.byType(Scrollable).first;
    try {
      await tester.scrollUntilVisible(f, 300, scrollable: list, maxScrolls: 20);
    } catch (_) {
      await tester.scrollUntilVisible(f, -300, scrollable: list, maxScrolls: 40);
    }
  }
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await tester.pump(after);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _page(
  WidgetTester tester,
  String name, {
  PreviewSellerServicesApi? api,
  String lang = 'uz',
  double textScale = 1,
  bool dark = false,
  Size size = _phone,
}) async {
  _insets(tester);
  await savePreview(
    tester,
    name,
    const _WithTabs(),
    overrides: sellerServicesPreviewOverrides(api ?? PreviewSellerServicesApi()),
    lang: lang,
    textScale: textScale,
    dark: dark,
    size: size,
  );
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('list: collapsed cards with status glyphs', (tester) async {
    await _fresh(tester);
    await _page(tester, 'seller_services_status_list');
    await _fresh(tester);
    await _page(tester, 'seller_services_status_list_calm', api: PreviewSellerServicesApi(gateClosed: false));
  });

  for (final (name, id, gate) in [
    ('visible', 'svc-divorce', false),
    ('paused', 'svc-debt', false),
    ('inactive', 'svc-labour', false),
    ('setup', 'svc-meros', false),
    ('rules', 'svc-rent', true),
    ('gate_locked', 'svc-debt', true),
  ]) {
    testWidgets('expanded: $name', (tester) async {
      await _fresh(tester);
      await _page(tester, 'seller_services_status_${name}_base', api: PreviewSellerServicesApi(gateClosed: gate));
      await _tap(tester, find.byKey(ValueKey('svc-$id')));
      await tester.pump(const Duration(seconds: 1));
      await captureCurrent(tester, 'seller_services_status_$name');
    });
  }

  testWidgets('status change: the thumb slides, saving, saved', (tester) async {
    await _fresh(tester);
    await _page(tester, 'seller_services_status_change_base', api: PreviewSellerServicesApi(gateClosed: false));
    await _tap(tester, find.byKey(const ValueKey('svc-svc-divorce')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('svc-status-svc-divorce-paused')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await captureCurrent(tester, 'seller_services_status_change_sliding', frames: 0);
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'seller_services_status_change_saved');
  });

  testWidgets('glyphs: the status family', (tester) async {
    await _fresh(tester);
    await savePreview(
      tester,
      'seller_services_status_glyphs',
      Scaffold(
        body: Builder(
          builder: (context) {
            final cs = Theme.of(context).colorScheme;
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  for (final size in [18.0, 22.0, 40.0]) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final m in ServiceStatusMark.values)
                          ServiceStatusGlyph(m, size: size, brand: size > 30, color: cs.onSurfaceVariant),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  DecoratedBox(
                    decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final m in ServiceStatusMark.values)
                            ServiceStatusGlyph(m, size: 26, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      size: const Size(375, 260),
    );
  });
}
