import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_offer_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_document_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_rules_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/reassignment_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_missing.dart';

import '../../../../test_preview/fakes/base_fakes.dart';
import '../../../../test_preview/fakes/seller_cabinet_fakes.dart';
import '../../../../test_preview/fakes/seller_work_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Advokat "Buyurtmalar" tabi, buyurtma va taklif sahifalari (2026-11-21, v3 "A")
// haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en (+ yangi lotin) ×
// tizim matni ×1 / ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z o'rtasidan
// bo'linmaydi, toshib ketmaydi; bosiladigan joylar ≥ 48 pt; qorong'i tema va
// "Harakatni kamaytirish". Ma'lumot — xotiradagi soxta omborlar (tarmoq yo'q).

/// Navbatchi yurist: rol siyosati hech narsani yopmagan (takliflar ham bor).
class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-seller', 'role': 'yurist', 'name': 'Dilnoza Rahimova'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: SellerAccess.fromJson(previewSellerCabinetJson()),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

/// Integrator sahifaga ulaydigan bo'limlar (hujjat, qoidalar, qayta
/// biriktirish) — sahifa tartibida, sahifa chetlari bilan.
class _Sections extends ConsumerWidget {
  const _Sections({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(sellerOrderProvider(orderId)).value;
    return Scaffold(
      appBar: AppBar(),
      body: o == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                OrderDocumentSection(c: SellerOrderCase.of(o)),
                OrderRulesSection(orderId: o.id),
                ReassignmentSection(order: o),
              ],
            ),
    );
  }
}

/// Ekran ilova temasi va tilida, [scale] matn kattaligida.
Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
  bool still = false,
}) async {
  // Har ekran yangi provayderlar bilan (oldingisining holati o'tmasin).
  await tester.pumpWidget(const SizedBox());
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
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(_Session.new),
        ...basePreviewOverrides().skip(1),
        prefsProvider.overrideWithValue(prefs),
        ...sellerWorkPreviewOverrides(),
      ],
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: still),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await _settle(tester);
}

/// Kirish animatsiyalari tugaguncha kadrlar (sanoqlar har soniyada yangilanadi —
/// `pumpAndSettle` tugamasligi mumkin).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 14; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Daraxt yopiladi: sanoq taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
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

/// Yopiq kapsulalarning hammasini ochadi (ichi ham tekshirilsin).
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  final n = capsules.evaluate().length;
  for (var i = 0; i < n; i++) {
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    // Ochiq turgani (ichida ajratuvchi chiziq bor) yopilmaydi.
    if (find.descendant(of: capsules.at(i), matching: find.byType(Divider)).evaluate().isNotEmpty) continue;
    final title = inks.first;
    await tester.ensureVisible(title);
    await _settle(tester);
    await tester.tap(title);
    await _settle(tester);
  }
}

/// "Buyurtmalar" tabida filtrni tanlaydi (qator surilgan bo'lsa — avval ko'rinadigan joyga).
Future<void> _filter(WidgetTester tester, String label) async {
  final pill = find.descendant(of: find.byType(CapsuleFilterBar<SellerOrdersFilter>), matching: find.text(label));
  await tester.ensureVisible(pill);
  await _settle(tester);
  await tester.tap(pill);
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
        testWidgets('tab and an open order: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          // Hamma karta qurilsin (katta matnda kartalar baland).
          final tall = 4200 * scale + 1600;
          await _pump(tester, const RequestsScreen(), width: width, lang: lang, scale: scale, height: tall);
          // Kirishda «Hammasi»: yangi, faol va yakunlangan bitta ro'yxatda.
          expect(
            tester
                .widget<CapsuleFilterBar<SellerOrdersFilter>>(find.byType(CapsuleFilterBar<SellerOrdersFilter>))
                .value,
            SellerOrdersFilter.all,
          );
          _expectWhole(tester, 'all');
          await _filter(tester, l.sellerWorkStageNew);
          _expectWhole(tester, 'new');
          await _filter(tester, l.sellerWorkStageActive);
          // 2026-11-28: faol va yakunlanganlar — oddiy qatorlar (SellerOrderRow).
          expect(find.byType(SellerOrderRow), findsNWidgets(5), reason: 'every active row is built');
          _expectWhole(tester, 'active');
          await _filter(tester, l.sellerWorkStageCompleted);
          expect(find.byType(SellerOrderRow), findsNWidgets(3));
          _expectWhole(tester, 'done');
          await _close(tester);

          await _pump(
            tester,
            const SellerOrderScreen(orderId: sellerWorkPreviewOrderId),
            width: width,
            lang: lang,
            scale: scale,
            height: 2600 * scale + 800,
          );
          expect(find.byType(SellerCaseCard), findsOneWidget, reason: 'the order is loaded');
          await _openCapsules(tester);
          _expectWhole(tester, 'order');
          await _close(tester);
        });
      }
    }
  }

  // Qolgan holatlar — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin) va matn kattaligida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('every other state: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final id in [
            sellerWorkPreviewAwaitingOrderId,
            sellerWorkPreviewPaidOrderId,
            sellerWorkPreviewReviewOrderId,
            sellerWorkPreviewDoneOrderId,
            sellerWorkPreviewReworkOrderId,
            sellerWorkPreviewDeliveredOrderId,
            sellerWorkPreviewReassignedOrderId,
            'ord-paused',
            'ord-pending',
            'ord-cancelled',
          ]) {
            await _pump(
              tester,
              SellerOrderScreen(orderId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 2400 * scale + 800,
            );
            expect(find.byType(SellerCaseCard), findsOneWidget, reason: '$id is loaded');
            await _openCapsules(tester);
            _expectWhole(tester, id);
            await _close(tester);
          }
          // Integrator ulaydigan bo'limlar va topilmagan buyurtma.
          await _pump(
            tester,
            const _Sections(orderId: sellerWorkPreviewOrderId),
            width: width,
            lang: lang,
            scale: scale,
            height: 2400 * scale + 800,
          );
          expect(find.byType(InfoCapsule), findsNWidgets(3), reason: 'document, rules and reassignment');
          await _openCapsules(tester);
          _expectWhole(tester, 'sections');
          await _close(tester);
          for (final id in ['ord-gone']) {
            await _pump(
              tester,
              Scaffold(
                appBar: AppBar(),
                body: SellerOrderMissing(orderId: id),
              ),
              width: width,
              lang: lang,
              scale: scale,
              height: 1600 * scale + 600,
            );
            _expectWhole(tester, 'missing $id');
            await _close(tester);
          }
          for (final id in [sellerWorkPreviewOfferId, 'off-labor', 'off-family']) {
            await _pump(
              tester,
              SellerOfferScreen(offerId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 1600 * scale + 600,
            );
            await _openCapsules(tester);
            _expectWhole(tester, id);
            await _close(tester);
          }
        });
      }
    }
  }

  testWidgets('dark theme and reduced motion: nothing cut, no errors', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    await _pump(tester, const RequestsScreen(), width: 393, lang: 'uz', height: 4800, dark: true, still: true);
    await _filter(tester, l.sellerWorkStageActive);
    _expectWhole(tester, 'active, dark');
    await _close(tester);
    for (final id in [
      sellerWorkPreviewOrderId,
      sellerWorkPreviewAwaitingOrderId,
      sellerWorkPreviewDoneOrderId,
      sellerWorkPreviewReworkOrderId,
      sellerWorkPreviewDeliveredOrderId,
    ]) {
      await _pump(
        tester,
        SellerOrderScreen(orderId: id),
        width: 393,
        lang: 'uz',
        height: 2600,
        dark: true,
        still: true,
      );
      await _openCapsules(tester);
      _expectWhole(tester, '$id, dark');
      await _close(tester);
    }
    await _pump(
      tester,
      const _Sections(orderId: sellerWorkPreviewOrderId),
      width: 393,
      lang: 'uz',
      height: 2600,
      dark: true,
      still: true,
    );
    await _openCapsules(tester);
    _expectWhole(tester, 'sections, dark');
    await _close(tester);
  });

  testWidgets('tap targets are at least 48 pt (active list, order and offer pages)', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    final handle = tester.ensureSemantics();
    await _pump(tester, const RequestsScreen(), width: 393, lang: 'uz', height: 4800);
    await _filter(tester, l.sellerWorkStageActive);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: 'active');
    await _filter(tester, l.sellerWorkStageCompleted);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: 'done');
    await _close(tester);
    for (final id in [
      sellerWorkPreviewOrderId,
      sellerWorkPreviewAwaitingOrderId,
      sellerWorkPreviewReviewOrderId,
      sellerWorkPreviewDoneOrderId,
      sellerWorkPreviewReworkOrderId,
      sellerWorkPreviewDeliveredOrderId,
      sellerWorkPreviewPaidOrderId,
    ]) {
      await _pump(tester, SellerOrderScreen(orderId: id), width: 393, lang: 'uz', height: 4400);
      await _openCapsules(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: id);
      await _close(tester);
    }
    await _pump(
      tester,
      const SellerOfferScreen(offerId: sellerWorkPreviewOfferId),
      width: 393,
      lang: 'uz',
      height: 1600,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: 'offer');
    await _close(tester);
    await _pump(tester, const _Sections(orderId: sellerWorkPreviewOrderId), width: 393, lang: 'uz', height: 2600);
    await _openCapsules(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: 'sections');
    await _close(tester);
    await _pump(
      tester,
      Scaffold(
        appBar: AppBar(),
        body: const SellerOrderMissing(orderId: 'ord-gone'),
      ),
      width: 393,
      lang: 'uz',
      height: 1600,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: 'missing order');
    await _close(tester);
    handle.dispose();
  });
}
