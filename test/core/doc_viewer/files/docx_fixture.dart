// Sintetik Word (DOCX) fayllari — testlar va ko'rinish uchun (tarmoq yo'q).
// Har fayl haqiqiy ZIP: `[Content_Types].xml`, `_rels/.rels`,
// `word/document.xml` va ixtiyoriy `styles.xml`, `numbering.xml`, `settings.xml`.
import 'dart:typed_data';

import 'package:archive/archive.dart';

const docxNamespaces =
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006" '
    'xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:wps="http://schemas.microsoft.com/office/word/2010/wordprocessingShape" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:v="urn:schemas-microsoft-com:vml"';

/// A4, ish yuritishdagi hoshiyalar: chap 30, o'ng 15, yuqori va past 20 mm.
const docxA4Section =
    '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
    '<w:pgMar w:top="1134" w:right="850" w:bottom="1134" w:left="1701" w:header="709" w:footer="709" w:gutter="0"/>'
    '</w:sectPr>';

/// Standartlar: Times New Roman 14 pt, "Normal" — ikki chetga tekislangan, 1,25 sm chekinish.
const docxLegalStyles =
    '<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman"/>'
    '<w:sz w:val="28"/></w:rPr></w:rPrDefault>'
    '<w:pPrDefault><w:pPr><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
    '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/>'
    '<w:pPr><w:jc w:val="both"/></w:pPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/>'
    '<w:next w:val="Normal"/><w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/><w:jc w:val="center"/></w:pPr>'
    '<w:rPr><w:b/><w:sz w:val="32"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/>'
    '<w:pPr><w:jc w:val="center"/></w:pPr><w:rPr><w:b/><w:caps/><w:sz w:val="32"/></w:rPr></w:style>'
    '<w:style w:type="character" w:styleId="Strong"><w:name w:val="Strong"/><w:rPr><w:b/></w:rPr></w:style>'
    '<w:style w:type="table" w:default="1" w:styleId="TableNormal"><w:name w:val="Normal Table"/></w:style>'
    '<w:style w:type="table" w:styleId="TableGrid"><w:name w:val="Table Grid"/><w:basedOn w:val="TableNormal"/>'
    '<w:tblPr><w:tblBorders><w:top w:val="single" w:sz="4"/><w:left w:val="single" w:sz="4"/>'
    '<w:bottom w:val="single" w:sz="4"/><w:right w:val="single" w:sz="4"/>'
    '<w:insideH w:val="single" w:sz="4"/><w:insideV w:val="single" w:sz="4"/></w:tblBorders></w:tblPr></w:style>';

/// Raqamli (1., 1.1.) va belgili ro'yxat.
const docxListNumbering =
    '<w:abstractNum w:abstractNumId="0">'
    '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/>'
    '<w:pPr><w:ind w:left="720" w:hanging="360"/></w:pPr></w:lvl>'
    '<w:lvl w:ilvl="1"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1.%2."/>'
    '<w:pPr><w:ind w:left="1080" w:hanging="540"/></w:pPr></w:lvl>'
    '</w:abstractNum>'
    '<w:abstractNum w:abstractNumId="1">'
    '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="\uF0B7"/>'
    '<w:pPr><w:ind w:left="720" w:hanging="360"/></w:pPr><w:rPr><w:rFonts w:ascii="Symbol"/></w:rPr></w:lvl>'
    '</w:abstractNum>'
    '<w:abstractNum w:abstractNumId="2">'
    '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="russianLower"/><w:lvlText w:val="%1)"/>'
    '<w:pPr><w:ind w:left="720" w:hanging="360"/></w:pPr></w:lvl>'
    '</w:abstractNum>'
    '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>'
    '<w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num>'
    '<w:num w:numId="3"><w:abstractNumId w:val="0"/><w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>'
    '<w:num w:numId="4"><w:abstractNumId w:val="2"/></w:num>';

/// `word/document.xml` tanasi bilan DOCX. [styles], [numbering], [settings] — ildiz ichi (`w:styles` …).
/// [prefix] — WordprocessingML prefiksi (standart `w`; boshqasi — hammasi almashtiriladi).
Uint8List buildDocx({
  required String body,
  String section = docxA4Section,
  String? styles,
  String? numbering,
  String? settings,
  String prefix = 'w',
  bool rels = true,
}) {
  String wrap(String root, String inner) =>
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<w:$root $docxNamespaces>$inner</w:$root>';
  String fix(String xml) => prefix == 'w'
      ? xml
      : xml
            .replaceAll('<w:', '<$prefix:')
            .replaceAll('</w:', '</$prefix:')
            .replaceAll(' w:', ' $prefix:')
            .replaceAll('xmlns:w=', 'xmlns:$prefix=');
  final archive = Archive();
  void add(String path, String text) => archive.add(ArchiveFile.string(path, text));
  add(
    '[Content_Types].xml',
    '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '</Types>',
  );
  if (rels) {
    add(
      '_rels/.rels',
      '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
          '</Relationships>',
    );
    add(
      'word/_rels/document.xml.rels',
      '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
          '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/>'
          '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/>'
          '<Relationship Id="rId9" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink" Target="https://example.uz" TargetMode="External"/>'
          '</Relationships>',
    );
  }
  add('word/document.xml', fix(wrap('document', '<w:body>$body$section</w:body>')));
  if (styles != null) add('word/styles.xml', fix(wrap('styles', styles)));
  if (numbering != null) add('word/numbering.xml', fix(wrap('numbering', numbering)));
  if (settings != null) add('word/settings.xml', fix(wrap('settings', settings)));
  return ZipEncoder().encodeBytes(archive);
}

/// Bitta matn bo'lagidan iborat xatboshi.
String docxPara(String text, {String pPr = '', String rPr = ''}) =>
    '<w:p>${pPr.isEmpty ? '' : '<w:pPr>$pPr</w:pPr>'}'
    '<w:r>${rPr.isEmpty ? '' : '<w:rPr>$rPr</w:rPr>'}<w:t xml:space="preserve">$text</w:t></w:r></w:p>';

/// Matn bo'lagi.
String docxRun(String text, {String rPr = ''}) =>
    '<w:r>${rPr.isEmpty ? '' : '<w:rPr>$rPr</w:rPr>'}<w:t xml:space="preserve">$text</w:t></w:r>';

/// Ko'rinish uchun: haqiqiy shartnomaga o'xshash hujjat — sarlavha, joy va
/// sana (tab bilan), ikki chetga tekislangan bandlar, ro'yxat, jadval va imzo.
Uint8List docxPreviewSample() => buildDocx(
  styles: docxLegalStyles,
  numbering: docxListNumbering,
  settings: '<w:defaultTabStop w:val="708"/>',
  body:
      '${docxPara('IJARA SHARTNOMASI', pPr: '<w:pStyle w:val="Title"/>')}'
      '${docxPara('(turar joyni ijaraga berish toʻgʻrisida)', pPr: '<w:jc w:val="center"/>', rPr: '<w:i/>')}'
      '<w:p><w:pPr><w:tabs><w:tab w:val="right" w:pos="9355"/></w:tabs><w:spacing w:before="240" w:after="240"/></w:pPr>'
      '${docxRun('Toshkent shahri')}<w:r><w:tab/></w:r>${docxRun('«20» noyabr 2026 yil')}</w:p>'
      '<w:p><w:pPr><w:ind w:firstLine="709"/></w:pPr>'
      '${docxRun('Bundan keyin «Ijaraga beruvchi» deb ataladigan ')}${docxRun('Karimov Anvar Baxtiyorovich', rPr: '<w:b/>')}'
      '${docxRun(' bir tomondan, va bundan keyin «Ijarachi» deb ataladigan ')}'
      '${docxRun('Rahimova Dilnoza Shavkatovna', rPr: '<w:b/>')}'
      '${docxRun(' ikkinchi tomondan, quyidagilar haqida ushbu shartnomani tuzdilar:')}</w:p>'
      '${docxPara('1. Shartnoma predmeti', pPr: '<w:pStyle w:val="Heading1"/>')}'
      '${docxPara('Ijaraga beruvchi Ijarachiga Toshkent shahri, Yunusobod tumani, 4-mavze, 12-uy, 45-xonadonda joylashgan ikki xonali turar joyni vaqtincha foydalanish uchun beradi.', pPr: '<w:numPr><w:ilvl w:val="1"/><w:numId w:val="1"/></w:numPr>')}'
      '${docxPara('Turar joy kommunal xizmatlar bilan taʼminlangan holda topshiriladi.', pPr: '<w:numPr><w:ilvl w:val="1"/><w:numId w:val="1"/></w:numPr>')}'
      '${docxPara('2. Toʻlov tartibi', pPr: '<w:pStyle w:val="Heading1"/>')}'
      '${docxPara('Oylik ijara haqi quyidagi jadvalga muvofiq toʻlanadi:', pPr: '<w:ind w:firstLine="709"/>')}'
      '<w:tbl><w:tblPr><w:tblStyle w:val="TableGrid"/><w:tblW w:w="0" w:type="auto"/></w:tblPr>'
      '<w:tblGrid><w:gridCol w:w="4100"/><w:gridCol w:w="2600"/><w:gridCol w:w="2655"/></w:tblGrid>'
      '<w:tr>${_cell('Davr', bold: true)}${_cell('Summa, soʻm', bold: true)}${_cell('Muddat', bold: true)}</w:tr>'
      '<w:tr>${_cell('Noyabr — dekabr')}${_cell('4 500 000', right: true)}${_cell('har oyning 5-sanasi')}</w:tr>'
      '<w:tr><w:tc><w:tcPr><w:gridSpan w:val="2"/></w:tcPr>${docxPara('Jami (2 oy)', rPr: '<w:b/>')}</w:tc>'
      '${_cell('9 000 000', right: true, bold: true)}</w:tr>'
      '</w:tbl>'
      '${docxPara('3. Tomonlarning majburiyatlari', pPr: '<w:pStyle w:val="Heading1"/>')}'
      '${docxPara('turar joydan maqsadga muvofiq foydalanish;', pPr: '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="2"/></w:numPr>')}'
      '${docxPara('ijara haqini oʻz vaqtida toʻlash;', pPr: '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="2"/></w:numPr>')}'
      '${docxPara('kommunal toʻlovlarni amalga oshirish.', pPr: '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="2"/></w:numPr>')}'
      '<w:p><w:pPr><w:tabs><w:tab w:val="left" w:pos="4536"/></w:tabs><w:spacing w:before="480"/></w:pPr>'
      '${docxRun('Ijaraga beruvchi:', rPr: '<w:b/>')}<w:r><w:tab/></w:r>${docxRun('Ijarachi:', rPr: '<w:b/>')}</w:p>'
      '<w:p><w:pPr><w:tabs><w:tab w:val="left" w:pos="4536"/></w:tabs><w:spacing w:before="240"/></w:pPr>'
      '${docxRun('____________ A. Karimov')}<w:r><w:tab/></w:r>${docxRun('____________ D. Rahimova')}</w:p>',
);

String _cell(String text, {bool bold = false, bool right = false}) =>
    '<w:tc>${docxPara(text, pPr: right ? '<w:jc w:val="right"/>' : '', rPr: bold ? '<w:b/>' : '')}</w:tc>';
