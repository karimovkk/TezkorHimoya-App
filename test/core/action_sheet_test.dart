import 'dart:async';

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
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Pastki oyna yadrosi (2026-11-23, egasi: "bottom modalkalar dizaynini
// to'g'irlab chiq"): ildiz navigatori (tab ildizidan ochilsa ham pastki
// menyu yopiq), 48 pt tepa va tutqich (32×4, tepadan 22 pt), uy chizig'i
// ustidagi tugmalar (34 pt xavfsiz hudud), so'rov paytida tutqichdan ham
// sudralmaydi, sarlavha tor ekranda so'z o'rtasidan bo'linmaydi (haqiqiy
// Onest bilan), yagona "Saqlanmagan o'zgarishlar" oynasi va `confirmDialog`.

const _home = 34.0;
const _status = 59.0;

/// [open] ni bosadigan tugmali oddiy sahifa; ilova temasi, tili, matn
/// kattaligi va iPhone'dagidek xavfsiz hudud (tepada 59, pastda 34 pt).
Future<void> _pump(
  WidgetTester tester,
  void Function(BuildContext context) open, {
  double width = 393,
  double height = 852,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  double keyboard = 0,
}) async {
  // Oldingi o'tishdagi daraxt (va ochiq oyna) yopiladi — har o'tish toza ilovadan.
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: _status * 3, bottom: keyboard > 0 ? 0 : _home * 3);
  tester.view.viewPadding = const FakeViewPadding(top: _status * 3, bottom: _home * 3);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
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

/// Oddiy tasdiq oynasi (natija — [onResult] ga).
void Function(BuildContext) _confirm({
  String title = 'Ishni hozir boshlaysizmi?',
  bool enableDrag = true,
  bool busy = false,
  bool canPop = true,
  void Function(Object? result)? onResult,
}) => (context) async {
  final r = await showActionSheet<bool>(
    context,
    enableDrag: enableDrag,
    builder: (sheet) => ActionSheet(
      icon: AppIcons.duoHandshake,
      title: title,
      lead: 'Mijoz xabar oladi, javob muddati boshlanadi.',
      busy: busy,
      canPop: canPop,
      confirmLabel: 'Boshlash',
      onConfirm: () => Navigator.of(sheet).pop(true),
      cancelLabel: 'Orqaga',
      onCancel: () => Navigator.of(sheet).pop(false),
    ),
  );
  onResult?.call(r);
};

/// So'rov ketayotgan oyna: [gate] tugaguncha band, so'ng yopiladi.
class _BusySheet extends StatefulWidget {
  const _BusySheet({required this.gate});

  final Completer<void> gate;

  @override
  State<_BusySheet> createState() => _BusySheetState();
}

class _BusySheetState extends State<_BusySheet> {
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    await widget.gate.future;
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ActionSheet(
    icon: AppIcons.duoHandshake,
    title: 'Qabul qilasizmi?',
    busy: _busy,
    canPop: !_busy,
    confirmLabel: 'Qabul qilish',
    onConfirm: _go,
    cancelLabel: 'Orqaga',
    onCancel: () => Navigator.of(context).pop(false),
  );
}

Rect _sheetRect(WidgetTester tester) => tester.getRect(find.byType(BottomSheet));

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('frame: 48 pt top on every sheet; a draggable one draws the 32×4 handle 22 pt from the top', (
    tester,
  ) async {
    await _pump(tester, _confirm());
    await _open(tester);
    final sheet = _sheetRect(tester);
    final handle = find.byKey(const ValueKey('sheet-handle'));
    expect(handle, findsOneWidget);
    expect(tester.getSize(handle), const Size(32, 4));
    expect(tester.getTopLeft(handle).dy - sheet.top, 22);
    expect(tester.getCenter(handle).dx, sheet.center.dx);
    // Belgi (oyna tarkibi) aynan 48 pt dan boshlanadi.
    expect(tester.getTopLeft(find.byType(IconBadge)).dy - sheet.top, greaterThanOrEqualTo(SheetFrame.top));
    expect(tester.getTopLeft(find.byType(SingleChildScrollView)).dy - sheet.top, SheetFrame.top);
    await tester.tap(find.text('Orqaga'));
    await tester.pumpAndSettle();

    // Matn yoziladigan oyna (sudralmaydi): tutqich yo'q, tepa — baribir 48 pt.
    await _pump(tester, _confirm(enableDrag: false));
    await _open(tester);
    expect(find.byKey(const ValueKey('sheet-handle')), findsNothing);
    expect(tester.getTopLeft(find.byType(SingleChildScrollView)).dy - _sheetRect(tester).top, SheetFrame.top);
  });

  testWidgets('safe area: "Back" ends above the 34 pt home indicator; with the keyboard up — no extra gap', (
    tester,
  ) async {
    await _pump(tester, _confirm());
    await _open(tester);
    final screen = tester.view.physicalSize.height / 3;
    final back = tester.getRect(find.widgetWithText(WideButton, 'Orqaga'));
    expect(back.bottom, lessThanOrEqualTo(screen - _home - 20 + 0.5), reason: 'button above the home indicator');
    expect(back.bottom, greaterThanOrEqualTo(screen - _home - 20 - 0.5), reason: 'only one safe area, not two');

    // Klaviatura chiqqanda oyna uning ustiga ko'tariladi (xavfsiz hudud qo'shilmaydi).
    await _pump(tester, _confirm(), keyboard: 300);
    await _open(tester);
    final up = tester.getRect(find.widgetWithText(WideButton, 'Orqaga'));
    expect(up.bottom, moreOrLessEquals(screen - 300 - 20, epsilon: 0.5));
  });

  testWidgets('root navigator: from a tab-root page the sheet covers the bottom bar (the bar is not tappable)', (
    tester,
  ) async {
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
                        builder: (c) => TextButton(onPressed: () => _confirm()(c), child: const Text('open')),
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
                  builder: (_, _) => const Scaffold(body: Text('B page')),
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
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    await _open(tester);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'the barrier covers the tab bar');
    final route = ModalRoute.of(tester.element(find.byType(ActionSheet)))!;
    expect(route.navigator, same(root.currentState), reason: 'opened on the root navigator');
    // Menyu bosilmaydi: uning joyida oynaning o'zi turadi — tab almashmaydi.
    final tab = tester.getCenter(find.text('B'));
    expect(tester.getRect(find.byType(BottomSheet)).contains(tab), isTrue);
    await tester.tapAt(tab);
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsOneWidget);
    expect(find.text('B page'), findsNothing);
    // Fon (oyna tepasida) bosilsa — faqat oyna yopiladi, tab o'sha.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
    expect(find.text('B page'), findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  testWidgets('busy: neither the handle nor the body drags it away, nor back or the barrier; idle — drag closes', (
    tester,
  ) async {
    final gate = Completer<void>();
    bool? result;
    await _pump(tester, (context) async {
      result = await showActionSheet<bool>(context, builder: (_) => _BusySheet(gate: gate));
    });
    await _open(tester);
    await tester.tap(find.text('Qabul qilish'));
    await tester.pump();
    final handle = find.byKey(const ValueKey('sheet-handle'));
    // Tutqichdan (ilgari ushlanmasdi) va tarkibdan sudrash.
    await tester.dragFrom(tester.getCenter(handle), const Offset(0, 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ActionSheet), findsOneWidget);
    await tester.drag(find.text('Qabul qilasizmi?'), const Offset(0, 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ActionSheet), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(20, 120));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ActionSheet), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(result, isTrue);

    // Band bo'lmasa — tutqichdan sudrab yopiladi.
    result = null;
    await _pump(tester, _confirm(onResult: (r) => result = r as bool?));
    await _open(tester);
    await tester.dragFrom(tester.getCenter(find.byKey(const ValueKey('sheet-handle'))), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
    expect(result, isNull);
  });

  testWidgets('the handle reads as "dismiss" to a screen reader and closes the sheet (not while busy)', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _confirm());
    await _open(tester);
    final label = MaterialLocalizations.of(tester.element(find.byType(ActionSheet))).modalBarrierDismissLabel;
    // Tutqich tuguni (48×48) — fon (butun ekran) emas.
    final grip = find.semantics.byPredicate(
      (n) => n.label == label && n.rect.width <= 48.5 && n.rect.height <= 48.5,
      describeMatch: (_) => 'the sheet handle',
    );
    expect(grip, findsOne);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    tester.semantics.tap(grip);
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);

    await _pump(tester, _confirm(canPop: false));
    await _open(tester);
    tester.semantics.tap(grip);
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsOneWidget, reason: 'PopScope keeps a busy sheet');
    handle.dispose();
  });

  testWidgets('discard sheet: red warning, the common texts and "Back"; true only on confirm', (tester) async {
    final l = kitL10n('uz');
    bool? result;
    await _pump(tester, (context) async => result = await showDiscardSheet(context));
    await _open(tester);
    final sheet = tester.widget<ActionSheet>(find.byType(ActionSheet));
    expect(sheet.danger, isTrue);
    expect(sheet.icon, AppIcons.duoWarning);
    expect(find.text(l.commonDiscardTitle), findsOneWidget);
    expect(find.text(l.commonDiscardText), findsOneWidget);
    final cs = Theme.of(tester.element(find.byType(ActionSheet))).colorScheme;
    expect(tester.widget<IconBadge>(find.byType(IconBadge)).color, cs.error);
    await tester.tap(find.text(l.commonBack));
    await tester.pumpAndSettle();
    expect(result, isFalse);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.commonDiscardConfirm));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('confirmDialog is a bottom sheet now (no AlertDialog): same API, danger is red', (tester) async {
    final l = kitL10n('uz');
    bool? result;
    await _pump(
      tester,
      (context) async => result = await confirmDialog(
        context,
        title: l.profileSessionRevokeTitle,
        message: l.profileSessionRevokeText,
        confirmLabel: l.profileSessionRevoke,
        danger: true,
        icon: AppIcons.duoDevices,
      ),
    );
    await _open(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    final sheet = tester.widget<ActionSheet>(find.byType(ActionSheet));
    expect(sheet.danger, isTrue);
    expect(sheet.icon, AppIcons.duoDevices);
    expect(find.text(l.profileSessionRevokeText), findsOneWidget);
    await tester.tap(find.text(l.commonCancel));
    await tester.pumpAndSettle();
    expect(result, isFalse);

    await _pump(tester, (context) async => result = await confirmDialog(context, title: l.profileSignOutTitle));
    await _open(tester);
    expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).danger, isFalse);
    expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).icon, AppIcons.duoWarning);
    await tester.tap(find.text(l.commonConfirm));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('title: real ARB titles never split a word at 320 pt × text ×2 (real Onest), all scripts', (
    tester,
  ) async {
    for (final lang in kitLangs) {
      final l = kitL10n(lang);
      final titles = [
        l.commonDiscardTitle,
        l.sellerKitDeclineTitle,
        l.sellerProfileV3VerifyAskTitle,
        l.sellerWorkStartConfirmTitle,
      ];
      for (final title in titles) {
        for (final scale in kitScales) {
          await _pump(
            tester,
            _confirm(title: title),
            width: 320,
            height: 700,
            lang: lang,
            scale: scale,
          );
          await _open(tester);
          final fit = find.byWidgetPredicate((w) => w is FitText && w.text == title);
          expect(fit, findsOneWidget, reason: '$lang ×$scale "$title"');
          expectWhole(tester, '$lang ×$scale "$title"');
          await closeKit(tester);
        }
      }
    }
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × ×1/1.3/2 × light/dark: nothing is cut, buttons ≥ 48 pt', (tester) async {
    for (final dark in [false, true]) {
      for (final lang in kitLangs) {
        final l = kitL10n(lang);
        for (final width in kitWidths) {
          for (final scale in kitScales) {
            await _pump(
              tester,
              (context) => showDiscardSheet(context),
              width: width,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            await _open(tester);
            expectWhole(tester, '$lang $width ×$scale dark:$dark');
            for (final b in [l.commonDiscardConfirm, l.commonBack]) {
              final button = find.widgetWithText(WideButton, b);
              await tester.ensureVisible(button);
              expect(tester.getSize(button).height, greaterThanOrEqualTo(48), reason: '$lang $width ×$scale $b');
            }
            await closeKit(tester);
          }
        }
      }
    }
  });
}
