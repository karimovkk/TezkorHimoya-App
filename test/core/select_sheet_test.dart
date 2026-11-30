import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Tanlash oynasi (2026-11-23 — pastki oynalarda yagona uslub): ildiz
// navigatori, sarlavha (titleLarge w700) va variant matni bir chiziqda —
// chekkadan 20 pt, belgilar doim ko'k (xavfli — qizil, nofaol — kulrang),
// oxirgi variant uy chizig'i ustida, tor ekran va katta matnda hech narsa
// kesilmaydi.

const _home = 34.0;

Future<void> _pump(
  WidgetTester tester,
  void Function(BuildContext context) open, {
  double width = 393,
  double height = 852,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  // Oldingi o'tishdagi daraxt (va ochiq oyna) yopiladi — har o'tish toza ilovadan.
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: _home * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: _home * 3);
  addTearDown(tester.view.reset);
  final locale = kitLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: c!,
      ),
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open')),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Xizmat kartasidagi "⋮" amallari (namuna): tahrirlash, pauza, nofaol "Ulashish", o'chirish.
List<SelectOption<String>> _actions(AppLocalizations l) => [
  SelectOption(value: 'edit', label: l.commonEdit, icon: AppIcons.edit),
  SelectOption(value: 'share', label: l.commonCopy, icon: AppIcons.share, enabled: false),
  SelectOption(value: 'delete', label: l.commonDelete, icon: AppIcons.delete, destructive: true),
];

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('title: titleLarge w700; title and option text share the 20 pt edge; the frame gives the handle', (
    tester,
  ) async {
    final l = kitL10n('uz');
    await _pump(tester, (c) => showSelectSheet<String>(c, title: 'Amallar', options: _actions(l)));
    await _open(tester);
    final theme = Theme.of(tester.element(find.text('Amallar')));
    final title = tester.widget<Text>(find.text('Amallar'));
    expect(title.style?.fontSize, theme.textTheme.titleLarge?.fontSize);
    expect(title.style?.fontWeight, FontWeight.w700);
    final sheet = tester.getRect(find.byType(BottomSheet));
    expect(tester.getTopLeft(find.text('Amallar')).dx - sheet.left, 20);
    expect(tester.getTopLeft(find.text(l.commonDelete)).dx - sheet.left, greaterThanOrEqualTo(20));
    // Belgisiz variant matni ham aynan 20 pt da (belgili qatorda — belgi 20 pt da).
    expect(tester.getTopLeft(find.byIcon(AppIcons.edit)).dx - sheet.left, 20);
    expect(find.byKey(const ValueKey('sheet-handle')), findsOneWidget);
    expect(find.byType(SheetFrame), findsOneWidget);
  });

  testWidgets('icons: blue by default, red for a destructive option, grey and inert when disabled', (tester) async {
    final l = kitL10n('uz');
    String? picked = 'none';
    await _pump(tester, (c) async => picked = await showSelectSheet<String>(c, title: 'Amallar', options: _actions(l)));
    await _open(tester);
    final cs = Theme.of(tester.element(find.text('Amallar'))).colorScheme;
    expect(tester.widget<Icon>(find.byIcon(AppIcons.edit)).color, cs.primary);
    expect(tester.widget<Icon>(find.byIcon(AppIcons.delete)).color, cs.error);
    final disabled = tester.widget<Icon>(find.byIcon(AppIcons.share)).color!;
    expect(disabled, isNot(cs.primary));
    expect(disabled.b, closeTo(cs.onSurfaceVariant.b, 0.02), reason: 'grey');
    expect(tester.widget<Text>(find.text(l.commonCopy)).style?.color, cs.onSurfaceVariant);
    await tester.tap(find.text(l.commonCopy));
    await tester.pumpAndSettle();
    expect(find.text('Amallar'), findsOneWidget, reason: 'a disabled option does not close the sheet');
    await tester.tap(find.text(l.commonEdit));
    await tester.pumpAndSettle();
    expect(picked, 'edit');
  });

  testWidgets('the selected row: light blue with "✓"; the last option ends above the home indicator', (tester) async {
    final options = [for (var i = 1; i <= 6; i++) SelectOption(value: i, label: 'Variant $i')];
    await _pump(tester, (c) => showSelectSheet<int>(c, title: 'Tanlang', options: options, selected: 3));
    await _open(tester);
    expect(find.byIcon(AppIcons.check), findsOneWidget);
    final screen = tester.view.physicalSize.height / 3;
    final last = tester.getRect(find.ancestor(of: find.text('Variant 6'), matching: find.byType(InkWell)));
    expect(last.bottom, lessThanOrEqualTo(screen - _home), reason: 'not under the home indicator');
  });

  testWidgets('more than 8 options: a search field (20 pt edge) that filters', (tester) async {
    final options = [for (var i = 1; i <= 12; i++) SelectOption(value: i, label: 'Viloyat $i')];
    await _pump(tester, (c) => showSelectSheet<int>(c, title: 'Viloyat', options: options));
    await _open(tester);
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    expect(tester.getTopLeft(field).dx - tester.getRect(find.byType(BottomSheet)).left, 20);
    await tester.enterText(field, '12');
    await tester.pumpAndSettle();
    expect(find.text('Viloyat 12'), findsOneWidget);
    expect(find.text('Viloyat 3'), findsNothing);
  });

  testWidgets('root navigator: opened from a tab root it covers the bottom bar', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final root = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: root,
      initialLocation: '/a',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: shell.goBranch,
              destinations: const [
                NavigationDestination(icon: Icon(AppIcons.home), label: 'A'),
                NavigationDestination(icon: Icon(AppIcons.person), label: 'B'),
              ],
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/a',
                  builder: (context, _) => Scaffold(
                    body: Center(
                      child: Builder(
                        builder: (c) => TextButton(
                          onPressed: () => showSelectSheet<int>(
                            c,
                            title: 'Amallar',
                            options: const [SelectOption(value: 1, label: 'Tahrirlash')],
                          ),
                          child: const Text('open'),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/b',
                  builder: (_, _) => const Scaffold(body: Text('B')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('uz'),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(ModalRoute.of(tester.element(find.text('Tahrirlash')))!.navigator, same(root.currentState));
  });

  testWidgets('tap targets are at least 48 pt', (tester) async {
    final handle = tester.ensureSemantics();
    final l = kitL10n('uz');
    await _pump(tester, (c) => showSelectSheet<String>(c, title: 'Amallar', options: _actions(l)));
    await _open(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × ×1/1.3/2 × light/dark: no cut, no split word, no overflow', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      for (final lang in kitLangs) {
        final l = kitL10n(lang);
        for (final width in kitWidths) {
          for (final scale in kitScales) {
            await _pump(
              tester,
              (c) => showSelectSheet<String>(
                c,
                title: l.sellerCabinetServiceMore,
                options: [
                  SelectOption(value: 'edit', label: l.commonEdit, icon: AppIcons.edit, subtitle: l.commonDiscardText),
                  SelectOption(value: 'delete', label: l.commonDelete, icon: AppIcons.delete, destructive: true),
                ],
              ),
              width: width,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            await _open(tester);
            expectWhole(tester, '$lang $width ×$scale dark:$dark');
            await closeKit(tester);
          }
        }
      }
    }
  });
}
