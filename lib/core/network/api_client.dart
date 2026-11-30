import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../config/client_platform.dart';
import '../config/env.dart';
import '../storage/secure_storage.dart';
import '../utils/contact_guard.dart';
import 'api_error.dart';
import 'json_read.dart';

/// ApiClient'dan sessiyaga yuboriladigan hodisalar.
sealed class ApiEvent {
  const ApiEvent();
}

/// Refresh 401/403 qaytardi yoki refresh token yo'q — sessiya tugadi.
final class SessionExpiredEvent extends ApiEvent {
  const SessionExpiredEvent();
}

/// Rolga yopilgan sahifa API'si chaqirildi (403 `role_page_access_denied`).
final class RoleDeniedEvent extends ApiEvent {
  const RoleDeniedEvent(this.denied);
  final RoleDenied denied;
}

/// Boshqa 403: ruxsatlar o'zgargan bo'lishi mumkin — `/auth/me` qayta o'qiladi.
final class ForbiddenEvent extends ApiEvent {
  const ForbiddenEvent(this.code);
  final String code;
}

/// Bearer token bilan yuklab olingan fayl.
class DownloadedFile {
  const DownloadedFile({required this.bytes, required this.fileName, this.contentType});
  final List<int> bytes;

  /// `Content-Disposition` dagi nom ('' — server bermagan).
  final String fileName;
  final String? contentType;
}

/// Hamma HTTP so'rovlar shu klass orqali o'tadi. To'g'ridan-to'g'ri `Dio()`
/// yaratmang. Xato bo'lsa [ApiError] tashlaydi.
///
/// Qoidalar (`law/lib/http.ts`):
/// - 401 bo'lsa (token yuborilgan va yo'l auth/kod yo'li bo'lmasa) bitta
///   umumiy `/auth/refresh`, keyin so'rov BIR marta qayta yuboriladi.
/// - Sessiya faqat refresh 401/403 qaytarsa yoki refresh token bo'lmasa tugaydi.
/// - Mijoz ↔ advokat matnida kontakt bo'lsa, so'rov yuborilmaydi (422
///   `platform_contact_blocked`).
class ApiClient {
  ApiClient({required this.tokens, Dio? dio, Dio? plainDio})
    : _dio = dio ?? Dio(baseOptions()),
      _plain = plainDio ?? Dio(baseOptions());

  final SecureStore tokens;
  final Dio _dio;

  /// Refresh va logout uchun alohida Dio (aylanib qolmasin).
  final Dio _plain;

  final _events = StreamController<ApiEvent>.broadcast();
  Stream<ApiEvent> get events => _events.stream;

  /// Har kirish/chiqishda oshadi: eski hisob so'rovi yangi token bilan
  /// qayta yuborilmasin.
  int _epoch = 0;
  int get epoch => _epoch;
  void bumpEpoch() => _epoch++;

  Future<String?>? _refreshing;

  static const defaultReceiveTimeout = Duration(seconds: 30);

  /// AI javobi, hujjat/shartnoma generatsiyasi: 1 daqiqadan oshishi mumkin.
  static const longReceiveTimeout = Duration(minutes: 5);

  /// Bu yo'llarda 401 bo'lsa refresh QILINMAYDI (noto'g'ri OTP kodi ikki
  /// marta yuborilib, urinishlar kuymasin).
  static final noRefresh = RegExp(r'^/(auth/(login|refresh|register|password|logout|2fa)|identity/verify)');

  /// [body] ichida yuborilgan so'rovlar 403 da sessiyaga hodisa
  /// ([ForbiddenEvent], [RoleDeniedEvent]) YUBORMAYDI — xato baribir
  /// tashlanadi. Fondagi zaxira so'rovlar uchun (masalan `/calls/invited` har
  /// 15 s): ular ruxsat o'zgarganini bildirmaydi, `/auth/me` qayta-qayta
  /// o'qilmasin, router yangilanmasin va "bo'lim yopilgan" xabari chiqmasin.
  ///
  /// So'rov bo'yicha yoqiladi, imzolar o'zgarmaydi: zona qiymati so'rovning
  /// butun async zanjiriga o'tadi (repository va API qatlami orqali ham).
  /// 401 → refresh va [SessionExpiredEvent] odatdagidek ishlaydi.
  static Future<T> withSilentForbidden<T>(Future<T> Function() body) =>
      runZoned(body, zoneValues: {_silentForbiddenKey: true});

  /// Hozirgi kod [withSilentForbidden] ichida ishlayaptimi.
  static bool get forbiddenSilenced => Zone.current[_silentForbiddenKey] == true;

  static final Object _silentForbiddenKey = Object();

  /// Ikkala Dio'ning (asosiy va refresh/logout) umumiy sozlamasi. Sarlavhalar
  /// shu yerda: `Accept`, `User-Agent` va yoqilgan bo'lsa `X-Client-Platform`
  /// ([ClientPlatform]). Sarlavha shu bitta joyda bo'lgani uchun hamma
  /// join-token va join so'rovlari (keyin qo'shiladiganlari ham) uni o'zi oladi.
  static BaseOptions baseOptions() => BaseOptions(
    baseUrl: Env.apiBase,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: defaultReceiveTimeout,
    headers: {'Accept': 'application/json', 'User-Agent': Env.userAgent, ...ClientPlatform.headers()},
    validateStatus: (_) => true,
  );

  Future<dynamic> get(String path, {Map<String, dynamic>? query, Duration? receiveTimeout, CancelToken? cancelToken}) =>
      send('GET', path, query: query, receiveTimeout: receiveTimeout, cancelToken: cancelToken);

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) => send(
    'POST',
    path,
    body: body,
    query: query,
    receiveTimeout: receiveTimeout,
    headers: headers,
    cancelToken: cancelToken,
  );

  Future<dynamic> put(String path, {Object? body, Map<String, dynamic>? query}) =>
      send('PUT', path, body: body, query: query);

  Future<dynamic> patch(String path, {Object? body, Map<String, dynamic>? query}) =>
      send('PATCH', path, body: body, query: query);

  Future<dynamic> delete(String path, {Object? body, Map<String, dynamic>? query}) =>
      send('DELETE', path, body: body, query: query);

  /// Asosiy so'rov. JSON javobni (Map/List/null) qaytaradi.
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
    _guardContacts(method, path, body: body);
    final res = await _authed(
      path,
      authorized: authorized,
      (token) => _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: _clean(query),
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: {..._auth(token), ...?headers},
          receiveTimeout: receiveTimeout ?? defaultReceiveTimeout,
        ),
      ),
    );
    final data = res.data;
    if (data is String && data.trim().isEmpty) return null;
    return data;
  }

  /// [send] kabi, lekin javob sarlavhalari bilan (masalan, mehmon AI
  /// suhbatini yaratganda keladigan `X-Guest-Token`, 2026-11-23).
  Future<({dynamic data, Headers headers})> sendWithHeaders(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
    bool authorized = true,
    Duration? receiveTimeout,
  }) async {
    _guardContacts(method, path, body: body);
    final res = await _authed(
      path,
      authorized: authorized,
      (token) => _dio.request<dynamic>(
        path,
        data: body,
        options: Options(
          method: method,
          headers: {..._auth(token), ...?headers},
          receiveTimeout: receiveTimeout ?? defaultReceiveTimeout,
        ),
      ),
    );
    final data = res.data;
    return (data: data is String && data.trim().isEmpty ? null : data, headers: res.headers);
  }

  /// Multipart yuklash. [form] har urinishda yangi FormData qaytarishi kerak
  /// (refreshdan keyin qayta yuborish uchun). [fields] — kontakt tekshiruvi
  /// uchun matn maydonlari.
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    _guardContacts(method, path, fields: fields);
    final res = await _authed(
      path,
      (token) => _dio.request<dynamic>(
        path,
        data: form(),
        cancelToken: cancelToken,
        onSendProgress: onProgress == null
            ? null
            : (sent, total) {
                if (total > 0) onProgress((sent / total).clamp(0, 1).toDouble());
              },
        options: Options(method: method, headers: _auth(token), receiveTimeout: receiveTimeout ?? longReceiveTimeout),
      ),
    );
    onProgress?.call(1);
    return res.data;
  }

  /// Faylni Bearer token bilan yuklab oladi (chat fayllari, shartnomalar,
  /// hujjatlar). Oddiy havola sifatida OCHILMAYDI.
  /// [authorized] false — imzolangan havola (MD 2026-11-26 §3): Authorization sarlavhasi yuborilmaydi va 401 da
  /// hisob tokeni yangilanmaydi (havola eskirgan — chaqiruvchi yangisini so'raydi).
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    final res = await _authed(
      authorized: authorized,
      path,
      (token) => _dio.get<List<int>>(
        path,
        queryParameters: _clean(query),
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': '*/*', ..._auth(token)},
          receiveTimeout: longReceiveTimeout,
        ),
      ),
    );
    return DownloadedFile(
      bytes: res.data ?? const [],
      fileName: _fileName(res.headers.value('content-disposition') ?? ''),
      contentType: res.headers.value('content-type'),
    );
  }

  Future<Response<T>> _authed<T>(
    String path,
    Future<Response<T>> Function(String? token) request, {
    bool authorized = true,
  }) async {
    final epoch = _epoch;
    var token = authorized ? await tokens.readAccess() : null;
    // Muddati tugagan (yoki 30 soniyada tugaydigan) tokenni oldindan yangilaymiz.
    // Bu refresh qilinmaydigan yo'llarda (masalan /auth/2fa/*) 401 boshi berk
    // qolmasligi uchun kerak.
    if (token != null) {
      final exp = tokenExpiry(token);
      if (exp != null && exp.isBefore(DateTime.now().toUtc().add(const Duration(seconds: 30)))) {
        token = await refreshAccessToken(token) ?? token;
      }
    }
    var res = await _guard(() => request(token));
    final sent = token;
    if (res.statusCode == 401 && sent != null && !noRefresh.hasMatch(path)) {
      final fresh = await refreshAccessToken(sent);
      if (fresh != null && fresh != sent && epoch == _epoch) {
        res = await _guard(() => request(fresh));
      }
    }
    final status = res.statusCode ?? 0;
    if (status < 200 || status >= 300) throw _toError(res);
    return res;
  }

  Future<Response<T>> _guard<T>(Future<Response<T>> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) throw ApiError.aborted();
      final r = e.response;
      if (r != null) return Response<T>(requestOptions: r.requestOptions, statusCode: r.statusCode, headers: r.headers);
      throw ApiError.network();
    }
  }

  ApiError _toError(Response<dynamic> res) {
    final err = ApiError.fromResponse(
      res.statusCode ?? 0,
      res.data,
      retryAfterHeader: res.headers.value('retry-after'),
    );
    // Fondagi so'rov (withSilentForbidden) — sessiyaga xabar bermaymiz.
    if (err.status == 403 && !forbiddenSilenced) {
      final denied = err.roleDenied;
      _events.add(denied != null ? RoleDeniedEvent(denied) : ForbiddenEvent(err.errorCode));
    }
    return err;
  }

  /// Access tokenni yangilaydi. Bir vaqtda faqat bitta refresh ishlaydi;
  /// boshqa so'rov allaqachon yangilagan bo'lsa, o'sha token qaytadi.
  Future<String?> refreshAccessToken(String failedToken) =>
      _refreshing ??= _refresh(failedToken).whenComplete(() => _refreshing = null);

  Future<String?> _refresh(String failedToken) async {
    final current = await tokens.readAccess();
    if (current != null && current != failedToken) return current;
    final rt = await tokens.readRefresh();
    if (rt == null) {
      _events.add(const SessionExpiredEvent());
      return null;
    }
    final epoch = _epoch;
    try {
      final r = await _plain.post<dynamic>('/auth/refresh', data: {'refresh_token': rt});
      final s = r.statusCode ?? 0;
      if (epoch != _epoch) return null;
      if (s == 401 || s == 403) {
        _events.add(const SessionExpiredEvent());
        return null;
      }
      // 429, 5xx — sessiya qoladi, keyinroq yana urinadi.
      if (s < 200 || s >= 300) return null;
      final j = dict(r.data);
      final access = strOrNull(pick(j, const ['access_token', 'token']));
      if (access == null) return null;
      await tokens.saveTokens(access, strOrNull(pick(j, const ['refresh_token', 'refreshToken'])) ?? rt);
      return access;
    } on DioException {
      return null;
    }
  }

  /// Logout: chaqiruvchi lokal holatni allaqachon tozalagan bo'lishi kerak.
  /// Serverda sessiyani bekor qilish — eng yaxshi urinish (xatolar e'tiborsiz).
  Future<void> revokeSession({String? access, String? refresh}) async {
    Future<int> post(String? bearer, String? rt) async {
      try {
        final r = await _plain.post<dynamic>(
          '/auth/logout',
          data: rt != null ? {'refresh_token': rt} : <String, dynamic>{},
          options: Options(headers: _auth(bearer)),
        );
        return r.statusCode ?? 0;
      } on DioException {
        return 0;
      }
    }

    final s = await post(access, refresh);
    if (s != 401 || refresh == null) return;
    try {
      final r = await _plain.post<dynamic>('/auth/refresh', data: {'refresh_token': refresh});
      final j = dict(r.data);
      final fresh = strOrNull(pick(j, const ['access_token', 'token']));
      if ((r.statusCode ?? 0) >= 200 && (r.statusCode ?? 0) < 300 && fresh != null) {
        await post(fresh, strOrNull(pick(j, const ['refresh_token', 'refreshToken'])) ?? refresh);
      } else {
        await post(null, refresh);
      }
    } on DioException {
      await post(null, refresh);
    }
  }

  void _guardContacts(String method, String path, {Object? body, Map<String, String>? fields}) {
    final kinds = contactKindsInRequest(method, path, body: body, fields: fields);
    if (kinds.isEmpty) return;
    throw ApiError(
      422,
      code: 'platform_contact_blocked',
      data: {
        'detail': {'code': 'platform_contact_blocked', 'kinds': kinds.map((k) => k.name).toList()},
      },
    );
  }

  static Map<String, String> _auth(String? token) =>
      token == null || token.isEmpty ? const {} : {'Authorization': 'Bearer $token'};

  static Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.trim().isEmpty) return;
      if (v is Iterable && v.isEmpty) return;
      out[k] = v is bool ? v.toString() : v;
    });
    return out;
  }

  static String _fileName(String disposition) {
    final star = RegExp(r"filename\*\s*=\s*(?:UTF-8'')?([^;]+)", caseSensitive: false).firstMatch(disposition);
    final plain = RegExp(r'filename\s*=\s*"?([^";]+)"?', caseSensitive: false).firstMatch(disposition);
    if (star != null) {
      final raw = star.group(1)!.trim().replaceAll(RegExp(r'^"|"$'), '');
      try {
        return Uri.decodeComponent(raw);
      } catch (_) {
        return plain?.group(1)?.trim() ?? '';
      }
    }
    return plain?.group(1)?.trim() ?? '';
  }

  /// JWT access tokenning amal qilish muddati (yo'q bo'lsa null).
  static DateTime? tokenExpiry(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = numOrNull(dict(jsonDecode(payload))['exp']);
      if (exp == null) return null;
      return DateTime.fromMillisecondsSinceEpoch((exp * 1000).round(), isUtc: true);
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _events.close();
    _dio.close();
    _plain.close();
  }
}
