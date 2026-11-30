import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';

import '../../../test_preview/fakes/doc_viewer_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

// Hujjat dvigateli (matn → bloklar → A4 varaqlar), haqiqiy shriftlar bilan
// (PT Serif, Inter): tuzilish qoidalari, to'ldiriladigan joylar (qavssiz),
// Word'dagi bo'linish qoidalari, jadvallar, bo'shatish va tezlik.

Iterable<DocRun> _runsOf(List<DocBlock> blocks) sync* {
  for (final b in blocks) {
    switch (b) {
      case DocParagraph(:final runs):
        yield* runs;
      case DocTable(:final rows):
        for (final row in rows) {
          for (final cell in row) {
            for (final p in cell.paragraphs) {
              yield* p.runs;
            }
          }
        }
      case DocPageBreak():
        break;
    }
  }
}

DocParagraph _para(List<DocBlock> blocks, String start) =>
    blocks.whereType<DocParagraph>().firstWhere((p) => p.text.startsWith(start));

/// Bitta xatboshining hamma varaqlardagi oynalari (tartib bilan).
Map<TextPainter, List<DocPlacedText>> _windows(DocLayout layout) {
  final out = <TextPainter, List<DocPlacedText>>{};
  for (final page in layout.pages) {
    for (final t in page.texts) {
      out.putIfAbsent(t.painter, () => []).add(t);
    }
  }
  return out;
}

/// Oynadagi qatorlar soni.
int _linesIn(DocPlacedText t) => t.painter
    .computeLineMetrics()
    .where((m) => m.baseline + m.descent > t.from + 0.5 && m.baseline + m.descent <= t.to + 0.5)
    .length;

int _pageOf(DocLayout layout, String text) => layout.pages.indexWhere((p) => p.text.contains(text));

const _sentence =
    "Da'vogar va javobgar o'rtasida tuzilgan shartnomaga asosan majburiyatlar lozim darajada bajarilishi kerak edi.";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadPreviewFonts);

  group('parseDocText', () {
    test('court claim: right-hand addressee, centred title, justified paragraphs, appendix, signature row', () {
      final blocks = parseDocText(docViewerCyrlText);
      final court = _para(blocks, 'Суд номи');
      expect(court.leftIndentMm, closeTo(DocPageSpec.a4.contentWidthMm * 0.46, 0.01));
      expect(court.runs, [const DocRun.placeholder('Суд номи'), const DocRun('га')]);
      expect(_para(blocks, 'Даъво баҳоси').leftIndentMm, court.leftIndentMm);

      final title = _para(blocks, 'ДАЪВО АРИЗА');
      expect(title.align, DocAlign.center);
      expect(title.keepWithNext, isTrue);
      expect(title.runs.every((r) => r.bold), isTrue);
      expect(title.leftIndentMm, 0);
      final subtitle = _para(blocks, '(ижара');
      expect(subtitle.align, DocAlign.center);
      expect(subtitle.keepWithNext, isTrue);

      final body = _para(blocks, 'Даъвогар ва жавобгар');
      expect(body.align, DocAlign.justify);
      expect(body.firstLineIndentMm, docParagraphIndentMm);
      expect(body.leftIndentMm, 0);
      expect(body.spaceBeforePt, greaterThan(0));

      final ask = _para(blocks, 'СЎРАЙМАН:');
      expect(ask.align, DocAlign.center);
      expect(ask.runs.single.bold, isTrue);
      expect(_para(blocks, '1. Жавобгардан').align, DocAlign.justify);

      final appendix = _para(blocks, 'Илова:');
      expect(appendix.align, DocAlign.start);
      expect(appendix.firstLineIndentMm, 0);
      final item = _para(blocks, '4. Талабнома');
      expect(item.align, DocAlign.start);
      expect(item.firstLineIndentMm, 0);

      final row = blocks.last as DocTable;
      expect(row.borders, isFalse);
      expect(row.rows.single, hasLength(2));
      expect(row.rows.single.first.paragraphs.single.text, 'Раҳбар: _______________');
      expect(row.rows.single.first.paragraphs.single.align, DocAlign.start);
      expect(row.rows.single.last.paragraphs.single.text, 'Сана: «___» __________ 2026 й.');
      expect(row.rows.single.last.paragraphs.single.align, DocAlign.end);
    });

    test('placeholders never keep their braces', () {
      for (final text in [docViewerCyrlText, docViewerLatnText, docViewerFieldText]) {
        final runs = _runsOf(parseDocText(text, labels: docViewerFieldLabels)).toList();
        expect(runs.where((r) => r.placeholder), isNotEmpty);
        for (final r in runs) {
          expect(r.text.contains('{') || r.text.contains('}'), isFalse, reason: '"${r.text}" keeps a brace');
        }
      }
    });

    test('{{field}} shows the questionnaire label; an unknown key becomes readable', () {
      final fields = _runsOf(parseDocText(docViewerFieldText, labels: docViewerFieldLabels))
          .where((r) => r.placeholder)
          .map((r) => r.text)
          .toList();
      expect(fields, [
        'Sud nomi',
        "Da'vogar (tashkilot nomi)",
        'Javobgar (tashkilot yoki F.I.Sh.)',
        'Ijara shartnomasi sanasi',
        'Debt amount',
      ]);
    });

    test('placeholders: false keeps braces as text (platform documents)', () {
      final blocks = parseDocText(docViewerLegalText, placeholders: false);
      expect(_runsOf(blocks).where((r) => r.placeholder), isEmpty);
      expect(_para(blocks, '1.2. Platforma').text, contains('{beta}'));
      // Raqamli sarlavha — chapda, qalin; bandlar — oddiy xatboshi.
      final heading = _para(blocks, '1. Umumiy qoidalar');
      expect(heading.runs.single.bold, isTrue);
      expect(heading.keepWithNext, isTrue);
      expect(heading.align, DocAlign.start);
      expect(_para(blocks, '1.1. Ushbu').align, DocAlign.justify);
      expect(_para(blocks, 'FOYDALANISH SHARTLARI').align, DocAlign.center);
    });

    test('a capital court name followed by label lines is the addressee, not the title', () {
      final blocks = parseDocText(
        "TOSHKENT SHAHAR SUDIGA\n\nDa'vogar: Aliyev A.\nSTIR: 123456789\n\nDA'VO ARIZA\n\n$_sentence",
      );
      expect(_para(blocks, 'TOSHKENT').leftIndentMm, greaterThan(70));
      expect(_para(blocks, 'STIR').leftIndentMm, greaterThan(70));
      expect(_para(blocks, "DA'VO ARIZA").align, DocAlign.center);
    });

    test('a capital signature line is still a row; a capital heading with a tab is still a heading', () {
      final blocks = parseDocText(
        '$_sentence\n\nI.\tUMUMIY QOIDALAR\n\n$_sentence\n\nRAHBAR: __________     SANA: ______',
      );
      expect(_para(blocks, 'I.').align, DocAlign.center);
      expect(_para(blocks, 'I.').runs.single.bold, isTrue);
      final row = blocks.last as DocTable;
      expect(row.rows.single.map((c) => c.paragraphs.single.text), ['RAHBAR: __________', 'SANA: ______']);
    });

    test('form feed starts a new page; a wide gap without underscores is a row; a blank line stays flush', () {
      final blocks = parseDocText('$_sentence\n\fToshkent sh.            «12» noyabr 2026 y.\n_______________\n\f');
      expect(blocks[1], isA<DocPageBreak>());
      final row = blocks[2] as DocTable;
      expect(row.rows.single.map((c) => c.paragraphs.single.text), ['Toshkent sh.', '«12» noyabr 2026 y.']);
      final blank = blocks[3] as DocParagraph;
      expect(blank.firstLineIndentMm, 0);
      expect(blank.align, DocAlign.start);
      expect(blocks.last, isNot(isA<DocPageBreak>()));
    });
  });

  group('DocLayout', () {
    test('A4 page in points with the office margins', () {
      const a4 = DocPageSpec.a4;
      expect(a4.widthPt, closeTo(595.28, 0.01));
      expect(a4.heightPt, closeTo(841.89, 0.01));
      expect(a4.contentWidthMm, 165);
      expect(a4.marginLeftPt, closeTo(85.04, 0.01));
      expect(a4.linePt, closeTo(16.8, 0.001));
    });

    test('the cyrillic claim takes 2 pages; a split paragraph keeps ≥ 2 lines on each page, windows add up', () {
      final layout = DocLayout.of(parseDocText(docViewerCyrlText));
      addTearDown(layout.dispose);
      expect(layout.pageCount, 2);
      final split = _windows(layout).entries.where((e) => e.value.length > 1).toList();
      expect(split, isNotEmpty, reason: 'one paragraph should continue on page 2');
      for (final e in split) {
        final total = e.value.fold<double>(0, (a, t) => a + t.height);
        expect(total, closeTo(e.key.height, 0.5));
        for (final w in e.value) {
          expect(_linesIn(w), greaterThanOrEqualTo(2), reason: 'widow/orphan: "${w.text}"');
        }
      }
      // Hech narsa varaq pastidan chiqmaydi.
      for (final p in layout.pages) {
        for (final t in p.texts) {
          expect(t.offset.dy + t.height, lessThanOrEqualTo(DocPageSpec.a4.contentHeightPt + 0.5));
        }
      }
    });

    test('the line before a page break stays justified (full width)', () {
      final layout = DocLayout.of(parseDocText(docViewerLongText(30)));
      addTearDown(layout.dispose);
      final split = _windows(layout).entries.firstWhere((e) => e.value.length > 1);
      final painter = split.key;
      expect(painter.textAlign, TextAlign.justify);
      final cut = split.value.first.to;
      final line = painter.computeLineMetrics().firstWhere((m) => (m.baseline + m.descent - cut).abs() < 0.5);
      expect(line.lineNumber, lessThan(painter.computeLineMetrics().length - 1));
      // Qatorning oxirgi harfi (qator oxiridagi bo'shliqsiz) o'ng hoshiyaga yetadi.
      final text = painter.plainText;
      final start = painter.getPositionForOffset(Offset(1, line.baseline));
      var end = painter.getLineBoundary(start).end;
      while (end > 0 && text[end - 1].trim().isEmpty) {
        end--;
      }
      final box = painter.getBoxesForSelection(TextSelection(baseOffset: end - 1, extentOffset: end));
      expect(box.last.right, closeTo(painter.width, 1), reason: 'last line before the break reaches the right margin');
    });

    test('a heading never stays alone at the bottom of a page', () {
      for (var k = 28; k <= 52; k++) {
        final blocks = <DocBlock>[
          for (var i = 0; i < k; i++)
            const DocParagraph([DocRun(_sentence)], align: DocAlign.justify, firstLineIndentMm: 12.5),
          const DocParagraph([DocRun('II. YAKUNIY QOIDALAR', bold: true)], align: DocAlign.center, keepWithNext: true),
          DocParagraph([DocRun('$_sentence $_sentence $_sentence')], align: DocAlign.justify),
        ];
        final layout = DocLayout.of(blocks);
        final page = layout.pages[_pageOf(layout, 'II. YAKUNIY QOIDALAR')];
        final at = page.texts.indexWhere((t) => t.text.contains('II. YAKUNIY QOIDALAR'));
        expect(at, lessThan(page.texts.length - 1), reason: 'k=$k: the heading is the last line of its page');
        // Ostidagi xatboshidan kamida 2 qator shu varaqda.
        expect(_linesIn(page.texts[at + 1]), greaterThanOrEqualTo(2), reason: 'k=$k');
        layout.dispose();
      }
    });

    test('a title + subtitle chain moves to the next page together', () {
      for (var k = 30; k <= 50; k++) {
        final layout = DocLayout.of([
          for (var i = 0; i < k; i++) const DocParagraph([DocRun(_sentence)], align: DocAlign.justify),
          const DocParagraph([DocRun('BIRINCHI', bold: true)], align: DocAlign.center, keepWithNext: true),
          const DocParagraph([DocRun('(izoh)')], align: DocAlign.center, keepWithNext: true),
          const DocParagraph([DocRun('$_sentence $_sentence')], align: DocAlign.justify),
        ]);
        expect(_pageOf(layout, 'BIRINCHI'), _pageOf(layout, '(izoh)'), reason: 'k=$k');
        // Ostidagi xatboshining boshi ham shu varaqda.
        final body = layout.pages.indexWhere((p) => p.texts.any((t) => t.painter.plainText == '$_sentence $_sentence'));
        expect(body, _pageOf(layout, '(izoh)'), reason: 'k=$k');
        layout.dispose();
      }
    });

    test('pages are measured once in document points: no system text scaling, the same split every time', () {
      final a = DocLayout.of(parseDocText(docViewerCyrlText));
      final b = DocLayout.of(parseDocText(docViewerCyrlText));
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      expect([for (final p in a.pages) p.text], [for (final p in b.pages) p.text]);
      for (final p in a.pages) {
        for (final t in p.texts) {
          expect(t.painter.textScaler, TextScaler.noScaling);
          expect(t.painter.width, lessThanOrEqualTo(DocPageSpec.a4.contentWidthPt + 0.01));
        }
      }
    });

    test('placeholders are highlighted ranges that hold the label only', () {
      final layout = DocLayout.of(parseDocText(docViewerCyrlText));
      addTearDown(layout.dispose);
      final first = layout.pages.first.texts.first;
      expect(first.fields, hasLength(1));
      final r = first.fields.single;
      expect(first.painter.plainText.substring(r.start, r.end), 'Суд номи');
      // Kirill hujjat kirillligicha qoladi (interfeys tili lotin bo'lsa ham).
      expect(layout.text, contains('ДАЪВО АРИЗА'));
      expect(layout.text, contains('Суд номига'));
      expect(layout.text, isNot(contains('{')));
    });

    test('maxPages stops early and says so', () {
      final blocks = parseDocText(docViewerLongText(40));
      final full = DocLayout.of(blocks);
      final short = DocLayout.of(blocks, maxPages: 2);
      addTearDown(full.dispose);
      addTearDown(short.dispose);
      expect(full.complete, isTrue);
      expect(full.pageCount, greaterThan(3));
      expect(short.pageCount, 2);
      expect(short.complete, isFalse);
      final exact = DocLayout.of(blocks, maxPages: full.pageCount);
      addTearDown(exact.dispose);
      expect(exact.complete, isTrue);
      expect(exact.pageCount, full.pageCount);
    });

    test('dispose releases every measured text once', () {
      final layout = DocLayout.of([...parseDocText(docViewerCyrlText), ...docViewerTableBlocks()]);
      final painters = {
        for (final p in layout.pages)
          for (final t in p.texts) t.painter,
      };
      layout.dispose();
      layout.dispose(); // ikkinchi marta — xato yo'q
      expect(layout.disposed, isTrue);
      for (final p in painters) {
        expect(p.debugDisposed, isTrue);
      }
    });

    test('tables: column widths, merged cells, borders, rows never split', () {
      final layout = DocLayout.of(docViewerTableBlocks());
      addTearDown(layout.dispose);
      final page = layout.pages.single;
      expect(page.rules, isNotEmpty);
      final total = page.texts.firstWhere((t) => t.text == 'Jami qarz');
      final month = page.texts.firstWhere((t) => t.text == 'Sentyabr');
      // "Jami qarz" 2 ustunni egallaydi (0,4 + 0,3).
      expect(total.painter.width / month.painter.width, closeTo(0.7 / 0.4, 0.05));
      // Ro'yxat belgisi matndan chapda osilib turadi.
      final marker = page.texts.firstWhere((t) => t.text == '1.');
      final item = page.texts.firstWhere((t) => t.text.startsWith('Solishtirma'));
      expect(marker.offset.dx, lessThan(item.offset.dx));

      // Tik birlashgan katak: yuqori chizig'i yo'q.
      final merged = DocLayout.of(const [
        DocTable([
          [
            DocTableCell([
              DocParagraph([DocRun('A')]),
            ]),
            DocTableCell([
              DocParagraph([DocRun('B')]),
            ]),
          ],
          [
            DocTableCell([], mergedAbove: true),
            DocTableCell([
              DocParagraph([DocRun('C')]),
            ]),
          ],
        ]),
      ]);
      addTearDown(merged.dispose);
      final rules = merged.pages.single.rules;
      final rowTop = merged.pages.single.texts.firstWhere((t) => t.text == 'C').offset.dy - 2;
      final horizontalAtRowTop = rules.where((r) => r.from.dy == r.to.dy && (r.from.dy - rowTop).abs() < 0.5);
      // Ikkinchi qator boshida faqat o'ng katak ustidagi chiziq bor.
      expect(horizontalAtRowTop.where((r) => r.from.dx == 0), isEmpty);

      // Uzun jadval: qatorlar varaq pastidan chiqmaydi.
      final long = DocLayout.of([
        DocTable([
          for (var i = 0; i < 90; i++)
            [
              DocTableCell([
                DocParagraph([DocRun('Qator $i')]),
              ]),
              const DocTableCell([
                DocParagraph([DocRun('$_sentence $_sentence')]),
              ]),
            ],
        ]),
      ]);
      addTearDown(long.dispose);
      expect(long.pageCount, greaterThan(1));
      for (final p in long.pages) {
        for (final t in p.texts) {
          expect(t.offset.dy + t.height, lessThanOrEqualTo(DocPageSpec.a4.contentHeightPt + 0.5));
        }
      }
    });

    test('an empty paragraph is one blank line; an explicit break starts a new page', () {
      final layout = DocLayout.of(const [
        DocParagraph([DocRun('A')]),
        DocParagraph([]),
        DocParagraph([DocRun('B')]),
        DocPageBreak(),
        DocParagraph([DocRun('C')]),
      ]);
      addTearDown(layout.dispose);
      expect(layout.pageCount, 2);
      final texts = layout.pages.first.texts;
      expect(texts[1].height, closeTo(DocPageSpec.a4.linePt, 0.5));
      expect(texts[2].offset.dy - texts[0].offset.dy, closeTo(2 * DocPageSpec.a4.linePt, 0.5));
      expect(layout.pages.last.text, 'C');
    });

    group('step by step (DocLayout.build / DocLayoutJob)', () {
      /// Varaqlar "izi": har varaqdagi matn oynalari va chiziqlar joyi.
      List<String> trace(DocLayout layout) => [
        for (final p in layout.pages)
          [
            for (final t in p.texts)
              '${t.painter.plainText.hashCode}:${t.offset.dx.toStringAsFixed(2)},${t.offset.dy.toStringAsFixed(2)}'
                  ':${t.from.toStringAsFixed(2)}-${t.to.toStringAsFixed(2)}',
            for (final r in p.rules) '${r.from}${r.to}',
          ].join('|'),
      ];

      /// Ko'p qatorli katta jadval (bitta blok) — qatorlar bo'lib-bo'lib joylashadi.
      DocTable bigTable(int rows) => DocTable(
        [
          for (var r = 0; r < rows; r++)
            [
              DocTableCell([
                DocParagraph([DocRun('${r + 1}')]),
              ]),
              DocTableCell([
                DocParagraph([DocRun("Qator ${r + 1}: ijara va qarzdorlik muddati")]),
              ]),
            ],
        ],
        columnWidths: const [0.2, 0.8],
        borders: true,
      );

      test('the same pages as in one go, also with tiny slices (tables split between steps)', () {
        final blocks = <DocBlock>[
          ...parseDocText(docViewerLongText(30)),
          ...docViewerTableBlocks(),
          bigTable(120),
          ...parseDocText(docViewerCyrlText),
        ];
        final whole = DocLayout.of(blocks);
        addTearDown(whole.dispose);
        final job = DocLayoutJob(blocks);
        var steps = 0;
        while (!job.step(Duration.zero)) {
          steps++;
        }
        final parts = job.result;
        addTearDown(parts.dispose);
        // Har qadamda bitta blok yoki jadval qatori: qadamlar bloklardan ko'p (jadval qatorlari).
        expect(steps, greaterThan(blocks.length));
        expect(parts.pageCount, whole.pageCount);
        expect(parts.complete, isTrue);
        expect(trace(parts), trace(whole));
        expect(parts.text, whole.text);
      });

      test('maxPages: stops at the same place and says so', () {
        final blocks = parseDocText(docViewerLongText(60));
        final whole = DocLayout.of(blocks, maxPages: 3);
        addTearDown(whole.dispose);
        final job = DocLayoutJob(blocks, maxPages: 3);
        while (!job.step(Duration.zero)) {}
        addTearDown(job.result.dispose);
        expect(job.result.complete, isFalse);
        expect(trace(job.result), trace(whole));
      });

      test('build: yields between slices; cancelling frees what was measured and returns null', () async {
        final blocks = [...parseDocText(docViewerLongText(80)), bigTable(200)];
        final layout = await DocLayout.build(blocks, slice: const Duration(microseconds: 200));
        addTearDown(layout!.dispose);
        final whole = DocLayout.of(blocks);
        addTearDown(whole.dispose);
        expect(trace(layout), trace(whole));

        var polls = 0;
        final cancelled = await DocLayout.build(
          blocks,
          slice: const Duration(microseconds: 200),
          cancelled: () => ++polls > 3,
        );
        expect(cancelled, isNull);

        // Bekor qilingan ish o'lchagan matnlar bo'shatiladi.
        final job = DocLayoutJob(blocks);
        job.step(const Duration(milliseconds: 2));
        expect(job.done, isFalse);
        final measured = job.debugPainters.toList();
        expect(measured, isNotEmpty);
        job.cancel();
        for (final p in measured) {
          expect(p.debugDisposed, isTrue);
        }
        expect(() => job.step(Duration.zero), throwsStateError);
      });
    });

    test('46 pages are laid out quickly', () {
      final blocks = parseDocText(docViewerLongText(290));
      final watch = Stopwatch()..start();
      final layout = DocLayout.of(blocks);
      watch.stop();
      addTearDown(layout.dispose);
      // ignore: avoid_print
      print('DOC_LAYOUT ${layout.pageCount} pages: ${watch.elapsedMilliseconds} ms');
      expect(layout.pageCount, greaterThanOrEqualTo(44));
      // Mac'da (test muhiti) ~80 ms; issiq/sekin mashinada ham chegaradan ancha past.
      expect(watch.elapsedMilliseconds, lessThan(1500), reason: '${layout.pageCount} pages');
    });
  });
}
