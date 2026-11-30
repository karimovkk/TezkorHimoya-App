import 'dart:io' show ZLibCodec;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_body.dart';

import 'docx_fixture.dart';

// Word (DOCX) o'quvchisi: sintetik fayllar testning o'zida yasaladi (tarmoq yo'q).

List<DocBlock> _blocks(String body, {String? styles, String? numbering, String? settings, String prefix = 'w'}) =>
    DocxReader.read(buildDocx(body: body, styles: styles, numbering: numbering, settings: settings, prefix: prefix))
        .blocks;

DocParagraph _para(List<DocBlock> blocks, [int i = 0]) => blocks.whereType<DocParagraph>().elementAt(i);

TypeMatcher<DocFileException> _problem(DocFileProblem p) =>
    isA<DocFileException>().having((e) => e.problem, 'problem', p);

void main() {
  group('paragraphs', () {
    test('alignment and indents (twips → mm)', () {
      final b = _blocks(
        docxPara('markaz', pPr: '<w:jc w:val="center"/>') +
            docxPara('o\'ng', pPr: '<w:jc w:val="right"/>') +
            docxPara('ikki chet', pPr: '<w:jc w:val="both"/><w:ind w:left="1134" w:right="567" w:firstLine="709"/>') +
            docxPara('osilgan', pPr: '<w:jc w:val="left"/><w:ind w:left="720" w:hanging="360"/>') +
            docxPara('yangi atributlar', pPr: '<w:jc w:val="end"/><w:ind w:start="567" w:end="283"/>'),
      );
      expect(
        [for (final p in b.whereType<DocParagraph>()) p.align],
        [DocAlign.center, DocAlign.end, DocAlign.justify, DocAlign.start, DocAlign.end],
      );
      final both = _para(b, 2);
      expect(both.leftIndentMm, closeTo(20, 0.01));
      expect(both.rightIndentMm, closeTo(10, 0.01));
      expect(both.firstLineIndentMm, closeTo(12.5, 0.02));
      expect(_para(b, 3).firstLineIndentMm, closeTo(-6.35, 0.01), reason: 'hanging → negative');
      expect(_para(b, 4).leftIndentMm, closeTo(10, 0.01));
      expect(_para(b, 4).rightIndentMm, closeTo(4.99, 0.01));
    });

    test('spacing, keep with next, page break before', () {
      final b = _blocks(
        docxPara('a', pPr: '<w:spacing w:before="240" w:after="120"/><w:keepNext/><w:pageBreakBefore/>') +
            docxPara('b', pPr: '<w:keepNext w:val="0"/><w:spacing w:beforeAutospacing="1"/>'),
      );
      final a = _para(b);
      expect(a.spaceBeforePt, 12);
      expect(a.spaceAfterPt, 6);
      expect(a.keepWithNext, isTrue);
      expect(a.pageBreakBefore, isTrue);
      expect(_para(b, 1).keepWithNext, isFalse);
      expect(_para(b, 1).spaceBeforePt, 14, reason: 'auto spacing');
    });

    test('line spacing: auto multiple, exact, at least', () {
      final doc = DocxReader.read(
        buildDocx(
          styles: docxLegalStyles,
          body:
              docxPara('bir yarim', pPr: '<w:spacing w:line="360" w:lineRule="auto"/>') +
              docxPara('aniq', pPr: '<w:spacing w:line="280" w:lineRule="exact"/>') +
              docxPara('kamida', pPr: '<w:spacing w:line="200" w:lineRule="atLeast"/>') +
              docxPara('oddiy'),
        ),
      );
      final p = doc.blocks.whereType<DocParagraph>().toList();
      expect(doc.spec.lineHeight, closeTo(1.15, 0.001), reason: 'single spacing (docDefaults line 240)');
      expect(p[0].lineHeight, closeTo(1.725, 0.001));
      expect(p[1].lineHeight, closeTo(1.0, 0.001), reason: '14 pt line for 14 pt text');
      expect(p[2].lineHeight, isNull, reason: 'at least 10 pt < single → same as the page default');
      expect(p[3].lineHeight, isNull);
    });

    test('runs: bold, italic, underline, size, caps, toggles off', () {
      final b = _blocks(
        '<w:p>${docxRun('qalin', rPr: '<w:b/>')}${docxRun('kursiv', rPr: '<w:i/><w:u w:val="single"/>')}'
        '${docxRun('katta', rPr: '<w:sz w:val="42"/>')}${docxRun('harflar', rPr: '<w:caps/>')}'
        '${docxRun('oddiy', rPr: '<w:b w:val="0"/><w:u w:val="none"/><w:i w:val="false"/>')}</w:p>',
        styles: docxLegalStyles,
      );
      final runs = _para(b).runs;
      // "HARFLAR" va "oddiy" bir xil ko'rinishda — bitta bo'lak.
      expect(runs.map((r) => r.text), ['qalin', 'kursiv', 'katta', 'HARFLARoddiy']);
      expect(runs[0].bold, isTrue);
      expect(runs[1].italic, isTrue);
      expect(runs[1].underline, isTrue);
      expect(runs[2].sizeFactor, closeTo(1.5, 0.001), reason: '21 pt / 14 pt');
      expect(runs[3].bold || runs[3].italic || runs[3].underline, isFalse, reason: 'toggles switched off');
    });

    test('tabs, line breaks, symbols, non-breaking hyphen; adjacent equal runs merge', () {
      final b = _blocks(
        '<w:p>${docxRun('bir')}<w:r><w:br/><w:t>ikki</w:t><w:noBreakHyphen/><w:t>uch</w:t></w:r>'
        '<w:r><w:sym w:font="Symbol" w:char="F0B7"/></w:r></w:p>',
      );
      expect(_para(b).text, 'bir\nikki\u2011uch•');
      expect(_para(b).runs, hasLength(1), reason: 'same formatting → one run');
    });

    test('hidden, deleted and field-code text is skipped; inserted, hyperlink, sdt and field result kept', () {
      final b = _blocks(
        '<w:p>${docxRun('ko\'rinadi ')}${docxRun('yashirin', rPr: '<w:vanish/>')}'
        '<w:del w:id="1"><w:r><w:delText>o\'chirilgan</w:delText></w:r></w:del>'
        '<w:ins w:id="2">${docxRun('qo\'shilgan ')}</w:ins>'
        '<w:hyperlink r:id="rId9">${docxRun('havola ')}</w:hyperlink>'
        '<w:sdt><w:sdtPr/><w:sdtContent>${docxRun('maydon ')}</w:sdtContent></w:sdt>'
        '<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText> PAGE </w:instrText></w:r>'
        '<w:r><w:fldChar w:fldCharType="separate"/></w:r>${docxRun('7')}<w:r><w:fldChar w:fldCharType="end"/></w:r>'
        '<w:proofErr w:type="spellStart"/><w:bookmarkStart w:id="0" w:name="x"/>${docxRun(' oxiri')}</w:p>',
      );
      expect(_para(b).text, "ko'rinadi qo'shilgan havola maydon 7 oxiri");
    });

    test('text boxes follow their paragraph once (mc:Choice, not the fallback copy)', () {
      final box = '<w:txbxContent>${docxPara('quti matni')}</w:txbxContent>';
      final b = _blocks(
        '<w:p>${docxRun('asosiy')}<w:r><mc:AlternateContent>'
        '<mc:Choice Requires="wps"><w:drawing><wp:anchor><a:graphic><a:graphicData><wps:wsp><wps:txbx>$box'
        '</wps:txbx></wps:wsp></a:graphicData></a:graphic></wp:anchor></w:drawing></mc:Choice>'
        '<mc:Fallback><w:pict><v:shape><v:textbox>$box</v:textbox></v:shape></w:pict></mc:Fallback>'
        '</mc:AlternateContent></w:r></w:p>${docxPara('keyingi')}',
      );
      expect([for (final p in b.whereType<DocParagraph>()) p.text], ['asosiy', 'quti matni', 'keyingi']);
    });

    test('unknown wrappers keep their text; math text kept', () {
      final b = _blocks(
        '<w:customXml w:element="x"><w:p><w:smartTag w:element="y">${docxRun('ichida')}</w:smartTag></w:p></w:customXml>'
        '<w:p><m:oMath><m:r><m:t>a+b</m:t></m:r></m:oMath></w:p>',
      );
      expect([for (final p in b.whereType<DocParagraph>()) p.text], ['ichida', 'a+b']);
    });

    test('contextual spacing: no space between paragraphs of the same style', () {
      final b = _blocks(
        docxPara('1', pPr: '<w:contextualSpacing/><w:spacing w:before="120" w:after="120"/>') +
            docxPara('2', pPr: '<w:contextualSpacing/><w:spacing w:before="120" w:after="120"/>'),
      );
      expect(_para(b).spaceAfterPt, 0);
      expect(_para(b, 1).spaceBeforePt, 0);
      expect(_para(b, 1).spaceAfterPt, 6);
    });

    test('empty paragraphs keep their size; trailing empty paragraphs are dropped', () {
      final b = _blocks(
        '${docxPara('matn')}<w:p><w:pPr><w:rPr><w:sz w:val="14"/></w:rPr></w:pPr></w:p>${docxPara('oxirgi')}<w:p/><w:p/>',
        styles: docxLegalStyles,
      );
      expect(b, hasLength(3));
      expect(_para(b, 1).runs.single.sizeFactor, closeTo(0.5, 0.001));
      expect(_para(b, 2).text, 'oxirgi');
    });

    test('a custom namespace prefix works the same', () {
      final b = _blocks(
        docxPara('prefiks', pPr: '<w:jc w:val="center"/>', rPr: '<w:b/>'),
        prefix: 'ns0',
      );
      expect(_para(b).text, 'prefiks');
      expect(_para(b).align, DocAlign.center);
      expect(_para(b).runs.single.bold, isTrue);
    });
  });

  group('styles', () {
    test('docDefaults, Normal and the basedOn chain (Heading 1 → custom)', () {
      final styles =
          '$docxLegalStyles'
          '<w:style w:type="paragraph" w:styleId="Bolim"><w:name w:val="Bo\'lim"/><w:basedOn w:val="Heading1"/>'
          '<w:rPr><w:i/></w:rPr></w:style>';
      final doc = DocxReader.read(
        buildDocx(
          styles: styles,
          body:
              '${docxPara('Oddiy')}${docxPara('Sarlavha', pPr: '<w:pStyle w:val="Heading1"/>')}'
              '${docxPara('Bo\'lim', pPr: '<w:pStyle w:val="Bolim"/>')}'
              '<w:p>${docxRun('kuchli', rPr: '<w:rStyle w:val="Strong"/>')}</w:p>',
        ),
      );
      expect(doc.spec.baseFontPt, 14);
      final p = doc.blocks.whereType<DocParagraph>().toList();
      expect(p[0].align, DocAlign.justify, reason: 'Normal');
      expect(p[1].align, DocAlign.center);
      expect(p[1].keepWithNext, isTrue);
      expect(p[1].spaceBeforePt, 12);
      expect(p[1].runs.single.bold, isTrue);
      expect(p[1].runs.single.sizeFactor, closeTo(16 / 14, 0.001));
      expect(p[2].align, DocAlign.center, reason: 'inherited from Heading1');
      expect(p[2].runs.single.bold && p[2].runs.single.italic, isTrue);
      expect(p[3].runs.single.bold, isTrue, reason: 'character style');
    });

    test('Title caps; heading styles missing from styles.xml get built-in look', () {
      final b = _blocks(
        docxPara('Shartnoma', pPr: '<w:pStyle w:val="Title"/>') +
            docxPara('Yo\'q uslub', pPr: '<w:pStyle w:val="Heading2"/>'),
        styles: docxLegalStyles,
      );
      expect(_para(b).text, 'SHARTNOMA');
      expect(_para(b).align, DocAlign.center);
      final h2 = _para(b, 1);
      expect(h2.runs.single.bold, isTrue);
      expect(h2.keepWithNext, isTrue);
      expect(h2.runs.single.sizeFactor, greaterThan(1));
      expect(h2.align, DocAlign.justify, reason: 'rest from Normal');
    });

    test('no styles.xml: Word defaults (10 pt, single spacing)', () {
      final doc = DocxReader.read(buildDocx(body: docxPara('a')));
      expect(doc.spec.baseFontPt, 10);
      expect(doc.spec.lineHeight, closeTo(1.15, 0.001));
    });

    test('no sizes in styles: the most common run size is the base', () {
      final doc = DocxReader.read(
        buildDocx(
          body:
              '${docxPara('Sarlavha', rPr: '<w:sz w:val="32"/>')}'
              '${docxPara('Uzun asosiy matn, eng ko\'p shu o\'lchamda yozilgan.', rPr: '<w:sz w:val="24"/>')}',
        ),
      );
      expect(doc.spec.baseFontPt, 12);
      expect(_para(doc.blocks, 1).runs.single.sizeFactor, 1);
      expect(_para(doc.blocks).runs.single.sizeFactor, closeTo(16 / 12, 0.001));
    });
  });

  group('numbering', () {
    test('decimal levels, restart override, bullets and russian letters', () {
      String item(String text, int num, [int lvl = 0]) =>
          docxPara(text, pPr: '<w:numPr><w:ilvl w:val="$lvl"/><w:numId w:val="$num"/></w:numPr>');
      final b = _blocks(
        item('bir', 1) +
            item('ikki', 1) +
            item('ikki-bir', 1, 1) +
            item('ikki-ikki', 1, 1) +
            item('uch', 1) +
            item('uch-bir', 1, 1) +
            item('qayta', 3) +
            item('belgi', 2) +
            item('harf', 4) +
            item('harf', 4),
        numbering: docxListNumbering,
      );
      expect(
        [for (final p in b.whereType<DocParagraph>()) p.listMarker],
        ['1.', '2.', '2.1.', '2.2.', '3.', '3.1.', '1.', '•', 'а)', 'б)'],
      );
      final first = _para(b);
      expect(first.leftIndentMm, closeTo(12.7, 0.01), reason: 'text at the left indent');
      expect(first.firstLineIndentMm, closeTo(-6.35, 0.01), reason: 'marker hangs');
    });

    test('numId 0 and unknown numbering are plain paragraphs', () {
      final b = _blocks(
        docxPara('yo\'q', pPr: '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="0"/></w:numPr>') +
            docxPara('noma\'lum', pPr: '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="77"/></w:numPr>'),
        numbering: docxListNumbering,
      );
      expect(b.whereType<DocParagraph>().every((p) => p.listMarker == null), isTrue);
    });
  });

  group('tables', () {
    test('grid widths, gridSpan, vMerge, borders from the table style', () {
      final b = _blocks(
        '<w:tbl><w:tblPr><w:tblStyle w:val="TableGrid"/><w:tblInd w:w="567" w:type="dxa"/></w:tblPr>'
        '<w:tblGrid><w:gridCol w:w="3000"/><w:gridCol w:w="1000"/><w:gridCol w:w="1000"/></w:tblGrid>'
        '<w:tr><w:tc><w:tcPr><w:vMerge w:val="restart"/></w:tcPr>${docxPara('A')}</w:tc>'
        '<w:tc><w:tcPr><w:gridSpan w:val="2"/></w:tcPr>${docxPara('B', pPr: '<w:jc w:val="center"/>')}</w:tc></w:tr>'
        '<w:tr><w:tc><w:tcPr><w:vMerge/></w:tcPr><w:p/></w:tc>'
        '<w:tc>${docxPara('C')}${docxPara('C2')}</w:tc><w:tc>${docxPara('D')}</w:tc></w:tr>'
        '</w:tbl>',
        styles: docxLegalStyles,
      );
      final t = b.single as DocTable;
      expect(t.borders, isTrue);
      expect(t.columnWidths, [0.6, 0.2, 0.2]);
      expect(t.leftIndentMm, closeTo(10, 0.01));
      expect(t.rows, hasLength(2));
      expect(t.rows[0][1].gridSpan, 2);
      expect(t.rows[0][1].paragraphs.single.align, DocAlign.center);
      expect(t.rows[1][0].mergedAbove, isTrue);
      expect(t.rows[0][0].mergedAbove, isFalse);
      expect(t.rows[1][1].paragraphs.map((p) => p.text), ['C', 'C2']);
    });

    test('borderless table and direct borders; nested tables flatten into the cell', () {
      final b = _blocks(
        '<w:tbl><w:tblPr><w:tblBorders><w:top w:val="nil"/><w:insideH w:val="none"/></w:tblBorders></w:tblPr>'
        '<w:tblGrid><w:gridCol w:w="100"/><w:gridCol w:w="100"/></w:tblGrid>'
        '<w:tr><w:tc>${docxPara('chap')}</w:tc><w:tc>${docxPara('o\'ng')}</w:tc></w:tr></w:tbl>'
        '<w:tbl><w:tblPr><w:tblBorders><w:top w:val="single"/></w:tblBorders></w:tblPr>'
        '<w:tr><w:tc><w:tbl><w:tr><w:tc>${docxPara('ichki 1')}</w:tc><w:tc>${docxPara('ichki 2')}</w:tc></w:tr></w:tbl>'
        '</w:tc></w:tr></w:tbl>',
      );
      final tables = b.whereType<DocTable>().toList();
      expect(tables[0].borders, isFalse);
      expect(tables[1].borders, isTrue);
      expect(tables[1].rows.single.single.paragraphs.map((p) => p.text), ['ichki 1', 'ichki 2']);
    });
  });

  group('breaks and sections', () {
    test('page break inside a paragraph splits it; section break adds one', () {
      final b = _blocks(
        '<w:p><w:pPr><w:ind w:firstLine="709"/></w:pPr>${docxRun('oldin')}<w:r><w:br w:type="page"/></w:r>'
        '${docxRun('keyin')}</w:p>'
        '<w:p><w:pPr><w:sectPr><w:pgSz w:w="11906" w:h="16838"/></w:sectPr></w:pPr>${docxRun('bo\'lim')}</w:p>'
        '<w:p><w:pPr><w:sectPr><w:type w:val="continuous"/></w:sectPr></w:pPr>${docxRun('uzluksiz')}</w:p>'
        '${docxPara('oxiri')}',
      );
      expect(b.map((x) => x is DocPageBreak ? '|' : (x as DocParagraph).text), [
        'oldin',
        '|',
        'keyin',
        'bo\'lim',
        '|',
        'uzluksiz',
        'oxiri',
      ]);
      expect((b[2] as DocParagraph).firstLineIndentMm, 0, reason: 'continuation is not a first line');
    });

    test('page size and margins from the first section (twips → mm), landscape, gutter', () {
      final doc = DocxReader.read(
        buildDocx(
          body: docxPara('a'),
          section:
              '<w:sectPr><w:pgSz w:w="16838" w:h="11906" w:orient="landscape"/>'
              '<w:pgMar w:top="567" w:right="1134" w:bottom="-850" w:left="1418" w:gutter="283"/></w:sectPr>',
        ),
      );
      final s = doc.spec;
      expect(s.widthMm, closeTo(297, 0.01));
      expect(s.heightMm, closeTo(210, 0.01));
      expect(s.marginTopMm, closeTo(10, 0.01));
      expect(s.marginRightMm, closeTo(20, 0.01));
      expect(s.marginBottomMm, closeTo(15, 0.01), reason: 'negative top/bottom margins are distances');
      expect(s.marginLeftMm, closeTo(30, 0.02), reason: 'left + gutter');
    });

    test('A4 section and missing section', () {
      final a4 = DocxReader.read(buildDocx(body: docxPara('a'))).spec;
      expect(a4.widthMm, closeTo(210, 0.01));
      expect(a4.heightMm, closeTo(297, 0.01));
      expect(a4.marginLeftMm, closeTo(30, 0.01));
      expect(a4.marginRightMm, closeTo(15, 0.01));
      final none = DocxReader.read(buildDocx(body: docxPara('a'), section: '')).spec;
      expect(none.widthMm, 210);
      expect(none.marginLeftMm, 30);
    });
  });

  group('tab-aligned lines', () {
    test('place and date with a right tab stop → borderless table, date right-aligned', () {
      final b = _blocks(
        '<w:p><w:pPr><w:tabs><w:tab w:val="right" w:pos="9355"/></w:tabs><w:spacing w:before="240"/></w:pPr>'
        '${docxRun('Toshkent sh.')}<w:r><w:tab/></w:r>${docxRun('20.11.2026')}</w:p>',
        styles: docxLegalStyles,
      );
      final t = b.single as DocTable;
      expect(t.borders, isFalse);
      expect(t.spaceBeforePt, 12);
      final cells = t.rows.single.where((c) => c.paragraphs.isNotEmpty).toList();
      expect(cells.map((c) => c.paragraphs.single.text), ['Toshkent sh.', '20.11.2026']);
      expect(cells.last.paragraphs.single.align, DocAlign.end);
      expect(t.columnWidths.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-9));
    });

    test('left tab stops become columns at their positions; default stops when none', () {
      final b = _blocks(
        '<w:p><w:pPr><w:tabs><w:tab w:val="left" w:pos="4536"/></w:tabs></w:pPr>'
        '${docxRun('Ijaraga beruvchi:')}<w:r><w:tab/></w:r>${docxRun('Ijarachi:')}</w:p>'
        '<w:p>${docxRun('F.I.Sh.')}<w:r><w:tab/><w:tab/><w:tab/><w:tab/><w:tab/><w:tab/></w:r>${docxRun('imzo')}</w:p>',
        settings: '<w:defaultTabStop w:val="708"/>',
      );
      final first = b[0] as DocTable;
      expect(first.rows.single.first.paragraphs.single.text, 'Ijaraga beruvchi:');
      // 4536 twip (80 mm) ustun matnining 165 mm ichida.
      expect(first.columnWidths.first, closeTo(4536 / (165 * 1440 / 25.4), 0.01));
      final second = b[1] as DocTable;
      expect(second.rows.single.last.paragraphs.single.text, 'imzo');
      expect(second.rows.single.last.paragraphs.single.align, DocAlign.start);
    });

    test('leading tabs indent the first line; a tab with an underscore leader draws the line', () {
      final b = _blocks(
        '<w:p><w:r><w:tab/><w:tab/></w:r>${docxRun('Direktorga')}</w:p>'
        '<w:p><w:pPr><w:tabs><w:tab w:val="right" w:leader="underscore" w:pos="9355"/></w:tabs></w:pPr>'
        '${docxRun('Ism:')}<w:r><w:tab/></w:r></w:p>',
        settings: '<w:defaultTabStop w:val="708"/>',
      );
      final p = b[0] as DocParagraph;
      expect(p.firstLineIndentMm, closeTo(2 * 708 * 25.4 / 1440, 0.01));
      expect(p.text, 'Direktorga');
      final line = b[1] as DocTable;
      final text = line.rows.single.first.paragraphs.single.text;
      expect(text, startsWith('Ism:'));
      expect(text.replaceAll('Ism:', ''), matches(RegExp(r'^_{20,}$')));
    });

    test('dot leader before a right-aligned page number (table of contents)', () {
      final b = _blocks(
        '<w:p><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="9355"/></w:tabs></w:pPr>'
        '${docxRun('1. Umumiy qoidalar')}<w:r><w:tab/></w:r>${docxRun('3')}</w:p>',
        styles: docxLegalStyles,
      );
      final row = (b.single as DocTable).rows.single.where((c) => c.paragraphs.isNotEmpty).toList();
      expect(row.first.paragraphs.single.text, '1. Umumiy qoidalar');
      final page = row.last.paragraphs.single;
      expect(page.align, DocAlign.end);
      expect(page.text, matches(RegExp(r'^\.{20,}3$')));
    });

    test('manually typed list markers ("1." + tab + text) become hanging list items', () {
      final b = _blocks(
        '<w:p><w:pPr><w:ind w:left="720" w:first-line="-720"/></w:pPr>'
        '<w:r><w:tab/><w:t>1.</w:t><w:tab/><w:t>Birinchi band matni</w:t></w:r></w:p>'
        '<w:p><w:pPr><w:ind w:left="567" w:hanging="567"/></w:pPr>'
        '${docxRun('а)')}<w:r><w:tab/></w:r>${docxRun(' harfli band')}</w:p>'
        '<w:p>${docxRun('Ism familiya')}<w:r><w:tab/></w:r>${docxRun('imzo')}</w:p>',
        settings: '<w:defaultTabStop w:val="720"/>',
      );
      final one = b[0] as DocParagraph;
      expect(one.listMarker, '1.');
      expect(one.text, 'Birinchi band matni');
      expect(one.leftIndentMm, closeTo(25.4, 0.01), reason: 'text at the next default stop');
      expect(
        one.firstLineIndentMm,
        closeTo(-12.7, 0.01),
        reason: 'marker at the left indent (old "first-line" attribute)',
      );
      final letter = b[1] as DocParagraph;
      expect(letter.listMarker, 'а)');
      expect(letter.text, 'harfli band');
      expect(letter.leftIndentMm, closeTo(10, 0.01), reason: 'hanging indent stop');
      expect(b[2], isA<DocTable>(), reason: 'a long first part is not a marker');
    });

    test('tabs inside list items and table cells become spaces', () {
      final b = _blocks(
        '<w:tbl><w:tr><w:tc><w:p>${docxRun('a')}<w:r><w:tab/></w:r>${docxRun('b')}</w:p></w:tc></w:tr></w:tbl>',
      );
      final cell = (b.single as DocTable).rows.single.single.paragraphs.single;
      expect(cell.text, matches(RegExp(r'^a +b$')));
    });
  });

  group('unreadable files', () {
    test('random bytes and an empty zip are damaged', () {
      expect(
        () => DocxReader.read(Uint8List.fromList(List.generate(64, (i) => i))),
        throwsA(_problem(DocFileProblem.damaged)),
      );
      final empty = ZipEncoder().encodeBytes(Archive()..add(ArchiveFile.string('a.txt', 'x')));
      expect(() => DocxReader.read(empty), throwsA(_problem(DocFileProblem.damaged)));
    });

    test('legacy .doc and encrypted Word (OLE container)', () {
      final ole = Uint8List(2048)..setAll(0, const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
      expect(() => DocxReader.read(ole), throwsA(_problem(DocFileProblem.unsupported)));
      final name = [
        for (final c in 'EncryptionInfo'.codeUnits) ...[c, 0],
      ];
      final encrypted = Uint8List.fromList(ole)..setAll(1024, name);
      expect(() => DocxReader.read(encrypted), throwsA(_problem(DocFileProblem.encrypted)));
    });

    test('malformed XML is damaged; the error reads as an unsupported file (415)', () {
      final archive = Archive()..add(ArchiveFile.string('word/document.xml', '<w:document><w:body><w:p>'));
      expect(
        () => DocxReader.read(ZipEncoder().encodeBytes(archive)),
        throwsA(_problem(DocFileProblem.damaged).having((e) => e.status, 'status', 415)),
      );
    });

    test('works without relationship files (default part names)', () {
      final doc = DocxReader.read(buildDocx(body: docxPara('rels yo\'q'), styles: docxLegalStyles, rels: false));
      expect(_para(doc.blocks).text, "rels yo'q");
      expect(doc.spec.baseFontPt, 14);
    });
  });

  group('hostile files (2026-11-20 review)', () {
    // Bitta yozuvli ZIP: `word/document.xml` (deflate); [zip64Lie] — markaziy
    // katalogda hajm 0xFFFFFFFF va zip64 qo'shimchasida −1 (kutubxona bunda
    // chegarasiz ochardi).
    Uint8List zipWith(List<int> data, {required bool zip64Lie}) {
      void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
      void u32(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
      final name = 'word/document.xml'.codeUnits;
      final comp = ZLibCodec(raw: true, level: 9).encode(data);
      final crc = getCrc32(data);
      final b = BytesBuilder();
      u32(b, 0x04034b50);
      for (final v in [45, 0, 8, 0, 0]) {
        u16(b, v);
      }
      u32(b, crc);
      u32(b, comp.length);
      u32(b, zip64Lie ? 0xFFFFFFFF : data.length);
      u16(b, name.length);
      u16(b, 0);
      b
        ..add(name)
        ..add(comp);
      final cdStart = b.length;
      final extra = BytesBuilder();
      if (zip64Lie) {
        u16(extra, 0x0001);
        u16(extra, 8);
        extra.add(List.filled(8, 0xFF));
      }
      final ex = extra.toBytes();
      u32(b, 0x02014b50);
      for (final v in [45, 45, 0, 8, 0, 0]) {
        u16(b, v);
      }
      u32(b, crc);
      u32(b, comp.length);
      u32(b, zip64Lie ? 0xFFFFFFFF : data.length);
      for (final v in [name.length, ex.length, 0, 0, 0]) {
        u16(b, v);
      }
      u32(b, 0);
      u32(b, 0);
      b
        ..add(name)
        ..add(ex);
      final cdSize = b.length - cdStart;
      u32(b, 0x06054b50);
      for (final v in [0, 0, 1, 1]) {
        u16(b, v);
      }
      u32(b, cdSize);
      u32(b, cdStart);
      u16(b, 0);
      return b.toBytes();
    }

    test('a zip bomb with a "−1" (zip64) size is refused before inflating', () {
      const head =
          '<?xml version="1.0" encoding="UTF-8"?><w:document '
          'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>'
          '<w:p><w:r><w:t>x</w:t></w:r></w:p></w:body></w:document>';
      // 20 MB bo'shliq (> 8 MB chegara) — siqilgani bir necha KB.
      final payload = Uint8List(20 * 1024 * 1024)..fillRange(0, 20 * 1024 * 1024, 0x20);
      payload.setRange(0, head.length, head.codeUnits);
      final watch = Stopwatch()..start();
      expect(() => DocxReader.read(zipWith(payload, zip64Lie: true)), throwsA(_problem(DocFileProblem.tooLarge)));
      expect(() => DocxReader.read(zipWith(payload, zip64Lie: false)), throwsA(_problem(DocFileProblem.tooLarge)));
      expect(watch.elapsedMilliseconds, lessThan(2000), reason: 'nothing is inflated');
      // Kichik, halol fayl — o'qiladi.
      expect(_para(DocxReader.read(zipWith(head.codeUnits, zip64Lie: false)).blocks).text, 'x');
    });

    test('huge spans and grid counts are clamped to Word\'s 63 columns', () {
      final doc = DocxReader.read(
        buildDocx(
          body:
              '<w:tbl><w:tr><w:trPr><w:gridBefore w:val="900000000"/><w:gridAfter w:val="-5"/></w:trPr>'
              '<w:tc><w:tcPr><w:gridSpan w:val="2000000000"/></w:tcPr><w:p><w:r><w:t>x</w:t></w:r></w:p></w:tc>'
              '</w:tr></w:tbl>',
        ),
      );
      final t = doc.blocks.whereType<DocTable>().single;
      expect(t.columnCount, lessThanOrEqualTo(DocTable.maxColumns));
      for (final c in t.rows.single) {
        expect(c.gridSpan, inInclusiveRange(1, DocTable.maxColumns));
      }
      // Jadval o'lchanadi va chiziladi (xotira to'lmaydi).
      final layout = DocLayout.of(doc.blocks, spec: doc.spec);
      expect(layout.pageCount, 1);
      layout.dispose();
    });

    test('a huge list start stays a short marker', () {
      const numbering =
          '<w:abstractNum w:abstractNumId="0"><w:lvl w:ilvl="0"><w:start w:val="2600000000"/>'
          '<w:numFmt w:val="lowerLetter"/><w:lvlText w:val="%1)"/></w:lvl></w:abstractNum>'
          '<w:num w:numId="1"><w:abstractNumId w:val="0"/>'
          '<w:lvlOverride w:ilvl="0"><w:startOverride w:val="999999999"/></w:lvlOverride></w:num>';
      final doc = DocxReader.read(
        buildDocx(
          body:
              '<w:p><w:pPr><w:numPr><w:ilvl w:val="0"/><w:numId w:val="1"/></w:numPr></w:pPr>${docxRun('band')}</w:p>',
          numbering: numbering,
        ),
      );
      final marker = doc.blocks.whereType<DocParagraph>().first.listMarker!;
      expect(marker.length, lessThan(12));
    });

    test('too many paragraphs — "too large" (the viewer offers Share)', () {
      final body = StringBuffer();
      for (var i = 0; i < DocxBody.maxParagraphs + 1; i++) {
        body.write('<w:p/>');
      }
      expect(() => DocxReader.read(buildDocx(body: body.toString())), throwsA(_problem(DocFileProblem.tooLarge)));
    });
  });

  test('reads in a background isolate', () async {
    final doc = await DocxReader.readInBackground(docxPreviewSample());
    expect(doc.blocks.whereType<DocTable>(), isNotEmpty);
    expect(doc.blocks.whereType<DocParagraph>().first.text, 'IJARA SHARTNOMASI');
    await expectLater(
      DocxReader.readInBackground(Uint8List.fromList([1, 2, 3])),
      throwsA(_problem(DocFileProblem.damaged)),
    );
  });
}
