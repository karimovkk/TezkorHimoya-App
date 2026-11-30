import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_document_screen.dart';

import '../../helpers/app_harness.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

final _doc = ConsentDoc.fromJson({
  'id': 'o1',
  'slug': 'user_offer',
  'version': '1.0',
  'title': 'FOYDALANUVCHI OFERTASI',
  'language': 'uz',
  'body':
      "1. UMUMIY QOIDALAR\n<p>Ushbu oferta <b>Tezkor Himoya</b> xizmatlaridan foydalanish shartlarini belgilaydi.</p>\n"
      "Savollar bo'yicha: https://tezkorhimoya.uz/help yoki support@tezkorhimoya.uz",
});

class _Repo implements LegalRepository {
  _Repo(this.doc);
  final ConsentDoc doc;

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async => doc;

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => [doc];

  @override
  Future<ConsentDoc> getDoc(String id, String lang) async => doc;

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);
}

Future<void> _pump(WidgetTester tester, Locale locale, {ConsentDoc? doc}) async {
  await tester.pumpWidget(
    appHarness(
      const LegalDocumentScreen(slug: 'user_offer'),
      locale: locale,
      overrides: [
        legalRepositoryProvider.overrideWithValue(_Repo(doc ?? _doc)),
        langCodeProvider.overrideWithValue(locale.languageCode),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

/// Ko'ruvchidagi hujjat bandlari ("O'qish" rejimi — har blok alohida;
/// xatboshi chekinishi — matndagi bo'sh joy belgisi, olib tashlanadi).
List<String> _paragraphs(WidgetTester tester) => tester
    .renderObjectList<RenderDocText>(find.byType(DocText))
    .map((r) => r.span.toPlainText().replaceAll('\uFFFC', ''))
    .toList();

/// Huquqiy hujjat (2026-11-18; 2026-11-20 dan hujjat ko'ruvchisida): sarlavha
/// va har band ilova yozuvida; belgilash (HTML teglari) olib tashlanadi,
/// havola va e-pochta o'zgarmaydi.
void main() {
  testWidgets('Cyrillic: title and every paragraph, links and the brand untouched', (tester) async {
    await _pump(tester, _cyrl);
    expect(find.byType(DocReadingView), findsOneWidget);
    expect(find.text('Фойдаланувчи офертаси'), findsOneWidget);
    expect(_paragraphs(tester), [
      '1. УМУМИЙ ҚОИДАЛАР',
      'Ушбу оферта Tezkor Himoya хизматларидан фойдаланиш шартларини белгилайди.',
      'Саволлар бўйича: https://tezkorhimoya.uz/help ёки support@tezkorhimoya.uz',
    ]);
    expect(_paragraphs(tester).join(), isNot(contains('<')));
  });

  testWidgets('new Latin alphabet', (tester) async {
    await _pump(tester, _latn);
    expect(find.text('Foydalanuvçi ofertasi'), findsOneWidget);
    expect(_paragraphs(tester), contains('Savollar böyiça: https://tezkorhimoya.uz/help yoki support@tezkorhimoya.uz'));
  });

  testWidgets('a Russian document stays as it is in ru', (tester) async {
    final ru = ConsentDoc.fromJson({
      'id': 'o1',
      'slug': 'user_offer',
      'title': 'Пользовательская оферта',
      'language': 'ru',
      'requested_language': 'ru',
      'body': 'Настоящая оферта определяет условия.',
    });
    await _pump(tester, const Locale('ru'), doc: ru);
    expect(find.text('Пользовательская оферта'), findsOneWidget);
    expect(_paragraphs(tester), ['Настоящая оферта определяет условия.']);
  });
}
