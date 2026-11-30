import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_api.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';

class _FakeLegalApi implements LegalApi {
  final requests = <String>[];

  /// `lang` → javob (yoki `ApiError`).
  Map<String, Object?> byLang = {};
  Object? acceptReply;

  Future<dynamic> _answer(String what, String lang) async {
    requests.add('$what?lang=$lang');
    final r = byLang[lang];
    if (r is ApiError) throw r;
    return r;
  }

  @override
  Future<dynamic> listConsents(String lang) => _answer('list', lang);

  @override
  Future<dynamic> getConsent(String id, String lang) => _answer('id/$id', lang);

  @override
  Future<dynamic> getConsentBySlug(String slug, String lang) => _answer('slug/$slug', lang);

  @override
  Future<dynamic> myConsents(String lang) => _answer('me', lang);

  @override
  Future<dynamic> accept(String id, String version) async {
    requests.add('accept/$id/$version');
    final r = acceptReply;
    if (r is ApiError) throw r;
    return r;
  }
}

void main() {
  late _FakeLegalApi api;
  late LegalRepository repo;

  setUp(() {
    api = _FakeLegalApi();
    repo = LegalRepository(api);
  });

  test('language mapping', () {
    expect(LegalRepository.legalLang('ru'), 'ru');
    expect(LegalRepository.legalLang('en-US'), 'en');
    expect(LegalRepository.legalLang('uz'), 'uz');
    expect(LegalRepository.legalLang('uz_cyrl'), 'uz');
  });

  test('422 legal_language_not_supported is retried once in Uzbek', () async {
    api.byLang = {
      'en': ApiError.fromResponse(422, {'detail': {'code': 'legal_language_not_supported', 'message': 'x'}}),
      'uz': {'id': 'd1', 'slug': 'privacy', 'version': '1.0', 'title': 'Maxfiylik siyosati', 'body': 'Matn'},
    };
    final d = await repo.getDocBySlug('privacy', 'en');
    expect(api.requests, ['slug/privacy?lang=en', 'slug/privacy?lang=uz']);
    expect(d.title, 'Maxfiylik siyosati');
  });

  test('other errors are not retried', () async {
    api.byLang = {'ru': ApiError.fromResponse(404, {'detail': 'Not Found'})};
    await expectLater(repo.getDocBySlug('nope', 'ru'), throwsA(isA<ApiError>()));
    expect(api.requests, ['slug/nope?lang=ru']);
  });

  test('lists are read bare or from items/data wrappers; rows without id are dropped', () async {
    api.byLang = {
      'uz': {
        'items': [
          {'id': 'a', 'slug': 'privacy', 'version': '1.0'},
          {'slug': 'no_id'},
          {'id': 'b', 'slug': ''},
        ],
      },
    };
    expect((await repo.listDocs('uz')).map((d) => d.id), ['a']);
    api.byLang = {
      'ru': [
        {'consent': {'id': 'c1', 'slug': 'privacy', 'version': '1.0'}, 'accepted': true},
        {'accepted': true},
      ],
    };
    expect((await repo.myConsents('ru')).map((r) => r.id), ['c1']);
  });

  test('accept outcomes never throw', () async {
    api.acceptReply = {'ok': true};
    expect((await repo.accept('d1', '1.0')).outcome, ConsentAcceptOutcome.synced);
    expect(api.requests.last, 'accept/d1/1.0');
    api.acceptReply = ApiError.fromResponse(409, {'detail': 'conflict'});
    expect((await repo.accept('d1', '1.0')).outcome, ConsentAcceptOutcome.synced);
    api.acceptReply = ApiError.network();
    expect((await repo.accept('d1', '1.0')).outcome, ConsentAcceptOutcome.retry);
    api.acceptReply = ApiError.fromResponse(404, {'detail': 'Not Found'});
    expect((await repo.accept('d1', '1.0')).outcome, ConsentAcceptOutcome.failed);
  });
}
