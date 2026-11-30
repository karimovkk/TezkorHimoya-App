import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import 'docx_fixture.dart';

// Fayl turini aniqlash (fayl boshidagi belgi > MIME > kengaytma) va ko'ruvchi
// ma'lumoti (nom, tur yozuvi, manba).

const _ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1, 0, 0, 0, 0];
const _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0];

DocFileKind _kind(List<int> bytes, [String name = '', String? mime]) =>
    DocFileKind.of(bytes, fileName: name, contentType: mime);

void main() {
  final docx = buildDocx(body: docxPara('a'));
  final xlsx = ZipEncoder().encodeBytes(Archive()..add(ArchiveFile.string('xl/workbook.xml', '<workbook/>')));

  group('DocFileKind', () {
    test('magic bytes win over the name and type', () {
      expect(_kind('%PDF-1.7\n'.codeUnits), DocFileKind.pdf);
      expect(_kind([...List.filled(300, 0x20), ...'%PDF-1.4'.codeUnits], 'x.bin'), DocFileKind.pdf);
      expect(_kind(docx), DocFileKind.docx);
      expect(_kind(docx, 'natija.pdf', 'application/pdf'), DocFileKind.docx);
      expect(_kind('%PDF-1.7'.codeUnits, 'hujjat.docx'), DocFileKind.pdf);
    });

    test('MIME type or extension when the bytes are not recognised', () {
      expect(_kind([1, 2, 3], '', 'application/pdf; charset=binary'), DocFileKind.pdf);
      expect(_kind([1, 2, 3], 'Shartnoma.PDF'), DocFileKind.pdf);
      expect(
        _kind([1, 2, 3], '', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'),
        DocFileKind.docx,
      );
      for (final ext in ['docx', 'docm', 'dotx', 'dotm']) {
        expect(_kind([1, 2, 3], 'a.$ext'), DocFileKind.docx, reason: ext);
      }
      expect(_kind(const [], 'bo\'sh.pdf'), DocFileKind.pdf);
    });

    test('other files stay with the system: images, old .doc, spreadsheets', () {
      expect(_kind(_png, 'rasm.png', 'image/png'), DocFileKind.other);
      expect(_kind(_ole, 'eski.doc', 'application/msword'), DocFileKind.other);
      expect(_kind(xlsx, 'jadval.xlsx'), DocFileKind.other);
      expect(_kind([1, 2, 3]), DocFileKind.other);
      expect(DocFileKind.other.viewable, isFalse);
    });

    test('a ".docx" that is really an old or encrypted Word file is still Word (viewer shows the error)', () {
      expect(_kind(_ole, 'shifrlangan.docx'), DocFileKind.docx);
      expect(_kind(xlsx, 'buzilgan.docx'), DocFileKind.docx);
    });
  });

  group('DocFileViewer', () {
    final l = lookupAppLocalizations(const Locale('uz'));

    test('readable titles: no path, no extension, underscores → spaces; machine names → "Hujjat"', () {
      String title(String name, [String fallback = '']) => DocFileViewer.titleOf(
        l,
        DownloadedFile(bytes: const [], fileName: name),
        fallbackName: fallback,
      );
      expect(title('Ijara_shartnomasi.docx'), 'Ijara shartnomasi');
      expect(title('docs/2026/Da\'vo ariza (nusxa).pdf'), "Da'vo ariza (nusxa)");
      expect(title('%D0%94%D0%BE%D0%B3%D0%BE%D0%B2%D0%BE%D1%80.docx'), 'Договор');
      expect(title('', 'natija.pdf'), 'natija');
      expect(title('3f2b9c1e-77aa-4d1b-9a3e-0c5f2d6b8e11.pdf'), l.docFilesUntitled);
      expect(title('20261120153045.docx'), l.docFilesUntitled);
      expect(title('', 'file'), l.docFilesUntitled);
    });

    test('args: subtitle by kind, actions passed through, not protected; sources load', () {
      const pdf = DownloadedFile(bytes: [0x25, 0x50, 0x44, 0x46, 0x2D], fileName: 'ariza.pdf');
      final args = DocFileViewer.argsOf(l, pdf);
      expect(args.title, 'ariza');
      expect(args.subtitle, l.docFilesPdf);
      expect(args.protected, isFalse);
      expect(args.source, isA<DocLoadSource>());
      final word = DocFileViewer.argsOf(l, DownloadedFile(bytes: docx, fileName: 'a.docx'));
      expect(word.subtitle, l.docFilesWord);
      expect(word.source, isA<DocLoadSource>());
    });

    test('a Word source loads blocks and the page spec', () async {
      final source = DocFileViewer.sourceOf(DownloadedFile(bytes: docx, fileName: 'a.docx')) as DocLoadSource;
      final loaded = await source.loader();
      expect(loaded, isA<DocBlocksSource>());
      expect((loaded as DocBlocksSource).blocks, isNotEmpty);
    });
  });
}
