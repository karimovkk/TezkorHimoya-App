import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_preset_grid.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_preset_tile.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'doc_requests_fakes.dart';
import 'doc_requests_test_app.dart';

const _list = 'GET /workspace/document-requests';
const _create = 'POST /workspace/document-requests';

Future<(AppLocalizations, List<Object?>)> _open(
  WidgetTester tester,
  DrFakeApi api, {
  Locale locale = const Locale('uz'),
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final results = <Object?>[];
  await tester.pumpWidget(
    drRouterApp(
      DrSheetHost(
        results: results,
        open: (context) => showDocRequestSheet(context, clientUserId: 'u-c', clientName: 'Aziz Karimov'),
      ),
      overrides: drOverrides(api, seller: true),
      locale: locale,
    ),
  );
  await tester.pump();
  await tester.tap(find.text('open'));
  await _settle(tester);
  return (AppLocalizations.of(tester.element(find.byType(DocRequestSheet))), results);
}

Future<void> _settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _card(String label) => find.descendant(of: find.byType(DocPresetGrid), matching: find.text(label));

DocPresetTile _tile(WidgetTester tester, String value) =>
    tester.widget<DocPresetTile>(find.byKey(ValueKey('doc-preset-$value')));

/// Oynaning o'zi (qobiqsiz): [width] enli ustunda, [scale] matn kattaligida.
Future<AppLocalizations> _pumpSheet(
  WidgetTester tester, {
  required double width,
  double scale = 1,
  String lang = 'uz',
}) async {
  tester.view.physicalSize = Size(width * 3, 2600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    drRouterApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: const Scaffold(
            body: SingleChildScrollView(
              child: DocRequestSheet(clientUserId: 'u-c', clientName: 'Aziz Karimov'),
            ),
          ),
        ),
      ),
      overrides: drOverrides(DrFakeApi({_list: (_) => []}), seller: true),
      locale: previewLocale(lang),
    ),
  );
  await _settle(tester, 4);
  return AppLocalizations.of(tester.element(find.byType(DocRequestSheet)));
}

void main() {
  testWidgets('presets: nothing is sent until a document is chosen; the canonical title and client go out', (
    tester,
  ) async {
    final api = DrFakeApi({_list: (_) => [], _create: (_) => drJson('r1', client: 'u-c')});
    final (l, results) = await _open(tester, api);
    expect(find.text(l.docRequestsAskTitle), findsOneWidget);
    expect(find.text(l.docRequestsAskLead('Aziz Karimov')), findsOneWidget);
    expect(find.byType(DocPresetTile), findsNWidgets(5));
    for (final v in DocPresetGrid.values) {
      expect(_card(DocPresetGrid.labelOf(l, v)), findsOneWidget);
    }
    final send = find.widgetWithText(WideButton, l.docRequestsSend);
    expect(tester.widget<WideButton>(send).onPressed, isNull, reason: 'choose a document first');

    await tester.tap(_card(l.docRequestsPresetPassport));
    await _settle(tester, 3);
    await tester.enterText(find.byType(TextField).last, '  Ikkala tomoni  ');
    await tester.tap(send);
    await _settle(tester, 3);
    expect(api.bodies[_create], {'client_user_id': 'u-c', 'title': 'Pasport nusxasi', 'message': 'Ikkala tomoni'});
    expect(find.byType(ProcessBadge), findsOneWidget);
    expect(find.text(l.docRequestsSent), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await _settle(tester, 4);
    expect(find.byType(DocRequestSheet), findsNothing, reason: 'closes by itself after 1.2 s');
    expect((results.single! as DocRequest).id, 'r1');
    expect(api.unexpected, isEmpty);
  });

  testWidgets('single choice: one card selected at a time, with the glyph of its kind', (tester) async {
    final api = DrFakeApi({_list: (_) => []});
    final (l, _) = await _open(tester, api);
    const glyphs = {
      'passport': 'assets/images/glyphs/person.png',
      'lease': 'assets/images/services/property.png',
      'employment': 'assets/images/services/labor.png',
      'court': 'assets/images/glyphs/gavel.png',
      DocPresetGrid.other: 'assets/images/glyphs/document.png',
    };
    expect(DocPresetGrid.values, glyphs.keys.toList(), reason: 'order: four presets, then "Boshqa hujjat"');
    for (final MapEntry(key: v, value: glyph) in glyphs.entries) {
      expect(_tile(tester, v).glyph, glyph);
      expect(DocPresetGrid.glyphOf(v), glyph);
      expect(File(glyph).existsSync(), isTrue, reason: glyph);
      // Bir rangli glif (tema ko'kiga bo'yalgan), fonsiz.
      final image = tester.widget<Image>(
        find.descendant(of: find.byKey(ValueKey('doc-preset-$v')), matching: find.byType(Image)),
      );
      expect(image.colorBlendMode, BlendMode.srcIn);
    }
    expect(find.byType(DocPresetTile).evaluate().where((e) => (e.widget as DocPresetTile).selected), isEmpty);

    await tester.tap(_card(l.docRequestsPresetLease));
    await _settle(tester, 3);
    await tester.tap(_card(l.docRequestsPresetCourt));
    await _settle(tester, 3);
    final selected = [
      for (final v in DocPresetGrid.values)
        if (_tile(tester, v).selected) v,
    ];
    expect(selected, ['court']);
  });

  testWidgets('semantics: buttons in one exclusive group, the chosen one is selected', (tester) async {
    final semantics = tester.ensureSemantics();
    final api = DrFakeApi({_list: (_) => []});
    final (l, _) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetEmployment));
    await _settle(tester, 3);
    for (final v in DocPresetGrid.values) {
      expect(
        tester.getSemantics(find.byKey(ValueKey('doc-preset-$v'))),
        isSemantics(
          label: DocPresetGrid.labelOf(l, v),
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
          isSelected: v == 'employment',
          isInMutuallyExclusiveGroup: true,
        ),
        reason: v,
      );
    }
    semantics.dispose();
  });

  testWidgets('Russian UI: the preset is still sent as canonical Uzbek', (tester) async {
    final api = DrFakeApi({_list: (_) => [], _create: (_) => drJson('r1')});
    final (l, _) = await _open(tester, api, locale: const Locale('ru'));
    await tester.tap(_card(l.docRequestsPresetLease));
    await _settle(tester, 3);
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSend));
    await _settle(tester, 3);
    expect(l.docRequestsPresetLease, 'Договор аренды');
    expect((api.bodies[_create]! as Map)['title'], 'Ijara shartnomasi');
  });

  testWidgets('"Boshqa hujjat": title required; contacts in title or note are blocked before any POST', (tester) async {
    final api = DrFakeApi({_list: (_) => [], _create: (_) => drJson('r1')});
    final (l, _) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetOther));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsTitleLabel), findsOneWidget);
    final send = find.widgetWithText(WideButton, l.docRequestsSend);
    // Pastki oyna tepasi endi 48 pt (w1-sheets): tugma ro'yxat oxirida — avval ko'rinadigan joyga suriladi.
    await tester.ensureVisible(send);
    await _settle(tester, 2);
    await tester.tap(send);
    await _settle(tester, 2);
    expect(find.text(l.docRequestsTitleRequired), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Ma\'lumot @advokat_uz ga');
    await tester.ensureVisible(send);
    await _settle(tester, 2);
    await tester.tap(send);
    await _settle(tester, 2);
    expect(find.text(l.commonContactBlocked), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Nikoh guvohnomasi');
    await tester.enterText(find.byType(TextField).last, 'Qo\'ng\'iroq qiling: +998 90 123 45 67');
    await tester.ensureVisible(send);
    await _settle(tester, 2);
    await tester.tap(send);
    await _settle(tester, 2);
    expect(find.text(l.commonContactBlocked), findsOneWidget);
    expect(api.count(_create), 0);

    await tester.enterText(find.byType(TextField).last, '');
    await tester.ensureVisible(send);
    await _settle(tester, 2);
    await tester.tap(send);
    await _settle(tester, 2);
    expect(api.bodies[_create], {'client_user_id': 'u-c', 'title': 'Nikoh guvohnomasi'});
  });

  testWidgets('"Boshqa hujjat" title: no counter under the field, still at most 120 characters', (tester) async {
    final api = DrFakeApi({_list: (_) => []});
    final (l, _) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetOther));
    await _settle(tester, 3);
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.maxLength, isNull, reason: 'no "21/120" counter');
    expect(
      field.inputFormatters?.whereType<LengthLimitingTextInputFormatter>().single.maxLength,
      DocRequestSheet.titleMax,
    );
    await tester.enterText(find.byType(TextField).first, 'a' * 130);
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text.length, DocRequestSheet.titleMax);
    expect(find.textContaining('/${DocRequestSheet.titleMax}'), findsNothing);
  });

  testWidgets('already pending for this client: a note and "Yana so\'rash"', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [drJson('r0', title: 'Sud qarori', client: 'u-c')],
      _create: (_) => drJson('r1', title: 'Sud qarori'),
    });
    final (l, _) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetCourt));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsAlreadyAsked), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.docRequestsAskAgain), findsOneWidget);
    await tester.tap(_card(l.docRequestsPresetPassport));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsAlreadyAsked), findsNothing);
    expect(find.widgetWithText(WideButton, l.docRequestsSend), findsOneWidget);
  });

  testWidgets('busy: the sheet can\'t be closed, cards are locked; errors stay in the sheet with the input kept', (
    tester,
  ) async {
    final gate = Completer<Object?>();
    final api = DrFakeApi({_list: (_) => [], _create: (_) => gate.future});
    final (l, results) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetEmployment));
    await _settle(tester, 2);
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSend));
    await _settle(tester, 2);
    for (final v in DocPresetGrid.values) {
      expect(_tile(tester, v).onTap, isNull, reason: 'no change of mind while sending');
    }
    // Fon bosilsa ham, "orqaga" ham yopmaydi.
    await tester.tapAt(const Offset(20, 20));
    await _settle(tester, 2);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
    await nav.maybePop();
    await _settle(tester, 2);
    expect(find.byType(DocRequestSheet), findsOneWidget);
    gate.completeError(ApiError(404));
    await _settle(tester, 3);
    expect(find.text(l.docRequestsClientUnavailable), findsOneWidget);
    expect(find.byType(DocRequestSheet), findsOneWidget);
    expect(_tile(tester, 'employment').selected, isTrue, reason: 'the choice is kept');
    expect(_tile(tester, 'employment').onTap, isNotNull);
    expect(results, isEmpty);
  });

  testWidgets('422 title error is shown under the title field', (tester) async {
    final api = DrFakeApi({
      _list: (_) => [],
      _create: (_) => throw ApiError(422, fieldErrors: {'title': 'Nom juda uzun'}),
    });
    final (l, _) = await _open(tester, api);
    await tester.tap(_card(l.docRequestsPresetOther));
    await _settle(tester, 2);
    await tester.enterText(find.byType(TextField).first, 'Uzun nom');
    await tester.tap(find.widgetWithText(WideButton, l.docRequestsSend));
    await _settle(tester, 3);
    expect(find.text('Nom juda uzun'), findsOneWidget);
  });

  testWidgets('cards and buttons are at least 48 pt', (tester) async {
    final api = DrFakeApi({_list: (_) => []});
    final (l, _) = await _open(tester, api);
    for (final v in DocPresetGrid.values) {
      final box = tester.getSize(
        find.descendant(of: find.byKey(ValueKey('doc-preset-$v')), matching: find.byType(InkWell)),
      );
      expect(box.height, greaterThanOrEqualTo(48), reason: v);
      expect(box.width, greaterThanOrEqualTo(48), reason: v);
    }
    for (final b in find.byType(WideButton).evaluate()) {
      expect((b.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48));
    }
    expect(l.docRequestsWhich, isNotEmpty);
  });

  group('grid layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    /// Kartalar: ustunlar, bir xil shrift va balandlik, to'lmagan oxirgi qator o'rtada, nom butun.
    /// [columns] — kutilgan ustunlar (null — har qanday, faqat qoidalar tekshiriladi). Ustunlar soni.
    int expectGrid(WidgetTester tester, {int? columns, required String where}) {
      expect(tester.takeException(), isNull, reason: where);
      final tiles = [for (final v in DocPresetGrid.values) _tile(tester, v)];
      expect(tiles.map((t) => t.scale).toSet(), hasLength(1), reason: '$where: one font size on every card');
      expect(tiles.map((t) => t.lines).toSet(), hasLength(1), reason: '$where: one label height');
      final rects = [for (final v in DocPresetGrid.values) tester.getRect(find.byKey(ValueKey('doc-preset-$v')))];
      final grid = tester.getRect(find.byType(DocPresetGrid));
      // Qatorlar: bir xil tepadagilar.
      final rows = <double, List<Rect>>{};
      for (final r in rects) {
        rows.putIfAbsent(r.top.roundToDouble(), () => []).add(r);
      }
      final count = rows.values.first.length;
      if (columns != null) expect(count, columns, reason: '$where: columns');
      expect(tiles.every((t) => t.row == (count == 1)), isTrue, reason: '$where: rows only in one column');
      // Shrift haddan tashqari kichraymaydi: 3 ustunda ≥ 0,85, 2 ustunda ≥ 0,8 (aks holda ustun kamayadi).
      final floor = switch (count) {
        3 => DocPresetGrid.threeColumnScale,
        2 => DocPresetGrid.twoColumnScale,
        _ => DocPresetTile.minScale,
      };
      expect(tiles.first.scale, greaterThanOrEqualTo(floor), reason: '$where: font scale');
      expect(rows.length, (DocPresetGrid.values.length / count).ceil(), reason: '$where: rows');
      for (final row in rows.values) {
        expect(row.map((r) => r.height.round()).toSet(), hasLength(1), reason: '$where: same height in a row');
        expect(row.map((r) => r.width.round()).toSet(), hasLength(1), reason: '$where: same width');
        // To'lmagan qator o'rtada.
        final left = row.first.left - grid.left;
        final right = grid.right - row.last.right;
        expect((left - right).abs(), lessThan(1), reason: '$where: row is centred');
      }
      for (final e in find.descendant(of: find.byType(DocPresetGrid), matching: find.byType(RichText)).evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        final text = p.text.toPlainText();
        expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
        expect(
          p.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(p.size.width + 0.5),
          reason: '$where: "$text"',
        );
      }
      for (final r in rects) {
        expect(r.height, greaterThanOrEqualTo(48), reason: '$where: tap target');
      }
      return count;
    }

    testWidgets('three columns on a phone (3 + 2, the last two centred)', (tester) async {
      for (final lang in ['uz', 'ru', 'en']) {
        await _pumpSheet(tester, width: 393, lang: lang);
        expectGrid(tester, columns: 3, where: '393 $lang');
      }
    });

    testWidgets('two columns at 320 pt with larger text (2 + 2 + 1, the last one centred)', (tester) async {
      for (final lang in ['uz', 'en']) {
        await _pumpSheet(tester, width: 320, scale: 1.3, lang: lang);
        expectGrid(tester, columns: 2, where: '320 $lang ×1.3');
      }
    });

    testWidgets('one column of rows at 320 pt with ×2 text', (tester) async {
      await _pumpSheet(tester, width: 320, scale: 2, lang: 'en');
      expectGrid(tester, columns: 1, where: '320 en ×2');
    });

    testWidgets('every phone width × script × text size: one font, equal cards, nothing cut', (tester) async {
      final seen = <int>{};
      for (final width in [320.0, 360.0, 375.0, 393.0, 430.0]) {
        for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
          for (final scale in [1.0, 1.3, 2.0]) {
            await _pumpSheet(tester, width: width, scale: scale, lang: lang);
            seen.add(expectGrid(tester, where: '$width $lang ×$scale'));
          }
        }
      }
      // Odatda 3 ustun; tor/katta matnda 2; juda katta matnda — bitta ustun (yotiq qatorlar).
      expect(seen, {1, 2, 3});
    });
  });
}
