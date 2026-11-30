import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Rasmdan o'qilgan matn — Word hujjati (DOCX, 2026-11-24, CamScanner'dagi
/// "To Word"): eng kichik to'g'ri paket — `[Content_Types].xml`, `_rels/.rels`,
/// `word/document.xml` (har satr — alohida xatboshi, sahifalar orasida varaq
/// uzilishi), `word/styles.xml` (Times New Roman 12 pt), `docProps`.
///
/// Sof Dart, tarmoqsiz: matn faqat shu telefonda paketlanadi va hech qayerga
/// yozilmaydi (chaqiruvchi baytlarni ulashadi yoki ko'ruvchida ochadi). XML'da
/// ruxsat etilmagan belgilar (boshqaruv belgilari) tashlanadi, `<`, `&` va
/// boshqalar qochiriladi — Word va ilovaning o'z o'quvchisi (`DocxReader`)
/// ochadi.
abstract final class DocxWriter {
  /// Word hujjatining MIME turi.
  static const mime = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

  static const _w = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
  static const _rel = 'http://schemas.openxmlformats.org/package/2006/relationships';
  static const _officeRel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

  /// [pages] — har sahifa matni (satrlar `\n` bilan). [title] — hujjat nomi
  /// (`docProps/core.xml`), [lang] — imlo tekshiruvi tili (`uz-UZ`, `ru-RU`,
  /// `en-US`), [created] — paketdagi sana (standart — hozir).
  static Uint8List build(List<String> pages, {String title = '', String lang = 'uz-UZ', DateTime? created}) {
    final when = (created ?? DateTime.now()).toUtc();
    final archive = Archive()
      ..add(ArchiveFile.string('[Content_Types].xml', _contentTypes))
      ..add(ArchiveFile.string('_rels/.rels', _rootRels))
      ..add(ArchiveFile.string('word/_rels/document.xml.rels', _documentRels))
      ..add(ArchiveFile.string('word/document.xml', documentXml(pages)))
      ..add(ArchiveFile.string('word/styles.xml', _styles(lang)))
      ..add(ArchiveFile.string('docProps/core.xml', _core(title, when)))
      ..add(ArchiveFile.string('docProps/app.xml', _app));
    return ZipEncoder().encodeBytes(archive, modified: when);
  }

  /// `word/document.xml`: satrlar — xatboshilar, bo'sh satr — bo'sh xatboshi,
  /// tab — `w:tab`; sahifalar orasida varaq uzilishi. Varaq — A4, hoshiyalar
  /// 3 / 1,5 / 2 / 2 sm (chap / o'ng / tepa / past — hujjat odati).
  static String documentXml(List<String> pages) {
    final b = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write('<w:document xmlns:w="$_w"><w:body>');
    var first = true;
    for (final page in pages) {
      if (!first) b.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
      first = false;
      final lines = clean(page).split('\n');
      for (final line in lines) {
        if (line.isEmpty) {
          b.write('<w:p/>');
          continue;
        }
        b.write('<w:p>');
        final parts = line.split('\t');
        for (var i = 0; i < parts.length; i++) {
          if (i > 0) b.write('<w:r><w:tab/></w:r>');
          if (parts[i].isEmpty) continue;
          b
            ..write('<w:r><w:t xml:space="preserve">')
            ..write(escape(parts[i]))
            ..write('</w:t></w:r>');
        }
        b.write('</w:p>');
      }
    }
    b.write(
      '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1134" w:right="850" w:bottom="1134" w:left="1701" w:header="708" w:footer="708" w:gutter="0"/>'
      '</w:sectPr></w:body></w:document>',
    );
    return b.toString();
  }

  /// Satr oxirlari `\n` ga keltiriladi, XML 1.0 da ruxsat etilmagan belgilar
  /// (boshqaruv belgilari, juft bo'lmagan surrogatlar) tashlanadi.
  static String clean(String s) {
    final text = s.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final out = StringBuffer();
    for (final r in text.runes) {
      final ok =
          r == 0x9 ||
          r == 0xA ||
          (r >= 0x20 && r <= 0xD7FF) ||
          (r >= 0xE000 && r <= 0xFFFD) ||
          (r >= 0x10000 && r <= 0x10FFFF);
      if (ok) out.writeCharCode(r);
    }
    return out.toString();
  }

  /// XML matni uchun qochirish.
  static String escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static const _contentTypes =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '<Override PartName="/word/styles.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
      '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
      '<Override PartName="/docProps/app.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
      '</Types>';

  static const _rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="$_rel">'
      '<Relationship Id="rId1" Type="$_officeRel/officeDocument" Target="word/document.xml"/>'
      '<Relationship Id="rId2" Type="$_rel/metadata/core-properties" Target="docProps/core.xml"/>'
      '<Relationship Id="rId3" Type="$_officeRel/extended-properties" Target="docProps/app.xml"/>'
      '</Relationships>';

  static const _documentRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="$_rel">'
      '<Relationship Id="rId1" Type="$_officeRel/styles" Target="styles.xml"/>'
      '</Relationships>';

  static const _app =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
      '<Application>Tezkor Himoya</Application></Properties>';

  static String _styles(String lang) {
    final l = escape(lang);
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:styles xmlns:w="$_w">'
        '<w:docDefaults><w:rPrDefault><w:rPr>'
        '<w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman" w:eastAsia="Times New Roman"/>'
        '<w:sz w:val="24"/><w:szCs w:val="24"/><w:lang w:val="$l"/>'
        '</w:rPr></w:rPrDefault>'
        '<w:pPrDefault><w:pPr><w:spacing w:after="0" w:line="276" w:lineRule="auto"/></w:pPr></w:pPrDefault>'
        '</w:docDefaults>'
        '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>'
        '</w:styles>';
  }

  static String _core(String title, DateTime utc) {
    String two(int v) => v.toString().padLeft(2, '0');
    final date =
        '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}T'
        '${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)}Z';
    final name = escape(clean(title).replaceAll('\n', ' ').trim());
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '${name.isEmpty ? '' : '<dc:title>$name</dc:title>'}'
        '<dc:creator>Tezkor Himoya</dc:creator>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">$date</dcterms:created>'
        '<dcterms:modified xsi:type="dcterms:W3CDTF">$date</dcterms:modified>'
        '</cp:coreProperties>';
  }
}
