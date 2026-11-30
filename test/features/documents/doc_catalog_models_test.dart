import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';

void main() {
  group('DocTemplateCategory', () {
    test('reads the real /document-template-categories sample', () {
      final body = jsonDecode(File('docs/backend_samples/document-template-categories.json').readAsStringSync());
      final list = DocTemplateCategory.listFromJson(body);
      expect(list, hasLength(4));
      final civil = list.firstWhere((c) => c.key == 'legal-doc-civil');
      expect(civil.title, 'Legal Doc Civil');
      expect(civil.templatesCount, 625);
      expect(civil.languages, ['uz-cyrl']);
      expect(civil.listUrl, '/document-templates-catalog?category=legal-doc-civil');
    });

    test('fallback keys: slug, name, wrapped list; keyless rows dropped', () {
      final list = DocTemplateCategory.listFromJson({
        'categories': [
          {
            'slug': 'legal-doc-economic',
            'name': 'Economic',
            'templates_count': '3',
            'languages': ['ru', ''],
          },
          {'title': 'no key'},
        ],
      });
      expect(list, hasLength(1));
      expect(list.single.key, 'legal-doc-economic');
      expect(list.single.title, 'Economic');
      expect(list.single.templatesCount, 3);
      expect(list.single.languages, ['ru']);
    });
  });

  group('DocTemplateCard', () {
    test('reads the real /document-templates-catalog sample', () {
      final body = dict(jsonDecode(File('docs/backend_samples/document-templates-catalog.json').readAsStringSync()));
      final cards = mapList(body['items'], DocTemplateCard.fromJson);
      expect(cards, isNotEmpty);
      final first = cards.first;
      expect(first.id, '64801945-598d-4386-bb6a-eaeb05b479a3');
      expect(first.category, 'legal-doc-economic');
      expect(first.language, 'uz-cyrl');
      expect(first.hasSourceFile, isTrue);
      expect(first.sourceFileName, endsWith('.docx'));
      expect(first.mimeType, contains('wordprocessingml'));
      expect(first.updatedAt, DateTime.parse('2026-09-23T09:42:02.458618Z'));
      expect(first.isActive, isTrue);
      // Tavsif nom bilan bir xil bo'lsa — ko'rsatilmaydi.
      expect(first.description, isEmpty);
    });

    test('title falls back to the source file name without extension', () {
      final c = DocTemplateCard.fromJson({
        'id': 't1',
        'title': '7c9e6679-7425-40de-944b-e07fc1f90ae7',
        'source_file_name': '_Ijara shartnomasi.docx',
        'description': 'Turar joy ijarasi',
        'has_source_file': 'true',
        'published_at': '2026-10-01T10:00:00',
        'is_active': false,
      });
      expect(c.title, 'Ijara shartnomasi');
      expect(c.description, 'Turar joy ijarasi');
      // `has_source_file` faqat `true` bo'lsa.
      expect(c.hasSourceFile, isFalse);
      expect(c.updatedAt, DateTime.utc(2026, 10, 1, 10));
      expect(c.isActive, isFalse);
    });
  });
}
