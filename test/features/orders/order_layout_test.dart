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
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/orders_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Buyurtmalar sahifalari (2026-11-20, "Tanish karta") haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en (+ yangi lotin) × tizim matni ×1 / ×1,3 / ×2 —
// hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi;
// bosiladigan joylar ≥ 48 pt. Ma'lumot — xotiradagi soxta ombor (tarmoq yo'q).

/// Ekran ilova temasi va tilida, [scale] matn kattaligida; [height] — ro'yxatdagi hamma karta qurilsin.
Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda pul va sana ham shu yozuvda.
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
      overrides: [...basePreviewOverrides(), prefsProvider.overrideWithValue(prefs), ...ordersPreviewOverrides()],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Daraxt yopiladi: sanoq taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  // Umumiy matn maydoni (AppTextField) yorlig'i — shu bo'limdan tashqari.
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

/// Matn maydonlari ham (yorliq, izoh, yo'riqnoma): hech bir matn "…" bilan
/// kesilmagan. Maydon yorlig'i bir qatorli (`InputDecoration.labelText`) —
/// sig'masa kesiladi, shuning uchun yorliqlar qisqa, "ixtiyoriy" — izohda.
void _expectFieldsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final fields = find.byType(InputDecorator);
  expect(fields, findsWidgets, reason: '$where: the field is on screen');
  for (final e in find.descendant(of: fields, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Matnning chizilgan qismi (qatorlar birlashmasi) ekran koordinatalarida.
Rect _inkRect(RenderParagraph p) {
  final text = p.text.toPlainText();
  final boxes = p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length));
  var r = boxes.first.toRect();
  for (final b in boxes.skip(1)) {
    r = r.expandToInclude(b.toRect());
  }
  return MatrixUtils.transformRect(p.getTransformTo(null), r);
}

/// Ochiladigan kapsulalarning hammasini ochadi (ichi ham tekshirilsin).
Future<void> _openCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  final n = capsules.evaluate().length;
  for (var i = 0; i < n; i++) {
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    // Ochilmaydigan (ma'lumot) qator — bosiladigan joyi yo'q.
    if (inks.evaluate().isEmpty) continue;
    final title = inks.first;
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('list and an open case: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          // Hamma karta qurilsin (ish kartalari baland, katta matnda — yanada).
          await _pump(
            tester,
            const OrdersScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 2600 * scale + 1400,
          );
          expect(find.byType(OrderTile), findsNWidgets(7), reason: 'every card is built');
          _expectWhole(tester, 'list');
          await _close(tester);

          await _pump(
            tester,
            const OrderDetailScreen(orderId: ordersPreviewOrderId),
            width: width,
            lang: lang,
            scale: scale,
            height: 1400 * scale + 600,
          );
          await _openCapsules(tester);
          _expectWhole(tester, 'detail');
          await _close(tester);
        });
      }
    }
  }

  // Qolgan holatlar — eng tor va eng keng ekranda, hamma tilda va matn kattaligida (+ yangi lotin).
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('every other state: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final id in [
            ordersPreviewAwaitingOrderId,
            ordersPreviewResolutionOrderId,
            ordersPreviewDoneOrderId,
            ordersPreviewRatedOrderId,
            ordersPreviewCancelledOrderId,
            ordersPreviewRequestOrderId,
            ordersPreviewReviewOrderId,
            ordersPreviewPausedOrderId,
            ordersPreviewClosedOrderId,
            ordersPreviewDeliveredOrderId,
          ]) {
            await _pump(
              tester,
              OrderDetailScreen(orderId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 1800 * scale + 600,
            );
            _expectWhole(tester, id);
            await _close(tester);
          }
        });
      }
    }
  }

  // Matn maydonlari pastki oynalarda va baholashda (2026-11-20 tanqid): yorliq qisqa ("Sabab", "Izoh"),
  // "ixtiyoriy" — maydon ostidagi izohda (o'raladi) — hech narsa "…" bilan kesilmaydi.
  for (final width in [320.0, 393.0]) {
    for (final lang in ['ru', 'uz', 'uz_Cyrl', 'en']) {
      for (final scale in [1.3, 2.0]) {
        testWidgets('sheets and the rating field: labels are whole ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          Future<void> tapIn(Finder f) async {
            await tester.scrollUntilVisible(f, 150, scrollable: find.byType(Scrollable).first);
            await tester.pumpAndSettle();
            // Pastki "Chatni ochish" paneli chiqib, sahifa qisqargan bo'lishi mumkin — yana ko'rinadigan joyga.
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          Future<void> back([String? label]) async {
            final f = find.descendant(of: find.byType(BottomSheet), matching: find.text(label ?? l.ordersKeep));
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          // Bekor qilish (sabab ixtiyoriy).
          await _pump(
            tester,
            const OrderDetailScreen(orderId: ordersPreviewRequestOrderId),
            width: width,
            lang: lang,
            scale: scale,
          );
          await tapIn(find.text(l.ordersReviewProblemTitle));
          await tapIn(find.widgetWithText(OutlinedButton, l.ordersCancel));
          expect(find.byType(BottomSheet), findsOneWidget);
          _expectFieldsWhole(tester, 'cancel sheet');
          expect(find.text(l.ordersOptional), findsOneWidget);
          await back();
          await _close(tester);

          // Bekor qilishni so'rash (sabab majburiy).
          await _pump(
            tester,
            const OrderDetailScreen(orderId: ordersPreviewOrderId),
            width: width,
            lang: lang,
            scale: scale,
          );
          await tapIn(find.text(l.ordersReviewProblemTitle));
          await tapIn(find.widgetWithText(OutlinedButton, l.ordersReviewRequest));
          _expectFieldsWhole(tester, 'review sheet');
          await back();
          await _close(tester);

          // Tanlov: boshqa mutaxassis (izoh ixtiyoriy).
          await _pump(
            tester,
            const OrderDetailScreen(orderId: ordersPreviewResolutionOrderId),
            width: width,
            lang: lang,
            scale: scale,
          );
          await tapIn(find.text(l.ordersResolutionChoiceReassign));
          _expectFieldsWhole(tester, 'resolution sheet');
          await back(l.ordersResolutionBack);
          await _close(tester);

          // Baholash: past baho (1) — izoh maydoni va tushuntirish; so'ng shikoyat maydoni.
          await _pump(
            tester,
            const OrderDetailScreen(orderId: ordersPreviewDoneOrderId),
            width: width,
            lang: lang,
            scale: scale,
          );
          await tapIn(find.byTooltip('${l.ordersRatingStar(1)} — ${l.ordersRatingLabel1}'));
          _expectFieldsWhole(tester, 'rating field (low)');
          _expectWhole(tester, 'rating panel (low)');
          await tapIn(find.text(l.ordersComplaintOpen));
          _expectFieldsWhole(tester, 'complaint field');
          _expectWhole(tester, 'complaint form');
          await _close(tester);
        });
      }
    }
  }

  // Qadam nomlari bir-biriga yopishmaydi: tor ekran va katta matnda ham qo'shni nomlar orasida ≥ 8 pt
  // ("Запрос Оплата" bitta ibora bo'lib o'qilmasin).
  for (final lang in ['ru', 'uz_Cyrl', 'uz', 'en']) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('step labels keep a gap of at least 8 pt (320 pt, $lang, text ×$scale)', (tester) async {
        await _pump(tester, const OrdersScreen(), width: 320, lang: lang, scale: scale, height: 2600 * scale + 1400);
        final tracks = find.byType(CaseStepTrack);
        expect(tracks, findsWidgets);
        for (var k = 0; k < tracks.evaluate().length; k++) {
          final labels = tester.widget<CaseStepTrack>(tracks.at(k)).labels;
          final rects = [
            for (final e in find.descendant(of: tracks.at(k), matching: find.byType(RichText)).evaluate())
              if (labels.contains((e.renderObject! as RenderParagraph).text.toPlainText()))
                _inkRect(e.renderObject! as RenderParagraph),
          ]..sort((a, b) => a.left.compareTo(b.left));
          expect(rects, hasLength(4));
          for (var i = 0; i < 3; i++) {
            expect(
              rects[i + 1].left - rects[i].right,
              greaterThanOrEqualTo(8),
              reason: 'track $k: "${labels[i]}" and "${labels[i + 1]}" are too close',
            );
          }
        }
        await _close(tester);
      });
    }
  }

  // Ish kartasi boshi: 16 belgili haqiqiy raqam mutaxassis bilan bir qatorga sig'masa — mutaxassis
  // pastki qatorga tushadi (raqam bo'linmaydi); keng ekranda — yonma-yon.
  testWidgets('person card (2026-11-28): the case number sits beside the specialist; below them only when tight', (
    tester,
  ) async {
    Future<(Rect, Rect)> measure(double width, double scale) async {
      await _pump(
        tester,
        const OrderDetailScreen(orderId: ordersPreviewOrderId),
        width: width,
        lang: 'uz',
        scale: scale,
      );
      final number = tester.getRect(find.text('#MP-20261112-0418'));
      final person = tester.getRect(
        find.descendant(of: find.byType(OrderPersonCard), matching: find.byType(PersonAvatar)),
      );
      await _close(tester);
      return (number, person);
    }

    final (narrowNumber, narrowPerson) = await measure(320, 2);
    expect(narrowNumber.top, greaterThanOrEqualTo(narrowPerson.bottom), reason: '320 pt, ×2: below the specialist');
    final (wideNumber, widePerson) = await measure(430, 1);
    expect(wideNumber.left, greaterThan(widePerson.right), reason: '430 pt, ×1: side by side');
  });

  testWidgets('tap targets are at least 48 pt (list and case page)', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const OrdersScreen(), width: 393, lang: 'uz', height: 3600);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await _close(tester);
    for (final id in [ordersPreviewOrderId, ordersPreviewDoneOrderId, ordersPreviewRequestOrderId]) {
      await _pump(tester, OrderDetailScreen(orderId: id), width: 393, lang: 'uz', height: 2400);
      await _openCapsules(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: id);
      await _close(tester);
    }
    handle.dispose();
  });
}
