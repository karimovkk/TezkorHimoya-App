import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Tarmoqsiz ApiClient: har so'rovni yozib oladi va [reply] javobini qaytaradi
/// (yoki tashlaydi). [files] — Bearer bilan yuklanadigan fayllar (yo'l → fayl).
class FakeApi extends ApiClient {
  FakeApi(this.reply, {this.files = const {}}) : super(tokens: SecureStore());

  final Object? Function(String method, String path, Object? body) reply;
  final Map<String, DownloadedFile> files;
  final calls = <({String method, String path, Object? body})>[];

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
    calls.add((method: method, path: path, body: body));
    return reply(method, path, body);
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    calls.add((method: 'DOWNLOAD', path: path, body: null));
    final f = files[path];
    if (f == null) throw ApiError(404, message: 'Not Found');
    return f;
  }
}
