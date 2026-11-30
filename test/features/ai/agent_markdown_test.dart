import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/agent_answer_kind.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/agent_markdown.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_block.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_inline.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/source_title.dart';

// `law/lib/agentAnswer.ts` ko'chirmasining tekshiruvi.
const _answer = "**Qisqa javob:** Ish beruvchi sizni ogohlantirmasdan bo'shata olmaydi.\n"
    '\n'
    '1. Mehnat kodeksining 161-moddasi:\n'
    '   > «Mehnat shartnomasi bekor qilinadi...»\n'
    '2. Ikkinchi qoida\n'
    '   - ichki band\n'
    '\n'
    '> Umumiy iqtibos\n'
    '\n'
    '**Aniqroq javob uchun:**\n'
    '- Shartnoma muddatli edimi?\n'
    '- Ogohlantirish yozma berilganmi?\n'
    '\n'
    '_Qisman qamrab olingan._\n'
    '\n'
    '_Manba: lex.uz_';

void main() {
  group('parseAgentMarkdown', () {
    test('lead, ordered list with quote and sub item, quote, follow-ups, note, footer', () {
      final blocks = parseAgentMarkdown(_answer);
      expect(blocks.map((b) => b.type), [
        MdBlockType.lead,
        MdBlockType.list,
        MdBlockType.quote,
        MdBlockType.followups,
        MdBlockType.note,
        MdBlockType.footer,
      ]);
      expect(blocks[0].label, 'Qisqa javob');
      expect(blocks[0].text, "Ish beruvchi sizni ogohlantirmasdan bo'shata olmaydi.");
      final list = blocks[1];
      expect(list.ordered, isTrue);
      expect(list.start, 1);
      expect(list.items, hasLength(2));
      expect(list.items[0].parts, hasLength(2));
      expect(list.items[0].parts[1].quote, isTrue);
      expect(list.items[0].parts[1].text, '«Mehnat shartnomasi bekor qilinadi...»');
      expect(list.items[1].sub, ['ichki band']);
      expect(blocks[2].text, 'Umumiy iqtibos');
      expect(blocks[3].text, 'Aniqroq javob uchun');
      expect(blocks[3].followups, ['Shartnoma muddatli edimi?', 'Ogohlantirish yozma berilganmi?']);
      expect(blocks[4].text, 'Qisman qamrab olingan.');
      expect(blocks[5].text, 'Manba: lex.uz');
    });

    test('headings: # and a whole bold line; ordered list keeps its start number', () {
      final blocks = parseAgentMarkdown('## **Sarlavha**\n\n**Asosiy qoidalar:**\n\n3. uchinchi\n4. to\'rtinchi');
      expect(blocks[0].type, MdBlockType.heading);
      expect(blocks[0].text, 'Sarlavha');
      expect(blocks[1].type, MdBlockType.heading);
      expect(blocks[1].text, 'Asosiy qoidalar');
      expect(blocks[2].start, 3);
    });

    test('plain paragraph keeps soft line breaks; CRLF is normalised', () {
      final blocks = parseAgentMarkdown('Birinchi qator\r\nikkinchi qator');
      expect(blocks.single.type, MdBlockType.paragraph);
      expect(blocks.single.text, 'Birinchi qator\nikkinchi qator');
    });

    test('a blank line between list items keeps one list', () {
      final blocks = parseAgentMarkdown('1. bir\n\n2. ikki');
      expect(blocks.single.items, hasLength(2));
    });
  });

  group('parseInline', () {
    test('link, bold, code, italics; snake_case is not italic', () {
      final parts = parseInline('**Qalin** va [modda](https://lex.uz/docs/1) `kod` *kursiv* snake_case_name _ham_');
      expect(parts.where((p) => p.type == MdInlineType.bold).single.plain, 'Qalin');
      final link = parts.where((p) => p.type == MdInlineType.link).single;
      expect(link.url, 'https://lex.uz/docs/1');
      expect(link.plain, 'modda');
      expect(parts.where((p) => p.type == MdInlineType.code).single.text, 'kod');
      expect(parts.where((p) => p.type == MdInlineType.italic).map((p) => p.plain), ['kursiv', 'ham']);
      expect(parts.map((p) => p.plain).join(), 'Qalin va modda kod kursiv snake_case_name ham');
    });

    test('unsafe link scheme stays plain text', () {
      final parts = parseInline('[bosing](javascript:alert)');
      expect(parts.any((p) => p.type == MdInlineType.link), isFalse);
      expect(parts.map((p) => p.plain).join(), 'bosing');
    });
  });

  group('classifyAgentAnswer', () {
    test('kinds are read from the text', () {
      expect(classifyAgentAnswer('Kechirasiz, lex.uz sayti hozir javob bermayapti.'), AgentAnswerKind.lexUnavailable);
      expect(classifyAgentAnswer('AI servis bilan aloqa vaqtida xatolik yuz berdi'), AgentAnswerKind.error);
      expect(classifyAgentAnswer('Aniq javob beradigan modda topilmadi.'), AgentAnswerKind.notFound);
      expect(classifyAgentAnswer("Buning uchun hujjat so'rovi kerak."), AgentAnswerKind.documentRequest);
      expect(classifyAgentAnswer(_answer), AgentAnswerKind.answer);
      expect(AgentAnswerKind.notFound.isNotice, isTrue);
      expect(AgentAnswerKind.documentRequest.isNotice, isFalse);
      expect(AgentAnswerKind.error.canRetry, isTrue);
    });
  });

  test('SourceTitle.parse and normSourceUrl', () {
    final t = SourceTitle.parse("Mehnat kodeksi, 161-modda. Ishdan bo'shatish");
    expect(t.doc, 'Mehnat kodeksi');
    expect(t.article, '161-modda');
    expect(t.heading, "Ishdan bo'shatish");
    final plain = SourceTitle.parse('Konstitutsiya');
    expect(plain.doc, 'Konstitutsiya');
    expect(plain.article, '');
    expect(normSourceUrl(' https://lex.uz/docs/1/ '), 'https://lex.uz/docs/1');
    expect(normSourceUrl('https://lex.uz/docs/1/#a'), 'https://lex.uz/docs/1#a');
  });

  test('mdPlain', () {
    expect(mdPlain('**Qisqa javob:** [modda](https://lex.uz) _bu_\n> iqtibos\n1. band'),
        'Qisqa javob: modda bu iqtibos band');
  });
}
