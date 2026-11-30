import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';

void main() {
  group('cleanDocTitle', () {
    test('drops leading underscore, extension and trailing dot', () {
      expect(cleanDocTitle('_ Ариза.docx'), 'Ариза');
      expect(cleanDocTitle('Даъво аризаси.'), 'Даъво аризаси');
      expect(cleanDocTitle('va h.k.'), 'va h.k.');
      expect(cleanDocTitle('  Ijara   shartnomasi  '), 'Ijara shartnomasi');
    });

    test('UUID-only title is empty', () {
      expect(cleanDocTitle('64801945-598d-4386-bb6a-eaeb05b479a3'), '');
    });

    test('fixes a stray Latin letter inside a Cyrillic word', () {
      // Lotin "C" va "E" kirill so'z ichida.
      expect(cleanDocTitle('Cуд мажлисини бошқа кунга қолдириш'), 'Суд мажлисини бошқа кунга қолдириш');
      expect(cleanDocTitle('КОМПЛEКСДАГИ'), 'КОМПЛЕКСДАГИ');
      // Rim raqami "I" o'zgarmaydi, lotin nomga tegilmaydi.
      expect(cleanDocTitle('(II гуруҳ) ариза'), '(II гуруҳ) ариза');
      expect(cleanDocTitle('Nikoh shartnomasi'), 'Nikoh shartnomasi');
    });
  });

  test('cleanDocText keeps the trailing full stop', () {
    expect(cleanDocText('_Ариза матни.'), 'Ариза матни.');
  });

  test('mime and extension helpers', () {
    expect(mimeFromName('a.PDF'), 'application/pdf');
    expect(extFromMime('application/vnd.openxmlformats-officedocument.wordprocessingml.document'), 'docx');
    expect(extFromMime(null), '');
    expect(humanizeSlug('claimant_full_name'), 'Claimant full name');
  });
}
