import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_catalog_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_categories_provider.dart';

/// Tarmoqsiz mijoz: so'rovlarni (yo'l va parametrlar bilan) yozib oladi.
class _Api extends ApiClient {
  _Api(this.reply) : super(tokens: SecureStore());

  final Object? Function(String path, Map<String, dynamic>? query) reply;
  final calls = <({String path, Map<String, dynamic>? query})>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    expect(method, 'GET', reason: 'the catalog is read only');
    calls.add((path: path, query: query));
    return reply(path, query);
  }
}

/// `services_url` javobi (production, "Юридик маслаҳат", 2026-11-23).
Object? _servicesSample() => jsonDecode(File('docs/backend_samples/catalog_services.json').readAsStringSync());

Object? _categoriesSample() =>
    jsonDecode(File('docs/backend_samples/marketplace_service-categories.json').readAsStringSync());

void main() {
  group('CatalogService (web normService)', () {
    test('the production sample: the document-template row is left out', () {
      final list = CatalogService.listFromJson(_servicesSample());
      expect(list, hasLength(4), reason: '5 rows, one tied to a document template');
      expect(list.any((s) => s.title == 'Ёзма юридик хулоса'), isFalse);
      final first = list.first;
      expect(first.id, 'b77531ef-c338-435b-9c52-bef453814b86');
      expect(first.categoryId, '240f3315-8df1-410f-b7db-590e888dd888');
      expect(first.categoryTitle, 'Юридик маслаҳат');
      expect(first.offerable, isTrue);
    });

    test('fallbacks and guards', () {
      final s = CatalogService.fromJson({
        'service_id': 's1',
        'name': '_Шартнома.docx',
        'title_uz_latn': 'Shartnoma',
        'delivery_minutes': 1440,
        'advokat_required': true,
      });
      expect((s.id, s.title, s.titleUzLatn), ('s1', 'Шартнома', 'Shartnoma'));
      expect((s.deliveryMinutes, s.advokatRequired), (1440, true));
      expect(CatalogService.fromJson({'id': 'x', 'is_active': false}).offerable, isFalse);
      expect(CatalogService.fromJson({'title': 'no id'}).offerable, isFalse);
      // UUID'dan iborat nom — bo'sh karta qolmasin (asl matn).
      const uuid = '5c53e8bd-d789-489c-80ee-47e44d92b76b';
      expect(CatalogService.fromJson({'id': 'x', 'title': uuid}).title, uuid);
      expect(
        CatalogService.listFromJson({
          'services': [
            {'id': 'a'},
            {'id': 'a'},
          ],
        }),
        hasLength(1),
      );
    });
  });

  group('LawyersRepository', () {
    test('categories: GET /marketplace/service-categories (33 with services_url)', () async {
      final api = _Api((path, _) => _categoriesSample());
      final cats = await LawyersRepository(api).serviceCategories();
      expect(api.calls.single.path, '/marketplace/service-categories');
      expect(cats, hasLength(33));
    });

    test('category services: the backend services_url (path + its own parameters)', () async {
      final api = _Api((path, _) => _servicesSample());
      final cat = ServiceCategory.fromJson({
        'id': 'c-1',
        'services_url': '/services?category_id=c-1&catalog_only=true&summary=true',
      });
      final list = await LawyersRepository(api).categoryServices(cat);
      expect(api.calls.single.path, '/services');
      expect(api.calls.single.query, {'category_id': 'c-1', 'catalog_only': 'true', 'summary': 'true'});
      expect(list, hasLength(4));
    });

    test('no (or a foreign) services_url — the documented default path', () async {
      final api = _Api((path, _) => const <Object>[]);
      final repo = LawyersRepository(api);
      await repo.categoryServices(ServiceCategory.fromJson({'id': 'c 2'}));
      await repo.categoryServices(
        ServiceCategory.fromJson({'id': 'c3', 'services_url': 'https://evil.example/services?category_id=c3'}),
      );
      expect(api.calls.map((c) => c.path), ['/services', '/services']);
      expect(api.calls.first.query, {'category_id': 'c 2', 'catalog_only': 'true', 'summary': 'true'});
      expect(api.calls.last.query?['category_id'], 'c3');
    });
  });

  group('categoryCatalogProvider', () {
    test('uses the category\'s services_url, keeps the answer for the app lifetime and fills the index', () async {
      final api = _Api(
        (path, query) => path == '/marketplace/service-categories' ? _categoriesSample() : _servicesSample(),
      );
      final c = ProviderContainer(overrides: [lawyersRepositoryProvider.overrideWithValue(LawyersRepository(api))]);
      addTearDown(c.dispose);
      final cats = await c.read(serviceCategoriesProvider.future);
      final yuridik = cats.firstWhere((x) => x.slug.startsWith('cat-yuridik-maslahat'));
      final list = await c.read(categoryCatalogProvider(yuridik.id).future);
      expect(list, hasLength(4));
      expect(api.calls.last.query?['category_id'], yuridik.id);
      await c.read(categoryCatalogProvider(yuridik.id).future);
      expect(api.calls.where((x) => x.path == '/services'), hasLength(1), reason: 'cached');
      expect(c.read(catalogServicesIndexProvider).keys, containsAll(list.map((s) => s.id)));
      // Tortib yangilash — qayta o'qiladi.
      c.invalidate(categoryCatalogProvider(yuridik.id));
      await c.read(categoryCatalogProvider(yuridik.id).future);
      expect(api.calls.where((x) => x.path == '/services'), hasLength(2));
    });

    test('an unknown category id still asks the default path; an error stays an error (screen falls back)', () async {
      final api = _Api((path, _) => throw StateError('offline'));
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [lawyersRepositoryProvider.overrideWithValue(LawyersRepository(api))],
      );
      addTearDown(c.dispose);
      await expectLater(c.read(categoryCatalogProvider('zz').future), throwsStateError);
      expect(api.calls.single.query?['category_id'], 'zz');
      expect(c.read(catalogServicesIndexProvider), isEmpty);
    });
  });
}
