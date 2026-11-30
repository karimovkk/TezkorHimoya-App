import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Soxta HTTP: yo'l bo'yicha status va JSON (tarmoqqa chiqilmaydi).
class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);

  final Map<String, (int, Object?)> routes;
  final hits = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    hits.add(options.path);
    final (status, body) = routes[options.path] ?? (404, const {'detail': 'Not Found'});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// JWT bo'lmagan token — muddati yo'q, oldindan yangilanmaydi; refresh token yo'q.
class _Tokens extends SecureStore {
  @override
  Future<String?> readAccess() async => 'tok';

  @override
  Future<String?> readRefresh() async => null;
}

const _forbidden = (403, {'detail': 'forbidden'});
const _roleDenied = (
  403,
  {
    'detail': {'code': 'role_page_access_denied', 'page_id': 'calls', 'message': 'Yopiq'},
  },
);

/// Repository → API qatlamlari kabi ichma-ich async chaqiruv.
Future<dynamic> _throughLayers(ApiClient api, String path) async {
  await Future<void>.delayed(Duration.zero);
  return Future(() => api.get(path));
}

void main() {
  late _Adapter adapter;
  late ApiClient api;
  late List<ApiEvent> events;

  setUp(() {
    adapter = _Adapter({
      '/calls/invited': _forbidden,
      '/role-closed': _roleDenied,
      '/expired': (401, const {'detail': 'token_expired'}),
      '/ok': (200, const {'items': <Object>[]}),
    });
    Dio dio() =>
        Dio(BaseOptions(baseUrl: 'https://api.test', validateStatus: (_) => true))..httpClientAdapter = adapter;
    api = ApiClient(tokens: _Tokens(), dio: dio(), plainDio: dio());
    events = [];
    api.events.listen(events.add);
  });

  tearDown(() => api.dispose());

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 1));

  test('a normal 403 tells the session (ForbiddenEvent / RoleDeniedEvent)', () async {
    await expectLater(api.get('/calls/invited'), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
    await expectLater(api.get('/role-closed'), throwsA(isA<ApiError>()));
    await settle();
    expect(events, [isA<ForbiddenEvent>(), isA<RoleDeniedEvent>()]);
  });

  test('withSilentForbidden: the 403 is still thrown, but no session event is sent', () async {
    await expectLater(
      ApiClient.withSilentForbidden(() => api.get('/calls/invited')),
      throwsA(isA<ApiError>().having((e) => e.isForbidden, 'isForbidden', isTrue)),
    );
    await expectLater(ApiClient.withSilentForbidden(() => api.get('/role-closed')), throwsA(isA<ApiError>()));
    await settle();
    expect(events, isEmpty, reason: '/auth/me qayta o\'qilmaydi, "bo\'lim yopilgan" chiqmaydi');
    expect(adapter.hits, ['/calls/invited', '/role-closed']);
  });

  test('the silence follows the request through repository/API layers and async gaps', () async {
    await expectLater(
      ApiClient.withSilentForbidden(() => _throughLayers(api, '/calls/invited')),
      throwsA(isA<ApiError>()),
    );
    await settle();
    expect(events, isEmpty);
  });

  test('it is per request: a concurrent normal request still reports its 403', () async {
    final silent = ApiClient.withSilentForbidden(() => _throughLayers(api, '/calls/invited'));
    final loud = _throughLayers(api, '/role-closed');
    await expectLater(silent, throwsA(isA<ApiError>()));
    await expectLater(loud, throwsA(isA<ApiError>()));
    await settle();
    expect(events, [isA<RoleDeniedEvent>()]);

    // Doiradan tashqarida yana odatdagidek.
    await expectLater(api.get('/calls/invited'), throwsA(isA<ApiError>()));
    await settle();
    expect(events.last, isA<ForbiddenEvent>());
  });

  test('forbiddenSilenced is true only inside the scope', () async {
    expect(ApiClient.forbiddenSilenced, isFalse);
    final inside = await ApiClient.withSilentForbidden(() async {
      await Future<void>.delayed(Duration.zero);
      return ApiClient.forbiddenSilenced;
    });
    expect(inside, isTrue);
    expect(ApiClient.forbiddenSilenced, isFalse);
  });

  test('401 handling is untouched: an expired session still ends inside the scope', () async {
    await expectLater(ApiClient.withSilentForbidden(() => api.get('/expired')), throwsA(isA<ApiError>()));
    await settle();
    expect(events, [isA<SessionExpiredEvent>()]);
  });

  test('successful requests return data as before', () async {
    final body = await ApiClient.withSilentForbidden(() => api.get('/ok'));
    expect(body, {'items': <Object>[]});
  });
}
