import 'dart:async';

import 'package:dio/dio.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

typedef FakeCall = ({String method, String path, Object? body, Map<String, dynamic>? query});

/// Tarmoqsiz ApiClient: har so'rovni (metod, yo'l, tana, query) yozib oladi va
/// [reply] javobini qaytaradi (yoki tashlaydi). Javob `Future` ham bo'lishi
/// mumkin — so'rov tugashini test o'zi boshqaradi.
class CabinetFakeApi extends ApiClient {
  CabinetFakeApi(this.reply) : super(tokens: SecureStore());

  final FutureOr<Object?> Function(FakeCall call) reply;
  final calls = <FakeCall>[];

  /// Shu yo'lga yuborilgan so'rovlar.
  List<FakeCall> to(String path) => calls.where((c) => c.path == path).toList();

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
    final call = (method: method, path: path, body: body, query: query);
    calls.add(call);
    return reply(call);
  }
}
