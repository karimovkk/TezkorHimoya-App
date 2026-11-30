import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text_parser.dart'
    show docKeepNumbers, docParagraphIndentMm;

/// Huquqiy hujjat matni: tozalash va hujjat ko'ruvchisi uchun bloklar.
///
/// Backend matnni oddiy matn (`\n` bilan) qaytaradi va web uni HTML sifatida
/// ko'rsatmaydi. Ehtiyot uchun: agar matnda HTML teglari yoki markdown
/// sarlavha/qalin belgilari kelsa, ular olib tashlanadi. Matnning so'zlari
/// o'zgartirilmaydi va tarjima qilinmaydi (faqat yozuvi — [docBlocks] dagi
/// `script`).
abstract final class LegalText {
  static final _tag = RegExp(
    r'</?(p|br|div|span|b|i|u|strong|em|ul|ol|li|h[1-6]|a|table|thead|tbody|tr|td|th|blockquote|section|article|small|sup|sub)\b[^>]*>',
    caseSensitive: false,
  );
  static final _blockEnd = RegExp(
    r'</(p|div|h[1-6]|li|tr|table|ul|ol|blockquote|section|article)\s*>',
    caseSensitive: false,
  );

  /// Raqamli qator: ko'p darajali ("1.1.", "2.3.1" — oxirgi nuqtasiz ham) yoki
  /// bir darajali — faqat nuqta yoki qavs bilan ("1.", "1)"; "14 sentabr" emas).
  static final _number = RegExp(r'^(\d{1,2}(?:\.\d{1,2})+)\.?\s+\S|^(\d{1,2})[.)]\s+\S');
  static final _bullet = RegExp(r'^([•·▪●○◦‣*\-–—])\s+(\S.*)$');
  static final _letterItem = RegExp(r'^(\p{L})\)\s+(\S.*)$', unicode: true);

  /// "STIR: 305 117 842", "Manzil: …" — rekvizit va ma'lumot qatorlari.
  static final _label = RegExp(r'^[^:\d]{2,40}:\s+\S');
  static final _trailingPunct = RegExp(r'[.;:,]$');

  /// Bo'sh qator bilan ajratilgan xatboshilar (bo'shlari tashlanadi); HTML
  /// teglari va markdown belgilari olib tashlangan.
  static List<String> paragraphs(String body) {
    var t = body.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (_tag.hasMatch(t)) t = _stripHtml(t);
    t = _stripMarkdown(t);
    return t.split(RegExp(r'\n\s*\n')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  /// Hujjat ko'ruvchisi uchun bloklar (2026-11-20, "Varaq + O'qish"): oddiy
  /// matnning tuzilishi huquqiy hujjat odatlari bo'yicha tiklanadi —
  /// - birinchi qator — hujjat nomi (o'rtada, qalin, biroz katta); ostidagi
  ///   qisqa qatorlar (nashr va sana: "Tahrir 1.0 • 14.09.2026") — o'rtada;
  /// - hamma harfi bosh harf bo'lgan qator ("1. UMUMIY QOIDALAR") — bo'lim
  ///   sarlavhasi: o'rtada, qalin, keyingi blok bilan bir varaqda;
  /// - raqamli qisqa sarlavha ("1. Umumiy qoidalar"; "1.1. Asosiy tushunchalar"
  ///   — ostida "1.1.1." bandlari bo'lsa) — chapda, qalin; bir xil darajadagi
  ///   qisqa qatorlar ("2.1. Platforma — sayt", "2.2. …") — sarlavha emas;
  /// - "•", "–", "a)" bilan boshlangan qator — ro'yxat bandi (belgi osilib turadi);
  /// - "STIR: …", "Manzil: …" va boshqa qisqa qatorlar — chap chetdan;
  /// - qolganlari (bandlar, "1.1. …") — xatboshi: 1,25 sm chekinish, ikki
  ///   chetga tekislangan; bo'sh qator — bo'shliq.
  ///
  /// Qavslar (`{…}`) — matnning o'zi (to'ldiriladigan joy emas). [script] —
  /// har qatorga (teglar olib tashlangach) qo'llanadigan yozuv o'girgichi:
  /// kirill va yangi lotin interfeysda `serverText` (avvalgidek — har band alohida).
  static List<DocBlock> docBlocks(
    String body, {
    String Function(String line)? script,
    DocPageSpec spec = DocPageSpec.a4,
  }) {
    final lines = <({String text, bool gap})>[];
    final paras = paragraphs(body);
    for (var p = 0; p < paras.length; p++) {
      var first = true;
      for (final raw in paras[p].split('\n')) {
        final t = raw.trim();
        if (t.isEmpty) continue;
        lines.add((text: docKeepNumbers(script == null ? t : script(t)), gap: p > 0 && first));
        first = false;
      }
    }

    final line = spec.linePt;
    final out = <DocBlock>[];
    var head = 0; // nom ostidagi qisqa qatorlar soni (-1 — nom qismi tugadi)
    var titled = false;
    for (var i = 0; i < lines.length; i++) {
      final t = lines[i].text;
      final prev = i > 0 ? lines[i - 1].text : '';
      final next = i + 1 < lines.length ? lines[i + 1].text : '';
      if (i == 0 && _isTitle(t)) {
        out.add(
          DocParagraph(
            [DocRun(t, bold: true, sizeFactor: 1.1)],
            align: DocAlign.center,
            keepWithNext: true,
            spaceAfterPt: line * 0.3,
          ),
        );
        titled = true;
        continue;
      }
      if (titled && head >= 0 && head < 3 && _isSubtitle(t)) {
        head++;
        out.add(
          DocParagraph([DocRun(t, sizeFactor: 0.92)], align: DocAlign.center, keepWithNext: true, spaceAfterPt: 2),
        );
        continue;
      }
      // Nom qismidan keyingi birinchi blok — biroz pastroqdan.
      final afterHead = titled && head >= 0;
      head = -1;
      final before = (lines[i].gap ? line * 0.5 : 0.0) + (afterHead ? line * 0.6 : 0.0);

      if (_caps(t) && t.length <= 160) {
        out.add(
          DocParagraph(
            [DocRun(t, bold: true)],
            align: DocAlign.center,
            keepWithNext: true,
            spaceBeforePt: out.isEmpty ? 0 : math.max(before, line * 0.8),
            spaceAfterPt: line * 0.25,
          ),
        );
        continue;
      }
      if (_numberedHeading(t, prev, next)) {
        out.add(
          DocParagraph(
            [DocRun(t, bold: true)],
            keepWithNext: true,
            spaceBeforePt: out.isEmpty ? 0 : math.max(before, line * 0.6),
            spaceAfterPt: line * 0.2,
          ),
        );
        continue;
      }
      final bullet = _bullet.firstMatch(t);
      final letter = bullet == null ? _letterItem.firstMatch(t) : null;
      if (bullet != null || letter != null) {
        final marker = bullet == null ? '${letter!.group(1)})' : _markerOf(bullet.group(1)!);
        final hang = bullet == null ? 7.0 : 5.0;
        out.add(
          DocParagraph(
            [DocRun((bullet ?? letter)!.group(2)!)],
            align: DocAlign.justify,
            listMarker: marker,
            leftIndentMm: docParagraphIndentMm + hang,
            firstLineIndentMm: -hang,
            spaceBeforePt: before,
            spaceAfterPt: 2,
          ),
        );
        continue;
      }
      if (_numOf(t) == null &&
          ((t.length <= 120 && _label.hasMatch(t)) || (t.length <= 60 && !_trailingPunct.hasMatch(t)))) {
        out.add(DocParagraph([DocRun(t)], spaceBeforePt: before, spaceAfterPt: 2));
        continue;
      }
      out.add(
        DocParagraph(
          [DocRun(t)],
          align: DocAlign.justify,
          firstLineIndentMm: docParagraphIndentMm,
          spaceBeforePt: before,
          spaceAfterPt: 3,
        ),
      );
    }
    return out;
  }

  /// Raqam ("1", "1.1", "2.3.1") yoki null.
  static String? _numOf(String t) {
    final m = _number.firstMatch(t);
    return m == null ? null : (m.group(1) ?? m.group(2));
  }

  static int _letters(String s) {
    var n = 0;
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      if (ch.toUpperCase() != ch.toLowerCase()) n++;
    }
    return n;
  }

  /// Hamma harfi bosh harf (kamida 4 ta) va matn asosan harflardan iborat
  /// ("STIR: 305 117 842" — rekvizit, sarlavha emas).
  static bool _caps(String s) {
    var letters = 0;
    var digits = 0;
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      final up = ch.toUpperCase();
      if (up != ch.toLowerCase()) {
        if (ch != up) return false;
        letters++;
      } else if (r >= 0x30 && r <= 0x39) {
        digits++;
      }
    }
    return letters >= 4 && letters >= (letters + digits) * 0.6;
  }

  /// Hujjat nomi: raqamsiz, ro'yxat belgisisiz; bosh harfli yoki qisqa va
  /// oxirida tinish belgisisiz.
  static bool _isTitle(String t) {
    if (_numOf(t) != null || _bullet.hasMatch(t) || _label.hasMatch(t) || _letters(t) < 4) return false;
    if (_caps(t)) return t.length <= 160;
    return t.length <= 100 && !_trailingPunct.hasMatch(t);
  }

  /// Nom ostidagi qisqa qator (nashr, sana, "(ommaviy oferta)"); bosh harfli
  /// qator — bo'lim sarlavhasi (qavsdagisidan tashqari).
  static bool _isSubtitle(String t) =>
      t.length <= 120 &&
      _numOf(t) == null &&
      !_bullet.hasMatch(t) &&
      !_trailingPunct.hasMatch(t) &&
      (!_caps(t) || t.startsWith('('));

  /// Raqamli qisqa sarlavha: ostida o'zining bandlari ("1." → "1.1.") yoki
  /// birinchi darajada — oddiy matn. Bir xil darajadagi qisqa qatorlar
  /// ("1. Pasport", "2. Diplom", "3. Guvohnoma") — ro'yxat, oxirgisi ham.
  static bool _numberedHeading(String t, String prev, String next) {
    final n = _numOf(t);
    if (n == null || t.length > 90 || _trailingPunct.hasMatch(t) || _letters(t) < 3) return false;
    final m = _numOf(next);
    if (m != null && m.startsWith('$n.')) return true;
    if (n.contains('.')) return false;
    final p = _numOf(prev);
    if (p != null && !p.contains('.')) return false;
    return m == null || m.contains('.');
  }

  /// Ro'yxat belgisi: "*" → "•", "-" → "–", qolganlari o'zi.
  static String _markerOf(String c) => switch (c) {
    '*' => '•',
    '-' => '–',
    _ => c,
  };

  static String _stripHtml(String t) => t
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(_blockEnd, '\n\n')
      .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '• ')
      .replaceAll(_tag, '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  static String _stripMarkdown(String t) => t
      .replaceAll(RegExp(r'^[ \t]{0,3}#{1,6}[ \t]+', multiLine: true), '')
      .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1) ?? '');
}
