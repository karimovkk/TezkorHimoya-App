/// AI (huquqiy agent) javobini bloklarga ajratish.
///
/// Javob lex.uz moddalaridan tuzilgan Markdown: "**Qisqa javob:**" boshlanmasi,
/// raqamli qoidalar va ularning «iqtiboslari», qisman qamrov izohi,
/// "**Aniqroq javob uchun:**" qo'shimcha savollari va yakuniy manba satri.
/// Web manbasi: `law/lib/agentAnswer.ts` (`parseAgentMarkdown`, `mdPlain`) —
/// qatorma-qator ko'chirilgan.
library;

import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_block.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_item.dart';

final _listRe = RegExp(r'^(\s*)(\d+[.)]|[-*+•])\s+(.*)$');
final _quoteRe = RegExp(r'^\s*>\s?(.*)$');
final _headRe = RegExp(r'^#{1,6}\s+(.*)$');
final _digitRe = RegExp(r'\d');
final _leadRe = RegExp(r'^\*\*([^*]{1,40}?):?\*\*:?\s*([\s\S]+)$');
final _leadLabelRe = RegExp('qisqa javob|xulosa', caseSensitive: false);
final _wholeBoldRe = RegExp(r'^\*\*([^*][\s\S]*?)\*\*:?$');
final _wholeItalicRe = RegExp(r'^(?:_([^_][\s\S]*?)_|\*([^*][\s\S]*?)\*)$');
final _footerRe = RegExp('^manba', caseSensitive: false);
final _followupsRe = RegExp('aniqroq javob uchun', caseSensitive: false);
final _trailingColonRe = RegExp(r':\s*$');

int _indentOf(String s) => s.length - s.trimLeft().length;

bool _isBlank(String? s) => s == null || s.trim().isEmpty;

int _startOf(String marker) {
  final n = int.tryParse(RegExp(r'^\d+').firstMatch(marker)?.group(0) ?? '') ?? 0;
  return n == 0 ? 1 : n;
}

/// Markdown → bloklar.
List<MdBlock> parseAgentMarkdown(String src) {
  final lines = src.replaceAll(RegExp(r'\r\n?'), '\n').split('\n');
  final out = <MdBlock>[];
  var i = 0;

  while (i < lines.length) {
    final line = lines[i];
    if (_isBlank(line)) {
      i++;
      continue;
    }
    final trimmed = line.trim();

    final head = _headRe.firstMatch(trimmed);
    if (head != null) {
      out.add(MdBlock(type: MdBlockType.heading, text: head.group(1)!.replaceAll('**', '')));
      i++;
      continue;
    }

    if (_quoteRe.hasMatch(line) && _indentOf(line) < 2) {
      final q = <String>[];
      while (i < lines.length && _quoteRe.hasMatch(lines[i])) {
        q.add(_quoteRe.firstMatch(lines[i])!.group(1)!);
        i++;
      }
      out.add(MdBlock(type: MdBlockType.quote, text: q.join('\n').trim()));
      continue;
    }

    final li = _listRe.firstMatch(line);
    if (li != null && _indentOf(line) < 2) {
      final ordered = _digitRe.hasMatch(li.group(2)!);
      final start = ordered ? _startOf(li.group(2)!) : 1;
      final items = <MdItem>[];
      while (i < lines.length) {
        final cur = lines[i];
        if (_isBlank(cur)) {
          // Bo'sh qator ro'yxatni tugatadi, agar ro'yxat (yoki band) davom etmasa.
          var j = i + 1;
          while (j < lines.length && _isBlank(lines[j])) {
            j++;
          }
          final nx = j < lines.length ? lines[j] : null;
          final sameList = nx != null &&
              _indentOf(nx) < 2 &&
              _listRe.hasMatch(nx) &&
              _digitRe.hasMatch(_listRe.firstMatch(nx)!.group(2)!) == ordered;
          if (nx != null && (sameList || _indentOf(nx) >= 2)) {
            i = j;
            continue;
          }
          break;
        }
        final m = _listRe.firstMatch(cur);
        if (m != null && _indentOf(cur) < 2) {
          if (_digitRe.hasMatch(m.group(2)!) != ordered) break;
          items.add(MdItem([MdItemPart(m.group(3)!)], <String>[]));
          i++;
          continue;
        }
        if (_indentOf(cur) < 2 && items.isEmpty) break;
        if (_indentOf(cur) < 2 && (_headRe.hasMatch(cur.trim()) || _quoteRe.hasMatch(cur))) break;
        final item = items.last;
        final q = _quoteRe.firstMatch(cur);
        final sub = _listRe.firstMatch(cur);
        final last = item.parts.last;
        if (q != null) {
          if (last.quote && !_isBlank(lines[i - 1])) {
            item.parts[item.parts.length - 1] = MdItemPart('${last.text}\n${q.group(1)!}', quote: true);
          } else {
            item.parts.add(MdItemPart(q.group(1)!, quote: true));
          }
        } else if (sub != null && _indentOf(cur) >= 2) {
          item.sub.add(sub.group(3)!);
        } else if (_indentOf(cur) < 2 && _isBlank(lines[i - 1])) {
          break; // bo'sh qatordan keyingi chekinishsiz xatboshi bu bandga tegishli emas
        } else {
          item.parts[item.parts.length - 1] = MdItemPart('${last.text}\n${cur.trim()}', quote: last.quote);
        }
        i++;
      }
      out.add(MdBlock(type: MdBlockType.list, ordered: ordered, start: start, items: items));
      continue;
    }

    final para = <String>[];
    while (i < lines.length && !_isBlank(lines[i])) {
      final l = lines[i];
      if (para.isNotEmpty && (_listRe.hasMatch(l) || _quoteRe.hasMatch(l) || _headRe.hasMatch(l.trim()))) break;
      para.add(l.trim());
      i++;
    }
    out.add(_paragraph(para.join('\n')));
  }

  // "**Aniqroq javob uchun:**" + ro'yxat → bosiladigan qo'shimcha savollar.
  for (var k = 0; k < out.length - 1; k++) {
    final b = out[k];
    final n = out[k + 1];
    if (b.type == MdBlockType.heading && _followupsRe.hasMatch(b.text) && n.type == MdBlockType.list) {
      final items = n.items.map((it) => it.plain).where((s) => s.isNotEmpty).toList();
      out.replaceRange(k, k + 2, [
        MdBlock(type: MdBlockType.followups, text: b.text.replaceFirst(_trailingColonRe, ''), followups: items),
      ]);
    }
  }
  return out;
}

MdBlock _paragraph(String text) {
  final lead = _leadRe.firstMatch(text);
  if (lead != null && _leadLabelRe.hasMatch(lead.group(1)!)) {
    return MdBlock(
      type: MdBlockType.lead,
      label: lead.group(1)!.replaceFirst(RegExp(r':$'), ''),
      text: lead.group(2)!,
    );
  }
  final bold = _wholeBoldRe.firstMatch(text.trim());
  if (bold != null && bold.group(1)!.length <= 90) {
    return MdBlock(type: MdBlockType.heading, text: bold.group(1)!.replaceFirst(_trailingColonRe, ''));
  }
  final italic = _wholeItalicRe.firstMatch(text.trim());
  if (italic != null) {
    final body = (italic.group(1) ?? italic.group(2) ?? '').trim();
    return MdBlock(type: _footerRe.hasMatch(body) ? MdBlockType.footer : MdBlockType.note, text: body);
  }
  return MdBlock(type: MdBlockType.paragraph, text: text);
}

/// Markdown → bir qatorli oddiy matn (ro'yxatdagi qisqa ko'rinish va nusxa olish uchun).
String mdPlain(String src) => src
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m.group(1)!)
    .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
    .replaceAll(RegExp(r'^\s*(\d+[.)]|[-*+])\s+', multiLine: true), '')
    .replaceAll(RegExp(r'(\*\*|__|`)'), '')
    .replaceAllMapped(RegExp(r'(^|\W)[_*]([^_*]+)[_*](?=\W|$)'), (m) => '${m.group(1)}${m.group(2)}')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
