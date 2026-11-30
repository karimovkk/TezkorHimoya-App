import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Yuborilgan so'rov (tarmoqsiz): 403 "jim"miligi ham yoziladi.
typedef _Sent = ({String path, Map<String, dynamic>? query, bool silent});

/// Tarmoqsiz ApiClient: yo'l bo'yicha javob ([routes]); ApiError — tashlanadi.
class _Api extends ApiClient {
  _Api(this.routes) : super(tokens: SecureStore());

  final Map<String, Object? Function()> routes;
  final sent = <_Sent>[];

  int count(String path) => sent.where((s) => s.path == path).length;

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
    expect(method, 'GET', reason: 'search only reads');
    sent.add((path: path, query: query, silent: ApiClient.forbiddenSilenced));
    final r = routes[path]?.call() ?? ApiError(404, message: 'Not Found');
    if (r is ApiError) throw r;
    return r;
  }
}

/// `/users/search` faqat xodimlarga: oddiy hisobga 403.
ApiError _staffOnly() => ApiError(403, code: 'forbidden');

/// `GET /lawyers` (web `listLawyers({includeUnverified: true})`).
List<Map<String, dynamic>> _lawyers() => [
  {
    'id': 'l-1',
    'user_id': 'u-adv',
    'lawyer_name': 'Dilshod Rahimov',
    'phone': '+998901234567',
    'public_id': 'TH-48213',
    'region': 'tashkent',
    'seller_type': 'advokat_tashkiloti',
  },
  {
    'user': {'id': 'u-yur', 'name': "G'ulom O'g'li", 'phone': '+998 93 555 11 22'},
    'seller_type': 'yurist',
    'region': 'andijan',
    'is_verified': false,
  },
  {'user_id': 'u-gone', 'name': 'Bloklangan Advokat', 'seller_type': 'advokat', 'account_status': 'blocked'},
  {'user_id': 'u-me', 'name': 'Men Advokat', 'seller_type': 'advokat'},
];

/// `GET /lawyers/me/clients` (web `getLawyerClients`).
List<Map<String, dynamic>> _clients() => [
  {'id': 'u-client', 'name': 'Aziz Karimov', 'phone': '+998907776655'},
  {'id': 'u-hidden', 'name': 'Yashirin Mijoz', 'phone': '+998911112233', 'phone_visible': false},
  {
    'id': 'u-pay',
    'name': 'Kutilayotgan Mijoz',
    'phone': '+998944445566',
    'client_phone_hidden_reason': 'order_not_started',
  },
  {'id': 'm-1', 'type': 'manual', 'name': 'Tashqi Aziz', 'phone': '+998901110000'},
  {'id': 'u-adv', 'name': 'Dilshod Rahimov (mijoz)'},
];

_Api _directoryApi({Object? Function()? lawyers, Object? Function()? clients}) => _Api({
  '/users/search': _staffOnly,
  '/lawyers': lawyers ?? () => {'lawyers': _lawyers()},
  '/lawyers/me/clients': clients ?? () => {'items': _clients()},
});

SessionState _signedIn(String id) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': id, 'role': 'advokat', 'name': 'Men'}));

class _Session extends SessionController {
  @override
  SessionState build() => _signedIn('u-me');

  void switchTo(String id) => state = _signedIn(id);
}

void main() {
  group('InviteSearch: staff search (/users/search)', () {
    test('an empty query sends nothing', () async {
      final api = _directoryApi();
      final s = InviteSearch(api, selfId: 'u-me');
      expect(await s.search('   '), isEmpty);
      expect(api.sent, isEmpty);
    });

    test(
      'server results: q, limit 20, role; masked phone, ID, avatar; me, picks and closed accounts left out',
      () async {
        final api = _Api({
          '/users/search': () => {
            'items': [
              {
                'id': 'u-1',
                'name': 'Aziz Karimov 1a2b3c4d',
                'phone': '+998901234567',
                'lexgo_id': 'TH-1',
                'role': 'client',
              },
              {
                'user': {'id': 'u-2', 'first_name': 'Dilnoza', 'last_name': 'Rahimova', 'phone': '+998935551122'},
                'seller_type': 'yurist',
                'avatar_url': '/media/u2.jpg',
              },
              {'id': 'u-me', 'name': 'Men'},
              {'id': 'u-picked', 'name': 'Tanlangan'},
              {'id': 'u-del', 'name': "O'chirilgan", 'account_status': 'soft_deleted'},
              {'id': 'u-ban', 'name': 'Taqiqlangan', 'account_status': 'Banned'},
              {'id': 'u-1', 'name': 'Takror'},
              {'id': '', 'name': 'IDsiz'},
              {'id': 'u-op', 'name': 'Operator', 'role': 'call_center'},
            ],
          },
        });
        final s = InviteSearch(api, selfId: 'u-me');
        final found = await s.search(' aziz ', exclude: const ['u-picked']);
        expect(api.sent.single.path, '/users/search');
        expect(api.sent.single.query, {'q': 'aziz', 'role': null, 'limit': 20});
        expect(api.sent.single.silent, isTrue, reason: 'an expected 403 must not stir the session');
        expect(found.map((c) => c.id), ['u-1', 'u-2', 'u-op']);
        final aziz = found[0];
        expect(aziz.name, 'Aziz Karimov', reason: 'personName drops the id tail');
        expect(aziz.maskedPhone, '+998 90 *** ** 67');
        expect(aziz.publicId, 'TH-1');
        expect(aziz.role, InviteRole.client);
        final dilnoza = found[1];
        expect(dilnoza.name, 'Dilnoza Rahimova');
        expect(dilnoza.maskedPhone, '+998 93 *** ** 22');
        expect(dilnoza.role, InviteRole.yurist);
        expect(dilnoza.avatarUrl, '${Env.apiBase}/media/u2.jpg');
        expect(found[2].role, InviteRole.operator);
        for (final c in found) {
          expect(c.maskedPhone, isNot(contains('1234')), reason: 'never the full number');
        }

        await s.search('di', role: InviteRole.yurist);
        expect(api.sent.last.query?['role'], 'yurist');
        expect(api.count('/users/search'), 2, reason: 'staff search stays on while it answers');
      },
    );

    test('at most 12 results', () async {
      final api = _Api({
        '/users/search': () => {
          'users': [
            for (var i = 0; i < 20; i++) {'id': 'u-$i', 'name': 'Odam $i'},
          ],
        },
      });
      final found = await InviteSearch(api).search('odam');
      expect(found, hasLength(InviteSearch.maxResults));
      expect(InviteSearch.maxResults, 12);
    });

    test('a server error is thrown and does not switch to the directory', () async {
      var fail = true;
      final api = _Api({
        '/users/search': () => fail
            ? ApiError(500)
            : {
                'items': [
                  {'id': 'u-1', 'name': 'Aziz'},
                ],
              },
      });
      final s = InviteSearch(api);
      await expectLater(s.search('aziz'), throwsA(isA<ApiError>()));
      fail = false;
      expect((await s.search('aziz')).single.id, 'u-1');
      expect(api.count('/lawyers'), 0);
    });
  });

  // 2026-11-21 (MOBILE §6, FRONTEND §6): tashqi advokat va yuristga odam
  // qidirish yopiq — `403 external_seller_search_forbidden`. Zaxira katalog
  // (`/lawyers`, `/lawyers/me/clients`) HECH QACHON so'ralmaydi.
  group('InviteSearch: closed for external lawyers (403 external_seller_search_forbidden)', () {
    for (final (name, error) in [
      ('detail.code', ApiError(403, code: InviteSearch.closedCode)),
      ('top-level code', ApiError(403, data: const {'code': 'external_seller_search_forbidden'})),
      (
        'detail object',
        ApiError.fromResponse(403, {
          'detail': {'code': 'external_seller_search_forbidden', 'message': 'Qidiruv yopiq'},
        }),
      ),
    ]) {
      test('$name: empty, closed, the directory is never read, nothing is asked again', () async {
        final api = _directoryApi();
        api.routes['/users/search'] = () => error;
        var closedCalls = 0;
        final s = InviteSearch(api, selfId: 'u-me', onClosed: () => closedCalls++);
        expect(s.closed, isFalse);
        expect(await s.search('aziz'), isEmpty);
        expect(s.closed, isTrue);
        expect(closedCalls, 1);
        expect(await s.search('dilshod'), isEmpty);
        expect(await s.search('90 777'), isEmpty);
        expect(api.count('/users/search'), 1, reason: 'not asked again');
        expect(api.count('/lawyers'), 0);
        expect(api.count('/marketplace/lawyers'), 0);
        expect(api.count('/lawyers/me/clients'), 0);
        expect(closedCalls, 1);
        expect(api.sent.single.silent, isTrue, reason: 'the expected 403 does not stir the session');
      });
    }

    test('another 403 (plain staff-only) still falls back to the directory', () async {
      final api = _directoryApi();
      api.routes['/users/search'] = () => ApiError(403, code: 'permission_denied');
      final s = InviteSearch(api, selfId: 'u-me');
      expect((await s.search('aziz')).map((c) => c.id), ['u-client']);
      expect(s.closed, isFalse);
      expect(api.count('/lawyers'), 1);
    });

    test('created closed (this session already knows): nothing is sent', () async {
      final api = _directoryApi();
      final s = InviteSearch(api, closed: true);
      expect(s.closed, isTrue);
      expect(await s.search('aziz'), isEmpty);
      expect(api.sent, isEmpty);
    });
  });

  group('InviteSearch: directory fallback (401/403/404)', () {
    for (final status in [401, 403, 404]) {
      test('$status switches to lawyers + my clients, once and for good', () async {
        final api = _directoryApi();
        api.routes['/users/search'] = () => ApiError(status);
        final s = InviteSearch(api, selfId: 'u-me');
        final found = await s.search('aziz');
        expect(found.map((c) => c.id), ['u-client']);
        await s.search('dilshod');
        await s.search('rahimov');
        expect(api.count('/users/search'), 1, reason: 'not asked again');
        expect(api.count('/lawyers'), 1, reason: 'the directory is loaded once');
        expect(api.count('/lawyers/me/clients'), 1);
        expect(api.sent.map((r) => r.silent), everyElement(isTrue));
      });
    }

    test('name, Tezkor Himoya ID and phone (4+ digits) — lawyers first, deduped, me and closed accounts out', () async {
      final s = InviteSearch(_directoryApi(), selfId: 'u-me');
      final dilshod = await s.search('DILSHOD');
      expect(dilshod.map((c) => c.id), ['u-adv'], reason: 'the client row with the same id is a duplicate');
      final adv = dilshod.single;
      expect(adv.name, 'Dilshod Rahimov');
      expect(adv.role, InviteRole.advokat);
      expect(adv.region, 'tashkent');
      expect(adv.publicId, 'TH-48213');
      expect(adv.maskedPhone, '+998 90 *** ** 67');
      expect(adv.label, 'Dilshod Rahimov');

      expect((await s.search('th-482')).map((c) => c.id), ['u-adv']);
      expect((await s.search('90 777 66')).map((c) => c.id), ['u-client'], reason: '7 digits inside the phone');
      expect((await s.search('776 6')).map((c) => c.id), ['u-client'], reason: '4 digits are enough');
      expect((await s.search('76 6')).map((c) => c.id), isEmpty, reason: 'fewer than 4 digits');
      expect((await s.search('advokat')).map((c) => c.id), isEmpty, reason: 'only me and the blocked account match');
      expect((await s.search('men')).map((c) => c.id), isEmpty);
      expect((await s.search('aziz')).map((c) => c.id), ['u-client'], reason: 'manual (non-platform) clients skipped');
      expect((await s.search('aziz', exclude: const ['u-client'])), isEmpty);
    });

    test('hidden client phones are neither shown nor searchable', () async {
      final s = InviteSearch(_directoryApi());
      final hidden = await s.search('yashirin');
      expect(hidden.single.maskedPhone, '');
      expect(hidden.single.label, 'Yashirin Mijoz');
      expect(await s.search('1112233'), isEmpty);
      expect(await s.search('4445566'), isEmpty, reason: 'a hidden reason on the parent row');
      expect((await s.search('kutilayotgan')).single.maskedPhone, '');
    });

    test('Cyrillic, new Latin and curly apostrophes find the same people', () async {
      final s = InviteSearch(_directoryApi());
      expect((await s.search('Азиз')).map((c) => c.id), ['u-client']);
      expect((await s.search('Дилшод Раҳимов')).map((c) => c.id), ['u-adv']);
      expect((await s.search('g’ulom o‘g‘li')).map((c) => c.id), ['u-yur'], reason: 'iPhone smart quotes');
      expect((await s.search('ğulom öğli')).map((c) => c.id), ['u-yur'], reason: 'new Latin alphabet');
      expect((await s.search('Ғулом')).map((c) => c.id), ['u-yur']);
    });

    test('role filter applies to the directory too', () async {
      final s = InviteSearch(_directoryApi());
      expect((await s.search('rahimov', role: InviteRole.client)).map((c) => c.id), isEmpty);
      expect((await s.search('o', role: InviteRole.yurist)).map((c) => c.id), ['u-yur']);
      expect((await s.search('aziz', role: InviteRole.client)).map((c) => c.id), ['u-client']);
    });

    test('/lawyers unavailable → /marketplace/lawyers (limit 100)', () async {
      final api = _directoryApi(lawyers: () => ApiError(404, message: 'Not Found'));
      api.routes['/marketplace/lawyers'] = () => {
        'items': [
          {'user_id': 'u-m', 'lawyer_name': 'Market Advokat', 'seller_type': 'advokat'},
        ],
      };
      final found = await InviteSearch(api).search('market');
      expect(found.single.id, 'u-m');
      final market = api.sent.firstWhere((r) => r.path == '/marketplace/lawyers');
      expect(market.query, {'limit': 100});
    });

    test('a client account: no clients list (403), lawyers still found', () async {
      final api = _directoryApi(clients: () => ApiError(403));
      final found = await InviteSearch(api, selfId: 'u-client').search('dilshod');
      expect(found.single.id, 'u-adv');
    });

    test('no internet while loading the directory: the next search loads it again', () async {
      var online = false;
      final api = _directoryApi(
        lawyers: () => online ? {'lawyers': _lawyers()} : ApiError.network(),
        clients: () => online ? {'items': _clients()} : ApiError.network(),
      );
      api.routes['/marketplace/lawyers'] = () => online ? const <String, dynamic>{} : ApiError.network();
      final s = InviteSearch(api);
      expect(await s.search('dilshod'), isEmpty);
      online = true;
      expect((await s.search('dilshod')).single.id, 'u-adv');
      expect(api.count('/lawyers'), 2);
      await s.search('aziz');
      expect(api.count('/lawyers'), 2, reason: 'a good directory stays cached');
    });

    test('a refusal (4xx) is final: the directory is not re-read', () async {
      final api = _directoryApi(clients: () => ApiError(403));
      final s = InviteSearch(api);
      await s.search('a');
      await s.search('b');
      expect(api.count('/lawyers/me/clients'), 1);
    });
  });

  group('InviteRole', () {
    test('web inviteRole mapping', () {
      expect(InviteRole.of('client'), InviteRole.client);
      expect(InviteRole.of('Advokat'), InviteRole.advokat);
      expect(InviteRole.of('advokat_tashkiloti'), InviteRole.advokat);
      expect(InviteRole.of('advocate'), InviteRole.advokat);
      expect(InviteRole.of('yurist'), InviteRole.yurist);
      expect(InviteRole.of('lawyer'), InviteRole.yurist);
      for (final r in ['admin', 'superadmin', 'manager', 'call_center', 'callcenter', 'operator', 'sales']) {
        expect(InviteRole.of(r), InviteRole.operator, reason: r);
      }
      expect(InviteRole.of(''), InviteRole.other);
      expect(InviteRole.of(null), InviteRole.other);
      expect(InviteRole.operator.backendName, isNull);
      expect(const InviteCandidate(id: 'x', name: '').label, '—');
      expect(const InviteCandidate(id: 'x', name: '', maskedPhone: '+998 90 *** ** 67').label, '+998 90 *** ** 67');
    });
  });

  group('inviteSearchProvider', () {
    test('leaves me out and is rebuilt for another account', () async {
      final api = _directoryApi();
      final c = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(_Session.new)],
      );
      addTearDown(c.dispose);
      final sub = c.listen(inviteSearchProvider, (_, _) {});
      addTearDown(sub.close);
      final first = c.read(inviteSearchProvider);
      expect(first.selfId, 'u-me');
      expect((await first.search('men')).map((x) => x.id), isEmpty);
      (c.read(sessionProvider.notifier) as _Session).switchTo('u-client');
      final second = c.read(inviteSearchProvider);
      expect(second, isNot(same(first)));
      expect(second.selfId, 'u-client');
      expect((await second.search('men')).map((x) => x.id), ['u-me']);
    });

    test('the closed search is remembered for the session (no repeat request) and reset for another account', () async {
      final api = _directoryApi();
      api.routes['/users/search'] = () => ApiError(403, code: InviteSearch.closedCode);
      final c = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(_Session.new)],
      );
      addTearDown(c.dispose);
      final closed = c.listen(peopleSearchClosedProvider, (_, _) {});
      addTearDown(closed.close);
      var sub = c.listen(inviteSearchProvider, (_, _) {});
      expect(c.read(peopleSearchClosedProvider), isFalse);
      expect(await c.read(inviteSearchProvider).search('aziz'), isEmpty);
      expect(c.read(peopleSearchClosedProvider), isTrue, reason: 'the sheets show "closed"');
      // Oyna yopildi va yana ochildi — yangi qidiruvchi ham yopiq, so'rov yo'q.
      sub.close();
      await pumpEventQueue();
      sub = c.listen(inviteSearchProvider, (_, _) {});
      addTearDown(sub.close);
      final again = c.read(inviteSearchProvider);
      expect(again.closed, isTrue);
      expect(await again.search('dilshod'), isEmpty);
      expect(api.count('/users/search'), 1);
      // Boshqa hisob — qaytadan.
      (c.read(sessionProvider.notifier) as _Session).switchTo('u-staff');
      expect(c.read(peopleSearchClosedProvider), isFalse);
      expect(c.read(inviteSearchProvider).closed, isFalse);
    });
  });
}
