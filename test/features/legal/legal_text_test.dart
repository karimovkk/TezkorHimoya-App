import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text_parser.dart' show docParagraphIndentMm;
import 'package:tezkor_himoya_app/features/legal/logic/legal_text.dart';

/// Matn bo'yicha xatboshi (birinchisi).
DocParagraph _para(List<DocBlock> blocks, String start) =>
    blocks.whereType<DocParagraph>().firstWhere((p) => p.text.startsWith(start));

bool _bold(DocParagraph p) => p.runs.every((r) => r.bold);

void main() {
  test('plain text splits on blank lines and keeps single line breaks', () {
    expect(LegalText.paragraphs('PRIVACY POLICY\nPersonal Data Processing Policy\n\n1. General\r\n\r\n  \n2. Data  '), [
      'PRIVACY POLICY\nPersonal Data Processing Policy',
      '1. General',
      '2. Data',
    ]);
    // HTML bo'lmagan "<" belgisi tegilmaydi.
    expect(LegalText.paragraphs('Ishlar soni < 100 000 ta'), ['Ishlar soni < 100 000 ta']);
  });

  test('HTML tags are stripped when present', () {
    expect(
      LegalText.paragraphs('<h1>Oferta</h1><p>Birinchi&nbsp;band<br>davomi</p><ul><li>A &amp; B</li><li>C</li></ul>'),
      ['Oferta', 'Birinchi band\ndavomi', '• A & B', '• C'],
    );
  });

  test('markdown headings and bold markers are removed', () {
    expect(LegalText.paragraphs('## 1. Umumiy\n\n**Muhim:** matn'), ['1. Umumiy', 'Muhim: matn']);
  });

  group('viewer blocks (2026-11-20)', () {
    const offer =
        'FOYDALANUVCHI OFERTASI\n'
        'Tezkor Himoya platformasi • Tahrir 1.0 • 14.09.2026\n'
        '1. Umumiy qoidalar\n'
        '1.1. Ushbu oferta Tezkor Himoya platformasidan foydalanish shartlarini belgilaydi.\n'
        '1.2. Platforma {beta} rejimidagi xizmatlar uchun alohida shartlar qo\'llanishi mumkin.\n'
        '2. TOMONLARNING HUQUQ VA MAJBURIYATLARI\n'
        '2.1. Foydalanuvchi o\'zi haqida to\'g\'ri ma\'lumot beradi.';

    test('title and edition line in the middle; caps and numbered headings; clauses justified with an indent', () {
      final blocks = LegalText.docBlocks(offer);
      expect(blocks, hasLength(7));
      final title = _para(blocks, 'FOYDALANUVCHI OFERTASI');
      expect((title.align, _bold(title), title.keepWithNext), (DocAlign.center, true, true));
      expect(title.runs.single.sizeFactor, greaterThan(1));
      final edition = _para(blocks, 'Tezkor Himoya platformasi');
      expect((edition.align, _bold(edition)), (DocAlign.center, false));
      // "1. Umumiy qoidalar" — raqamli sarlavha: chapda, qalin, keyingi band bilan bir varaqda.
      final numbered = _para(blocks, '1. Umumiy qoidalar');
      expect((numbered.align, _bold(numbered), numbered.keepWithNext), (DocAlign.start, true, true));
      // Bosh harfli sarlavha — o'rtada, qalin.
      final caps = _para(blocks, '2. TOMONLARNING');
      expect((caps.align, _bold(caps), caps.keepWithNext), (DocAlign.center, true, true));
      expect(caps.spaceBeforePt, greaterThan(0));
      for (final start in ['1.1. Ushbu', '1.2. Platforma', '2.1. Foydalanuvchi']) {
        final clause = _para(blocks, start);
        expect(clause.align, DocAlign.justify, reason: start);
        expect(clause.firstLineIndentMm, docParagraphIndentMm, reason: start);
        expect(_bold(clause), isFalse, reason: start);
      }
      // Qavslar — matnning o'zi (to'ldiriladigan joy emas).
      expect(blocks.whereType<DocParagraph>().expand((p) => p.runs).where((r) => r.placeholder), isEmpty);
      expect(_para(blocks, '1.2.').text, contains('{beta}'));
    });

    test('"1.1." heads a section only when "1.1.1." follows; same-level short lines are a list, not headings', () {
      final blocks = LegalText.docBlocks(
        'Kirish qismi: ushbu hujjat platforma qoidalarini batafsil bayon qiladi va hamma uchun majburiy.\n'
        '1.1. Asosiy tushunchalar\n'
        '1.1.1. Platforma — Tezkor Himoya sayti va mobil ilovasi.\n'
        '2.1. Platforma — sayt va ilova\n'
        '2.2. Foydalanuvchi — ro\'yxatdan o\'tgan shaxs\n'
        'Talab qilinadigan hujjatlar ro\'yxati quyidagicha bo\'lib, ular asl nusxada taqdim etiladi:\n'
        '1. Pasport\n'
        '2. Diplom\n'
        '3. Guvohnoma\n'
        'Hujjatlar ko\'rib chiqilgach, natija haqida xabar beriladi va ariza ko\'rib chiqiladi.',
      );
      expect(_bold(_para(blocks, '1.1. Asosiy')), isTrue);
      expect(_para(blocks, '1.1. Asosiy').keepWithNext, isTrue);
      for (final start in [
        '1.1.1.',
        '2.1. Platforma',
        '2.2. Foydalanuvchi',
        '1. Pasport',
        '2. Diplom',
        '3. Guvohnoma',
      ]) {
        expect(_bold(_para(blocks, start)), isFalse, reason: start);
      }
    });

    test('bullets and letter items hang; labels and short lines start at the margin; "STIR: …" is no heading', () {
      final blocks = LegalText.docBlocks(
        'Platforma quyidagi ma\'lumotlarni qayta ishlaydi va ularni qonunga muvofiq himoya qiladi:\n'
        '• ism va familiya;\n'
        '- telefon raqami;\n'
        'a) xizmat ko\'rsatish uchun;\n'
        'OPERATOR REKVIZITLARI\n'
        '"Tezkor Himoya" MChJ\n'
        'STIR: 305 117 842\n'
        'Manzil: Toshkent sh., Yunusobod tumani',
      );
      final bullet = _para(blocks, 'ism va familiya');
      expect(bullet.listMarker, '•');
      expect(bullet.firstLineIndentMm, lessThan(0));
      expect(bullet.leftIndentMm, greaterThan(docParagraphIndentMm));
      expect(_para(blocks, 'telefon raqami').listMarker, '–');
      expect(_para(blocks, 'xizmat ko').listMarker, 'a)');
      final heading = _para(blocks, 'OPERATOR REKVIZITLARI');
      expect((heading.align, _bold(heading)), (DocAlign.center, true));
      for (final start in ['"Tezkor Himoya" MChJ', 'STIR: 305', 'Manzil:']) {
        final p = _para(blocks, start);
        expect((p.align, p.firstLineIndentMm, _bold(p)), (DocAlign.start, 0.0, false), reason: start);
      }
    });

    test('HTML is stripped and every line is converted to the app script on its own', () {
      final seen = <String>[];
      final blocks = LegalText.docBlocks(
        '<h1>OFERTA</h1><p>1.1. Birinchi <b>band</b>.</p><p>1.2. Ikkinchi band.</p>',
        script: (line) {
          seen.add(line);
          return line.toUpperCase();
        },
      );
      expect(seen, ['OFERTA', '1.1. Birinchi band.', '1.2. Ikkinchi band.']);
      expect(blocks.whereType<DocParagraph>().map((p) => p.text), [
        'OFERTA',
        '1.1. BIRINCHI BAND.',
        '1.2. IKKINCHI BAND.',
      ]);
      expect(blocks.whereType<DocParagraph>().map((p) => p.text).join(), isNot(contains('<')));
    });

    test('Cyrillic interface: every clause in Cyrillic, links and the brand untouched (as before)', () {
      const cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
      final blocks = LegalText.docBlocks(
        "1. UMUMIY QOIDALAR\n<p>Ushbu oferta <b>Tezkor Himoya</b> xizmatlaridan foydalanish shartlarini belgilaydi.</p>\n"
        "Savollar bo'yicha: https://tezkorhimoya.uz/help yoki support@tezkorhimoya.uz",
        script: (line) => serverTextFor(cyrl, line),
      );
      expect(blocks.whereType<DocParagraph>().map((p) => p.text), [
        '1. УМУМИЙ ҚОИДАЛАР',
        'Ушбу оферта Tezkor Himoya хизматларидан фойдаланиш шартларини белгилайди.',
        'Саволлар бўйича: https://tezkorhimoya.uz/help ёки support@tezkorhimoya.uz',
      ]);
    });

    test('an empty body has no blocks', () {
      expect(LegalText.docBlocks(''), isEmpty);
      expect(LegalText.docBlocks('  \n\n <p> </p> '), isEmpty);
    });
  });
}
