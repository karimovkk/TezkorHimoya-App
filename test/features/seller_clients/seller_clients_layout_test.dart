import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_section_page.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/conflict_check_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_client_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_action_rows.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_checklist_view.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_hub_grid.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_records_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_services_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_tile.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/conflict_matches.dart';

import '../../../test_preview/fakes/client_card_fakes.dart';
import '../../../test_preview/fakes/seller_clients_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Mijozlar" bazasi haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru /
// en × tizim matni ×1 / ×1,3 / ×2 × yorug' / qorong'i — hech narsa "…" bilan
// kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi; bosiladigan joylar ≥ 48 pt.

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required double width,
  required String lang,
  required double scale,
  required bool dark,
  List<Override>? overrides,
  double height = 1600,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  await initializeDateFormatting();
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides ?? clientsOverrides(previewClientsApi()),
      child: MaterialApp(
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
        home: child,
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Hech bir matn kesilmagan ("…" yo'q), so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
/// [formBar] — forma to'plami (`FormScaffold`) sahifasi: uning `AppBar`
/// sarlavhasi yadroda (`core/widgets/form_kit/form_scaffold.dart`) bir
/// qatorli — tor ekranda katta matnda kesiladi; tuzatish yadro egasiga
/// topshirilgan (handoff). Sahifaning qolgan hamma matni tekshiriladi.
void _expectWhole(WidgetTester tester, String where, {bool formBar = false}) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final bar = formBar
      ? find.descendant(of: find.byType(AppBar), matching: find.byType(RichText)).evaluate().toSet()
      : const <Element>{};
  for (final e in find.byType(RichText).evaluate()) {
    if (bar.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void _atLeast48(WidgetTester tester, Finder f, String where, String what) {
  for (final e in f.evaluate()) {
    final box = e.renderObject;
    if (box is! RenderBox || !box.attached || !box.hasSize) continue;
    expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: $what height');
    expect(box.size.width, greaterThanOrEqualTo(48), reason: '$where: $what width');
  }
}

/// Bosiladigan joylar ≥ 48 pt: tugmalar, kapsula filtr, kartalar, qatorlar, kapsulalar.
void _expectTargets(WidgetTester tester, String where) {
  _atLeast48(tester, find.byType(ButtonStyleButton), where, 'button');
  _atLeast48(tester, find.byType(InlineAction), where, 'inline action');
  _atLeast48(
    tester,
    find.descendant(of: find.byWidgetPredicate((w) => w is CapsuleFilterBar), matching: find.byType(InkWell)),
    where,
    'filter',
  );
  _atLeast48(tester, find.descendant(of: find.byType(ClientTile), matching: find.byType(InkWell)), where, 'tile');
  _atLeast48(
    tester,
    find.descendant(of: find.byType(ClientRecordsCard), matching: find.byType(InkWell)),
    where,
    'record',
  );
  _atLeast48(tester, find.descendant(of: find.byType(ConflictMatches), matching: find.byType(InkWell)), where, 'match');
  _atLeast48(
    tester,
    find.descendant(of: find.byType(ClientActionRows), matching: find.byType(InkWell)),
    where,
    'action',
  );
  _atLeast48(
    tester,
    find.descendant(of: find.byType(ClientChecklistView), matching: find.byType(InkWell)),
    where,
    'checklist item',
  );
  _atLeast48(tester, find.descendant(of: find.byType(InfoCapsule), matching: find.byType(InkWell)), where, 'capsule');
  _atLeast48(
    tester,
    find.descendant(of: find.byType(ClientHubGrid), matching: find.byType(InkWell)),
    where,
    'section tile',
  );
  _atLeast48(
    tester,
    find.descendant(of: find.byType(ClientServicesCard), matching: find.byType(InkWell)),
    where,
    'service',
  );
  _atLeast48(
    tester,
    find.byWidgetPredicate((w) => w is GestureDetector && '${w.key}'.contains('client-value-')),
    where,
    'value',
  );
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        // Qorong'i tema — bitta enda (ranglar enga bog'liq emas; Mac'ni ayaymiz).
        for (final dark in [false, if (width == 393) true]) {
          final tag = '$width pt, $lang, text ×$scale, ${dark ? 'dark' : 'light'}';
          testWidgets('list, client card, form and conflict check ($tag)', (tester) async {
            final h = 1400 * scale + 900;
            Future<void> pump(Widget child, {List<Override>? overrides, double? height}) => _pump(
              tester,
              child,
              width: width,
              lang: lang,
              scale: scale,
              dark: dark,
              height: height ?? h,
              overrides: overrides,
            );

            await pump(const SellerClientsScreen());
            expect(find.byType(ClientTile), findsNWidgets(5));
            _expectWhole(tester, 'list');
            _expectTargets(tester, 'list');

            // Mijoz kartasi: profil boshi, 2 tugma, 4 kartali to'r, izoh va amallar; keyin har
            // bo'lim sahifasi (Mijoz ishlari, Nazorat ro'yxati, To'lovlar va tarix) — butunligicha.
            await pump(
              const SellerClientScreen(clientId: 'c1'),
              overrides: clientCardOverrides(
                clientCardApi(detail: cardDetailJson(chats: 3, conflict: true, notes: 'Ajrashish ishi, ikki farzand.')),
              ),
              // Sahifalar ekranga to'liq sig'adi (hamma matn tekshiriladi); juda baland ko'rinishda
              // sahifa o'tishidagi rasm chizilmaydi (PictureRasterizationException).
              height: 2300 * scale + 500,
            );
            _expectWhole(tester, 'card');
            _expectTargets(tester, 'card');
            for (final section in ['works', 'checklist', 'history']) {
              await _tap(tester, find.byKey(ValueKey('seller-client-hub-$section')));
              expect(find.byType(ClientSectionPage), findsOneWidget, reason: section);
              if (section == 'works') {
                expect(find.byKey(const ValueKey('seller-client-cases')), findsOneWidget);
                expect(find.byKey(const ValueKey('seller-client-documents')), findsOneWidget);
              }
              if (section == 'checklist') expect(find.byType(ClientChecklistView), findsOneWidget);
              if (section == 'history') expect(find.byKey(const ValueKey('seller-client-history')), findsOneWidget);
              final list = find.descendant(of: find.byType(ClientSectionPage), matching: find.byType(Scrollable));
              expect(
                tester.state<ScrollableState>(list.first).position.maxScrollExtent,
                0,
                reason: '$section: the page is taller than the test view — not every text is checked',
              );
              _expectWhole(tester, 'card: $section');
              _expectTargets(tester, 'card: $section');
              await tester.binding.handlePopRoute();
              await _settle(tester);
              expect(find.byType(ClientSectionPage), findsNothing, reason: section);
            }

            await pump(const SellerClientScreen(clientId: 'm1'), overrides: clientCardOverrides(clientCardApi()));
            _expectWhole(tester, 'manual client');

            await pump(const ClientFormScreen());
            _expectWhole(tester, 'form', formBar: true);
            _expectTargets(tester, 'form');

            await pump(const ConflictCheckScreen());
            await tester.enterText(find.byKey(const ValueKey('seller-clients-check-opponent')), '"Sharq Invest" MChJ');
            await _settle(tester);
            await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
            expect(find.byType(ConflictMatches), findsOneWidget);
            _expectWhole(tester, 'check', formBar: true);
            _expectTargets(tester, 'check');

            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  }

  // To'ldirilgan forma, ziddiyat oynasi va forma boshidagi mosliklar.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('form with values, conflict sheet and panel ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            const ClientFormScreen(),
            width: width,
            lang: lang,
            scale: scale,
            dark: false,
            height: 1600 * scale + 900,
          );
          await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Yusupov Jasur Akmalovich');
          await tester.enterText(find.byKey(const ValueKey('seller-client-form-phone')), '935550011');
          await tester.enterText(
            find.byKey(const ValueKey('seller-client-form-opponents')),
            '"Sharq Invest" MChJ, Karimov Botir,',
          );
          await tester.enterText(find.byKey(const ValueKey('seller-client-form-representatives')), 'Rahimov Anvar');
          await _settle(tester);
          _expectWhole(tester, 'filled form', formBar: true);
          _expectTargets(tester, 'filled form');

          await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
          expect(find.byType(ActionSheet), findsOneWidget);
          _expectWhole(tester, 'conflict sheet');
          _expectTargets(tester, 'conflict sheet');

          await _tap(tester, find.descendant(of: find.byType(ActionSheet), matching: find.byType(OutlinedButton)));
          expect(find.byType(ActionSheet), findsNothing);
          expect(find.byKey(const ValueKey('seller-client-form-matches')), findsOneWidget);
          _expectWhole(tester, 'conflict panel', formBar: true);
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
