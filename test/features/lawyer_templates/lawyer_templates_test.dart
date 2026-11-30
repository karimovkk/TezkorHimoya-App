import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_card.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_category.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_page.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_title.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/logic/templates_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_labels.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../../test_preview/fakes/workspace_fakes.dart';

// Yurist shablonlari kutubxonasi: kartalar (`GET /document-templates-catalog`,
// nofaollari tashlanadi), yo'nalishlar, nom tozalash, sahifalash ("Yana N ta")
// va yo'nalish/til yozuvlari.

void main() {
  group('models', () {
    test('card: title cleaned (leading _, trailing dot, .docx), fallback to the file name', () {
      final c = TemplateCard.fromJson({
        'id': 't1',
        'title': '_Ижро хужжатини ижро этиш тўғрисида ариза.',
        'description': '_Ижро хужжатини ижро этиш тўғрисида ариза',
        'category': 'legal-doc-civil',
        'language': 'UZ-CYRL',
        'has_source_file': true,
        'source_file_name': 'ariza.docx',
      });
      expect(c.title, 'Ижро хужжатини ижро этиш тўғрисида ариза');
      expect(c.description, isEmpty, reason: 'same as the title');
      expect(c.language, 'uz-cyrl');
      expect(c.hasSourceFile, isTrue);
      final f = TemplateCard.fromJson({'id': 't2', 'title': '', 'source_file_name': 'Ishonchnoma namunasi.docx'});
      expect(f.title, 'Ishonchnoma namunasi');
      expect(TemplateCard.fromJson({'id': 't3', 'title': '0f8fad5b-d9cb-469f-a165-70867728950e'}).title, isEmpty);
    });

    test('title: a stray Latin letter inside a Cyrillic word is fixed, Roman numerals kept', () {
      expect(TemplateTitle.clean('Cуд мажлисини қолдириш'), 'Суд мажлисини қолдириш');
      expect(TemplateTitle.clean('(II гуруҳ) ногиронлик'), '(II гуруҳ) ногиронлик');
      expect(TemplateTitle.clean('Lexgo 2.0'), 'Lexgo 2.0');
    });

    test('page: inactive, id-less and title-less cards are dropped; total and has_more', () {
      final p = TemplatePage.fromJson({
        'items': [
          {'id': 'a', 'title': 'A'},
          {'id': 'b', 'title': 'B', 'is_active': false},
          {'id': '', 'title': 'C'},
          {'id': 'd', 'title': ''},
        ],
        'total': 989,
        'has_more': true,
      });
      expect(p.items.map((c) => c.id), ['a']);
      expect(p.total, 989);
      expect(p.hasMore, isTrue);
      expect(TemplatePage.fromJson({'items': <Object>[]}).hasMore, isFalse);
    });

    test('categories: key or slug, count, languages; key-less dropped', () {
      final list = TemplateCategory.listFromBody([
        ...tplCategoriesJson(),
        {'slug': 'legal-doc-family', 'name': 'Family', 'templates_count': '4'},
        {'title': 'kalitsiz'},
      ]);
      expect(list, hasLength(5));
      expect(list.last.key, 'legal-doc-family');
      expect(list.last.templatesCount, 4);
      expect(list.first.languages, ['uz-cyrl']);
    });
  });

  group('labels', () {
    test('known areas and languages are translated; unknown keys never show raw codes', () {
      final l = lookupAppLocalizations(const Locale('uz'));
      expect(TemplateLabels.category(l, 'legal-doc-civil'), 'Fuqarolik');
      expect(TemplateLabels.category(l, 'legal-doc-family', fallback: 'Oilaviy'), 'Oilaviy');
      expect(TemplateLabels.category(l, 'legal-doc-family'), 'Legal doc family');
      expect(TemplateLabels.language(l, 'uz-cyrl'), "O'zbekcha (kirill)");
      expect(TemplateLabels.language(l, 'xx'), '');
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(TemplateLabels.category(ru, 'legal-doc-administrative'), 'Административные');
    });
  });

  group('catalog controller', () {
    late WsFakeApi api;
    late ProviderContainer c;

    setUp(() {
      api = tplPreviewApi();
      c = ProviderContainer(overrides: [apiClientProvider.overrideWithValue(api)], retry: (_, _) => null);
      addTearDown(c.dispose);
    });

    test('first page: limit 48, offset 0; category and q only when set', () async {
      const q = TemplateQuery();
      final sub = c.listen(templateCatalogProvider(q), (_, _) {});
      addTearDown(sub.close);
      final s = await c.read(templateCatalogProvider(q).future);
      expect(s.items, hasLength(48));
      expect(s.total, 989);
      expect(s.hasMore, isTrue);
      expect(s.left, 941);
      expect(api.queries['GET /document-templates-catalog']!.single, {
        'limit': '48',
        'offset': '0',
        'category': '',
        'q': '',
      });

      const q2 = TemplateQuery(category: 'legal-doc-criminal', query: ' ariza ');
      final sub2 = c.listen(templateCatalogProvider(q2), (_, _) {});
      addTearDown(sub2.close);
      await c.read(templateCatalogProvider(q2).future);
      expect(api.queries['GET /document-templates-catalog']!.last, {
        'limit': '48',
        'offset': '0',
        'category': 'legal-doc-criminal',
        'q': 'ariza',
      });
    });

    test('load more: next offset, cards appended once; stops at the end', () async {
      const q = TemplateQuery(category: 'legal-doc-administrative');
      final sub = c.listen(templateCatalogProvider(q), (_, _) {});
      addTearDown(sub.close);
      var s = await c.read(templateCatalogProvider(q).future);
      expect(s.items, hasLength(23));
      expect(s.hasMore, isFalse);
      await c.read(templateCatalogProvider(q).notifier).loadMore();
      expect(api.count('GET /document-templates-catalog'), 1, reason: 'nothing more to load');

      const all = TemplateQuery();
      final sub2 = c.listen(templateCatalogProvider(all), (_, _) {});
      addTearDown(sub2.close);
      await c.read(templateCatalogProvider(all).future);
      final ctrl = c.read(templateCatalogProvider(all).notifier);
      await ctrl.loadMore();
      s = c.read(templateCatalogProvider(all)).requireValue;
      expect(s.items, hasLength(96));
      expect(s.items.map((i) => i.id).toSet(), hasLength(96));
      expect(api.queries['GET /document-templates-catalog']!.last?['offset'], '48');
      expect(s.loadingMore, isFalse);
    });

    test('load more error keeps the list and the error; a retry clears it', () async {
      const q = TemplateQuery();
      final sub = c.listen(templateCatalogProvider(q), (_, _) {});
      addTearDown(sub.close);
      await c.read(templateCatalogProvider(q).future);
      final ok = api.routes['GET /document-templates-catalog']!;
      api.routes['GET /document-templates-catalog'] = (_, _) => throw ApiError.network();
      final ctrl = c.read(templateCatalogProvider(q).notifier);
      await ctrl.loadMore();
      var s = c.read(templateCatalogProvider(q)).requireValue;
      expect(s.items, hasLength(48));
      expect(s.moreError, isA<ApiError>());
      api.routes['GET /document-templates-catalog'] = ok;
      await ctrl.loadMore();
      s = c.read(templateCatalogProvider(q)).requireValue;
      expect(s.items, hasLength(96));
      expect(s.moreError, isNull);
    });

    test('categories are sorted by count; an error gives an empty list', () async {
      final list = await c.read(templateCategoriesProvider.future);
      expect(list.map((x) => x.key), [
        'legal-doc-civil',
        'legal-doc-economic',
        'legal-doc-administrative',
        'legal-doc-criminal',
      ]);
      api.routes['GET /document-template-categories'] = (_, _) => throw ApiError(500);
      c.invalidate(templateCategoriesProvider);
      expect(await c.read(templateCategoriesProvider.future), isEmpty);
    });
  });
}
