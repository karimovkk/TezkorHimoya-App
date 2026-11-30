// «Hisobni o'chirish» (2026-11-27, App Store 5.1.1(v)): tushuntirish oynasi
// (nima o'chadi, nima saqlanadi, faol buyurtma, qaytarib bo'lmaydi),
// "Orqaga" — hech narsa ochilmaydi, qizil tugma — web sahifasi (til bo'yicha,
// kirill va yangi lotin — uz), ochilmasa qisqa xabar. Backendga so'rov yo'q.
// Haqiqiy shriftlar bilan 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / 1,3 / 2.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/account_deletion.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

void main() {
  final opened = <String>[];
  bool? result;

  Future<void> pump(
    WidgetTester tester, {
    String lang = 'uz',
    double width = 393,
    double text = 1,
    bool openOk = true,
  }) async {
    opened.clear();
    result = null;
    tester.view.physicalSize = Size(width, 852) * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () async => result = await showAccountDeletionSheet(
                  context,
                  open: (url) async {
                    opened.add(url);
                    return openOk;
                  },
                ),
                child: const Text('delete'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
  }

  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  test('web page by language: uz, ru, en; Cyrillic and new Latin — uz', () {
    expect(deletionUrl('uz'), '${Env.webBase}/uz/legal/account-deletion');
    expect(deletionUrl('ru'), '${Env.webBase}/ru/legal/account-deletion');
    expect(deletionUrl('en'), '${Env.webBase}/en/legal/account-deletion');
    expect(deletionUrl('de'), '${Env.webBase}/uz/legal/account-deletion');
  });

  testWidgets('the sheet explains what is deleted, what is kept, open orders and that it is final', (tester) async {
    await pump(tester);
    expect(find.byType(AccountDeletionSheet), findsOneWidget);
    for (final t in [
      l.profileDeleteSheetTitle,
      l.profileDeleteSheetLead,
      l.profileDeleteRemoved,
      l.profileDeleteKept,
      l.profileDeleteActive,
      l.profileDeleteFinal,
      l.profileDeleteContinue,
      l.commonBack,
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(opened, isEmpty, reason: 'nothing opens before the confirmation');
  });

  testWidgets('"Back" closes the sheet and opens nothing', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.text(l.commonBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.commonBack));
    await tester.pumpAndSettle();
    expect(find.byType(AccountDeletionSheet), findsNothing);
    expect(opened, isEmpty);
    expect(result, isFalse);
  });

  testWidgets('the red button opens the web page in the app language', (tester) async {
    await pump(tester);
    await tester.tap(find.text(l.profileDeleteContinue));
    await tester.pumpAndSettle();
    expect(opened, ['${Env.webBase}/uz/legal/account-deletion']);
    expect(result, isTrue);

    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    await pump(tester, lang: 'ru');
    await tester.tap(find.text(ru.profileDeleteContinue));
    await tester.pumpAndSettle();
    expect(opened, ['${Env.webBase}/ru/legal/account-deletion']);

    final cyrl = await AppLocalizations.delegate.load(previewLocale('uz_Cyrl'));
    await pump(tester, lang: 'uz_Cyrl');
    await tester.tap(find.text(cyrl.profileDeleteContinue));
    await tester.pumpAndSettle();
    expect(opened, ['${Env.webBase}/uz/legal/account-deletion']);
  });

  testWidgets('the page did not open — a short message, nothing else', (tester) async {
    await pump(tester, openOk: false);
    await tester.tap(find.text(l.profileDeleteContinue));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(l.commonLinkFailed), findsOneWidget);
    expect(result, isFalse);
  });

  group('real fonts', () {
    setUpAll(loadPreviewFonts);

    for (final width in [320.0, 375.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        testWidgets('${width.toInt()} pt, $lang × 1 / 1.3 / 2: nothing cut, both buttons reachable', (tester) async {
          final ll = await AppLocalizations.delegate.load(previewLocale(lang));
          for (final text in [1.0, 1.3, 2.0]) {
            await pump(tester, lang: lang, width: width, text: text);
            expect(tester.takeException(), isNull, reason: '$lang ×$text');
            for (final b in [ll.profileDeleteContinue, ll.commonBack]) {
              final f = find.text(b);
              await tester.ensureVisible(f);
              await tester.pumpAndSettle();
              final size = tester.getSize(find.ancestor(of: f, matching: find.byType(WideButton)));
              expect(size.height, greaterThanOrEqualTo(48), reason: '$b ×$text');
            }
            await tester.tap(find.text(ll.commonBack));
            await tester.pumpAndSettle();
            expect(find.byType(AccountDeletionSheet), findsNothing, reason: '$lang ×$text: Back closes');
          }
        });
      }
    }
  });
}
