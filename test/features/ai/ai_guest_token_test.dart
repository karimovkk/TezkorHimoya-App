import 'package:dio/dio.dart' show CancelToken, Headers;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_api.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';

// Mehmon AI tokeni (2026-11-23, OPEN_QUESTIONS Q26): `X-Guest-Token` mehmon
// suhbatini yaratish javobining sarlavhasida keladi, saqlanadi va keyingi mehmon
// so'rovlarida yuboriladi (kirgandan keyin `claim-guest` uchun ham). Tarmoq yo'q.

class _Store extends SecureStore {
  String? token;

  @override
  Future<String?> readGuestAiToken() async => token;

  @override
  Future<void> saveGuestAiToken(String? value) async => token = value;
}

/// So'rovlarni yozib oladi; mehmon suhbati yaratilganda sarlavhada token qaytaradi.
class _Client extends ApiClient {
  _Client() : super(tokens: SecureStore());

  final sent = <({String method, String path, Map<String, String>? headers, bool authorized})>[];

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
    sent.add((method: method, path: path, headers: headers, authorized: authorized));
    if (path.endsWith('/messages')) {
      return {
        'assistant': {'content': 'Javob'},
      };
    }
    if (path.endsWith('/chats')) return method == 'POST' ? {'id': 'c1'} : const <Object>[];
    return {'id': 'c1', 'messages': const <Object>[]};
  }

  @override
  Future<({dynamic data, Headers headers})> sendWithHeaders(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
    bool authorized = true,
    Duration? receiveTimeout,
  }) async {
    sent.add((method: method, path: path, headers: headers, authorized: authorized));
    return (
      data: {'id': 'c-guest'},
      headers: Headers.fromMap({
        'x-guest-token': ['gt-1'],
      }),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a guest chat stores X-Guest-Token and later guest requests send it', () async {
    SharedPreferences.setMockInitialValues({});
    final client = _Client();
    final store = _Store();
    final repo = AiRepository(AiApi(client), Prefs(await SharedPreferences.getInstance()), store);

    final chat = await repo.createChat('g-1', 'Savol', guest: true);
    expect(chat.id, 'c-guest');
    expect(store.token, 'gt-1');
    expect(client.sent.single.authorized, isFalse);
    expect(client.sent.single.headers, isNull, reason: 'no token yet on the first chat');

    await repo.chats('g-1', guest: true);
    await repo.thread('g-1', 'c-guest', guest: true);
    await repo.ask('g-1', 'c-guest', 'Savol', guest: true);
    for (final r in client.sent.skip(1)) {
      expect(r.headers, {AiApi.guestTokenHeader: 'gt-1'}, reason: r.path);
      expect(r.authorized, isFalse);
    }
  });

  test('a signed-in user never sends the guest token', () async {
    SharedPreferences.setMockInitialValues({});
    final client = _Client();
    final repo = AiRepository(AiApi(client), Prefs(await SharedPreferences.getInstance()), _Store()..token = 'gt-1');
    await repo.createChat('u-1', 'Savol', guest: false);
    await repo.chats('u-1', guest: false);
    for (final r in client.sent) {
      expect(r.headers, isNull, reason: r.path);
      expect(r.authorized, isTrue);
    }
  });
}
