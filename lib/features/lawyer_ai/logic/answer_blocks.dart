/// TH AI javobining sodda markdown'i (web `CopilotAnswer.tsx` — `CopilotText`):
/// sarlavha (`# …`), belgili ro'yxat (`-`, `*`, `•`, `–`), raqamli ro'yxat
/// (`1.`, `1)`), oddiy xatboshi va **qalin** / __qalin__. Boshqa belgilar
/// (havola, jadval, kod) — oddiy matn.
sealed class AnswerBlock {
  const AnswerBlock();
}

/// Sarlavha.
final class AnswerHeading extends AnswerBlock {
  const AnswerHeading(this.text);

  final String text;
}

/// Xatboshi: qatorlar (har biri yangi qatordan).
final class AnswerParagraph extends AnswerBlock {
  const AnswerParagraph(this.lines);

  final List<String> lines;
}

/// Belgili ro'yxat.
final class AnswerBullets extends AnswerBlock {
  const AnswerBullets(this.items);

  final List<String> items;
}

/// Raqamli ro'yxat ([start] — birinchi raqam).
final class AnswerNumbers extends AnswerBlock {
  const AnswerNumbers(this.items, {this.start = 1});

  final List<String> items;
  final int start;
}

/// Matn bo'lagi: oddiy yoki qalin.
typedef AnswerSpan = ({String text, bool bold});

final _heading = RegExp(r'^#{1,6}\s+(.+)$');
final _bullet = RegExp(r'^[-*•–]\s+(.+)$');
final _number = RegExp(r'^(\d{1,3})[.)]\s+(.+)$');
final _indented = RegExp(r'^\s{2,}');
final _bold = RegExp(r'\*\*([^*]+?)\*\*|__([^_]+?)__');

/// Javob matnini bloklarga ajratadi (bo'sh qator — yangi blok).
List<AnswerBlock> parseAnswerBlocks(String text) {
  final out = <AnswerBlock>[];
  // Joriy blok: xatboshi qatorlari yoki ro'yxat bandlari (o'zgaruvchan).
  List<String>? lines;
  List<String>? items;
  var ordered = false;
  var start = 1;

  void flush() {
    if (lines != null) out.add(AnswerParagraph(List.unmodifiable(lines!)));
    if (items != null) {
      out.add(
        ordered ? AnswerNumbers(List.unmodifiable(items!), start: start) : AnswerBullets(List.unmodifiable(items!)),
      );
    }
    lines = null;
    items = null;
  }

  for (final raw in text.replaceAll(RegExp(r'\r\n?'), '\n').split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      flush();
      continue;
    }
    final h = _heading.firstMatch(line);
    final ul = _bullet.firstMatch(line);
    final ol = _number.firstMatch(line);
    if (h != null) {
      flush();
      out.add(AnswerHeading(h[1]!.trim()));
    } else if (ul != null) {
      if (items == null || ordered) {
        flush();
        items = [];
        ordered = false;
      }
      items!.add(ul[1]!.trim());
    } else if (ol != null) {
      if (items == null || !ordered) {
        flush();
        items = [];
        ordered = true;
        start = int.tryParse(ol[1]!) ?? 1;
      }
      items!.add(ol[2]!.trim());
    } else if (items != null && _indented.hasMatch(raw)) {
      // Bandning davomi (2+ bo'sh joy bilan surilgan qator).
      items![items!.length - 1] = '${items!.last} $line';
    } else if (lines != null) {
      lines!.add(line);
    } else {
      flush();
      lines = [line];
    }
  }
  flush();
  return out;
}

/// Qatordagi **qalin** / __qalin__ bo'laklar.
List<AnswerSpan> answerSpans(String s) {
  final out = <AnswerSpan>[];
  var last = 0;
  for (final m in _bold.allMatches(s)) {
    if (m.start > last) out.add((text: s.substring(last, m.start), bold: false));
    out.add((text: m[1] ?? m[2] ?? '', bold: true));
    last = m.end;
  }
  if (last < s.length) out.add((text: s.substring(last), bold: false));
  return out;
}

/// Nusxa olish uchun oddiy matn: sarlavha belgilari va qalin belgilarisiz,
/// ro'yxat bandlari "•" / "1." bilan.
String answerPlain(String text) {
  String flat(String s) => answerSpans(s).map((x) => x.text).join();
  final parts = <String>[];
  for (final b in parseAnswerBlocks(text)) {
    parts.add(switch (b) {
      AnswerHeading(:final text) => flat(text),
      AnswerParagraph(:final lines) => lines.map(flat).join('\n'),
      AnswerBullets(:final items) => items.map((i) => '• ${flat(i)}').join('\n'),
      AnswerNumbers(:final items, :final start) => [
        for (var i = 0; i < items.length; i++) '${start + i}. ${flat(items[i])}',
      ].join('\n'),
    });
  }
  return parts.join('\n\n');
}
