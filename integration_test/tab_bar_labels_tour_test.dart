// Pastki menyu nomlari tor ekranda (iOS 26+ shisha menyu, 2026-11-21):
// tanlangan bo'lim linzasi qo'shni nomni yopmasin — nomlar o'zgarmaydi,
// kerak bo'lsa shrift biroz kichrayadi (`AppTabBar.nativeLabelSize`).
//
//   UDID=<375 pt simulyator> tool/design_tour.sh integration_test/tab_bar_labels_tour_test.dart img-live
//
// Har til va tanlangan bo'lim uchun `SHOT:` (rasm), hamda `TABBAR` qatori:
// menyu eni, tanlangan shrift va Flutter o'lchagan nomlar eni (UIKit bilan
// solishtirish uchun). Tarmoq yo'q.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

double _sfWidth(String label, double size) {
  final painter = TextPainter(
    text: TextSpan(
      text: label,
      style: TextStyle(fontFamily: 'CupertinoSystemText', fontSize: size, fontWeight: FontWeight.w500),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final w = painter.width;
  painter.dispose();
  return w;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('menyu nomlari: linza qo\'shni nomni yopmaydi', (tester) async {
    final locales = {
      'uz': const Locale('uz'),
      'uz_Cyrl': const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
      'ru': const Locale('ru'),
      'en': const Locale('en'),
    };
    for (final MapEntry(key: name, value: locale) in locales.entries) {
      final l = lookupAppLocalizations(locale);
      final labels = [l.shellHome, l.shellServices, l.shellAiTab, l.shellOrders, l.shellProfile];
      for (final index in [0, 1, 3]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            home: Builder(
              builder: (context) {
                if (index == 0) {
                  final width = MediaQuery.sizeOf(context).width;
                  final widths = [for (final s in labels) _sfWidth(s, 10).toStringAsFixed(1)];
                  final size = AppTabBar.nativeLabelSize(labels, width, _sfWidth);
                  // ignore: avoid_print
                  print('TABBAR $name w=$width size=$size flutterWidths@10=$widths');
                }
                return Scaffold(
                  extendBody: AppTabBar.native,
                  body: const ColoredBox(color: Color(0xFFF4F5F7), child: SizedBox.expand()),
                  bottomNavigationBar: AppTabBar(
                    currentIndex: index,
                    onTap: (_) {},
                    items: [
                      AppTabItem(label: labels[0], icon: AppIcons.homeNav, activeIcon: AppIcons.homeNavActive),
                      AppTabItem(label: labels[1], icon: AppIcons.lawyersNav, activeIcon: AppIcons.lawyersNavActive),
                      AppTabItem(label: labels[2], icon: AppIcons.aiNav, activeIcon: AppIcons.aiNavActive),
                      AppTabItem(label: labels[3], icon: AppIcons.ordersNav, activeIcon: AppIcons.ordersNavActive),
                      AppTabItem(label: labels[4], icon: AppIcons.profileNav, activeIcon: AppIcons.profileNavActive),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await _wait(1800);
        // ignore: avoid_print
        print('SHOT:tabbar_labels/${name}_$index');
        await _wait(1200);
      }
    }
  });
}
