import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/config/client_platform.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Soxta HTTP: har so'rovning yo'li va sarlavhalari yoziladi (tarmoqqa chiqilmaydi).
class _Adapter implements HttpClientAdapter {
  final requests = <({String path, Map<String, dynamic> headers})>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add((path: options.path, headers: Map.of(options.headers)));
    final body = switch (options.path) {
      '/auth/refresh' => {'access_token': 'fresh'},
      '/secure-chats/r1/calls/c1/join-token' => {'livekit_token': 'lk'},
      _ => {'ok': true},
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      options.path == '/expired' ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// JWT bo'lmagan token (oldindan yangilanmaydi); refresh token bor.
class _Tokens extends SecureStore {
  String access = 'tok';

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => 'refresh';

  @override
  Future<void> saveTokens(String access, String refresh) async => this.access = access;
}

/// [ApiClient] ning o'z sozlamasi bilan (testdagi yagona farq — soxta adapter
/// va soxta manzil), har ikkala Dio.
(ApiClient, _Adapter) _client() {
  final adapter = _Adapter();
  Dio dio() => Dio(ApiClient.baseOptions().copyWith(baseUrl: 'https://api.test'))..httpClientAdapter = adapter;
  return (ApiClient(tokens: _Tokens(), dio: dio(), plainDio: dio()), adapter);
}

void main() {
  tearDown(() {
    ClientPlatform.debugEnabledOverride = null;
    ClientPlatform.debugPlatformOverride = null;
  });

  test('the header is off by default (owner decision 7): no X-Client-Platform anywhere', () async {
    expect(ClientPlatform.headerEnabled, isFalse);
    ClientPlatform.debugPlatformOverride = 'ios';
    final (api, adapter) = _client();
    await api.get('/secure-chats/r1/calls/c1/join-token');
    await api.post('/secure-chats/r1/calls/c1/join');
    expect(adapter.requests, hasLength(2));
    for (final r in adapter.requests) {
      expect(r.headers.containsKey(ClientPlatform.header), isFalse, reason: r.path);
      expect(r.headers['Accept'], 'application/json');
    }
    api.dispose();
  });

  test('switched on: join-token, join and every other request say ios / android', () async {
    ClientPlatform.debugEnabledOverride = true;
    for (final platform in ['ios', 'android']) {
      ClientPlatform.debugPlatformOverride = platform;
      final (api, adapter) = _client();
      await api.get('/secure-chats/r1/calls/c1/join-token');
      await api.post('/secure-chats/r1/calls/c1/join');
      await api.get('/calls/invited');
      expect(adapter.requests.map((r) => r.headers[ClientPlatform.header]), [platform, platform, platform]);
      api.dispose();
    }
  });

  test('switched on: the refresh retry (the second Dio) carries it too', () async {
    ClientPlatform.debugEnabledOverride = true;
    ClientPlatform.debugPlatformOverride = 'android';
    final (api, adapter) = _client();
    await expectLater(api.get('/expired'), throwsA(anything));
    final paths = adapter.requests.map((r) => r.path).toList();
    expect(paths, ['/expired', '/auth/refresh', '/expired']);
    expect(adapter.requests.every((r) => r.headers[ClientPlatform.header] == 'android'), isTrue);
    api.dispose();
  });

  test('switched on but not a phone (tests, web, desktop): nothing is sent', () async {
    ClientPlatform.debugEnabledOverride = true;
    ClientPlatform.debugPlatformOverride = '';
    expect(clientPlatformName(), isNull);
    expect(ClientPlatform.headers(), isEmpty);
    final (api, adapter) = _client();
    await api.get('/secure-chats/r1/calls/c1/join-token');
    expect(adapter.requests.single.headers.containsKey(ClientPlatform.header), isFalse);
    api.dispose();
  });

  test('under flutter test the real platform is unknown', () {
    expect(clientPlatformName(), isNull);
    ClientPlatform.debugEnabledOverride = true;
    expect(ClientPlatform.headers(), isEmpty, reason: 'only ios and android are ever sent');
  });
}
