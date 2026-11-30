import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/app_lock_gate.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../helpers/app_harness.dart';

void main() {
  // Testlar host'da (iOS emas) ishlaydi: oddiy Material menyu tekshiriladi.
  testWidgets('Material fallback: labels, badge, lock and taps', (tester) async {
    final taps = <int>[];
    expect(AppTabBar.native, isFalse);
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          bottomNavigationBar: AppTabBar(
            currentIndex: 0,
            onTap: taps.add,
            items: const [
              AppTabItem(label: 'Bosh', icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
              AppTabItem(label: 'Xabarlar', icon: AppIcons.chatsNav, activeIcon: AppIcons.chatsNavActive, badge: 120),
              AppTabItem(
                label: "So'rovlar",
                icon: AppIcons.work,
                activeIcon: AppIcons.workActive,
                badge: 3,
                locked: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Bosh'), findsOneWidget);
    // Katta son qisqartiriladi; yopiq bo'limda son emas, qulf.
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('3'), findsNothing);
    expect(find.byIcon(AppIcons.lock), findsOneWidget);

    await tester.tap(find.text('Xabarlar'));
    await tester.tap(find.text("So'rovlar"));
    expect(taps, [1, 2]);
  });

  group('labels stay on one line (real fonts)', () {
    setUpAll(loadPreviewFonts);

    // Mijoz menyusi (2026-11-18): "Buyurtmalar" — eng uzun nom.
    const sets = {
      'uz': ['Bosh sahifa', 'Xizmatlar', 'AI', 'Buyurtmalar', 'Profil'],
      'ru': ['Главная', 'Услуги', 'AI', 'Заказы', 'Профиль'],
      'en': ['Home', 'Services', 'AI', 'Orders', 'Profile'],
    };

    for (final width in [320.0, 360.0, 393.0]) {
      for (final MapEntry(key: lang, value: labels) in sets.entries) {
        for (final text in [1.0, 1.3]) {
          testWidgets('$lang, $width pt, text ×$text', (tester) async {
            tester.view.physicalSize = Size(width * 3, 2000);
            tester.view.devicePixelRatio = 3;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
                  child: child!,
                ),
                home: Scaffold(
                  bottomNavigationBar: AppTabBar(
                    currentIndex: 3,
                    onTap: (_) {},
                    items: [
                      for (final l in labels)
                        AppTabItem(label: l, icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final heights = {for (final l in labels) l: tester.getSize(find.text(l)).height};
            final line = heights['AI']!;
            for (final MapEntry(key: l, value: h) in heights.entries) {
              expect(h, closeTo(line, 0.5), reason: '"$l" wrapped to a second line at $width pt');
            }
          });
        }
      }
    }

    test('label scale: 1 when everything fits, never below 0.55', () {
      final style = AppTheme.light().navigationBarTheme.labelTextStyle!.resolve({WidgetState.selected});
      double scale(double width, List<String> labels) => AppTabBar.labelScale(
        labels: labels,
        style: style,
        slotWidth: width / labels.length,
        scaler: TextScaler.noScaling,
      );
      expect(scale(430, sets['ru']!), 1);
      expect(scale(430, sets['en']!), 1);
      final narrow = scale(320, sets['uz']!);
      expect(narrow, lessThan(1));
      expect(narrow, greaterThanOrEqualTo(0.55));
      expect(scale(320, ['Kabinet', "So'rovlar", 'Xabarlar', 'Profil']), 1, reason: 'seller bar unchanged');
    });
  });

  // iOS 26+ shisha menyu (2026-11-21): tanlangan bo'lim linzasi qo'shni nomni
  // yopmasin — nomlar o'zgarmaydi, kerak bo'lsagina shrift kichrayadi. Nomlar
  // eni — UIKit o'lchagani (iOS 27.2 simulyatori, o'rta qalinlik), 375 pt'da
  // linzaning qo'shni nomga kirishi ham o'sha yerda o'lchangan (10 pt: 4,5).
  group('native glass bar label size', () {
    final uikit = {
      'uz': {
        10.0: [57.3, 47.0, 10.3, 60.7, 26.4],
        9.5: [55.0, 45.0, 9.6, 58.0, 25.4],
        9.0: [52.3, 43.0, 9.3, 55.4, 24.0],
        8.5: [49.6, 40.6, 9.0, 52.6, 23.0],
        8.0: [47.0, 38.7, 8.4, 49.7, 21.6],
      },
      'uz_Cyrl': {
        10.0: [62.0, 56.4, 10.3, 64.3, 46.3],
        9.5: [59.4, 53.7, 9.7, 61.4, 44.4],
        9.0: [56.7, 51.4, 9.4, 58.4, 42.0],
        8.5: [53.7, 48.6, 9.0, 55.6, 40.0],
        8.0: [50.7, 46.0, 8.3, 52.7, 37.7],
      },
      'ru': {
        10.0: [40.6, 35.3, 10.3, 37.4, 46.3],
      },
    };
    const labels = ['a', 'b', 'c', 'd', 'e'];
    double size(String lang, double width) =>
        AppTabBar.nativeLabelSize(labels, width, (label, s) => uikit[lang]![s]![labels.indexOf(label)]);

    test('the model matches what UIKit drew at 375 pt (10 pt: the lens covered "Xizmatlar" by ~4.5 pt)', () {
      expect(AppTabBar.nativeLensOverlap(uikit['uz']![10.0]!, 375), closeTo(4.5, 0.5));
      expect(AppTabBar.nativeLensOverlap(uikit['uz']![8.5]!, 375), closeTo(2.2, 0.5));
      expect(AppTabBar.nativeLensOverlap(uikit['uz']![10.0]!, 430), lessThan(0));
    });

    test('only when they do not fit: smaller labels at 375 pt, the standard 10 pt on wider phones and in ru', () {
      expect(size('uz', 375), 8.5);
      expect(size('uz', 390), 9.5);
      expect(size('uz', 402), 10);
      expect(size('uz', 430), 10);
      expect(size('ru', 375), 10);
      expect(size('uz_Cyrl', 375), AppTabBar.nativeLabelMin, reason: 'never below the floor');
      expect(size('uz_Cyrl', 430), 10);
    });

    test('the seller bar (4 tabs) keeps 10 pt even at 375 pt', () {
      expect(AppTabBar.nativeLensOverlap([57.3, 60.7, 43.6, 26.4], 375), lessThan(0));
    });
  });

  group('lockAware (app lock)', () {
    testWidgets('no lock scope → visible', (tester) async {
      await tester.pumpWidget(
        Builder(builder: (context) => AppTabBar.lockAware(context, const SizedBox(key: ValueKey('bar')))),
      );
      final v = tester.widget<Visibility>(find.byType(Visibility));
      expect(v.visible, isTrue);
    });

    testWidgets('covered by the lock → hidden but kept (state, animation, size)', (tester) async {
      await tester.pumpWidget(
        AppLockScope(
          covering: true,
          child: Builder(builder: (context) => AppTabBar.lockAware(context, const SizedBox(key: ValueKey('bar')))),
        ),
      );
      final v = tester.widget<Visibility>(find.byType(Visibility));
      expect(v.visible, isFalse);
      expect(v.maintainState, isTrue);
      expect(v.maintainAnimation, isTrue);
      expect(v.maintainSize, isTrue);
    });
  });
}
