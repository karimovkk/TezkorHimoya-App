import 'dart:async';

import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

// "Mijozdan hujjat so'rash" testlari uchun soxtalar: tarmoqsiz ApiClient
// (kutilmagan so'rov — 404 va [DrFakeApi.unexpected] ga yoziladi; production'ga
// hech narsa ketmaydi), sessiyalar, boshqariladigan socket va fayl tanlagich.

/// Javob funksiyasi: tana (POST) yoki null.
typedef DrHandler = Object? Function(Object? body);

class DrUpload {
  DrUpload(this.path, this.fields, this.files);

  final String path;
  final Map<String, String> fields;

  /// Maydon nomi → fayl nomi.
  final Map<String, String> files;
}

class DrFakeApi extends ApiClient {
  DrFakeApi([Map<String, DrHandler>? routes]) : routes = {...?routes}, super(tokens: SecureStore());

  /// `"METHOD /path"` (so'rov qismisiz) → javob. Xato tashlashi ham mumkin.
  final Map<String, DrHandler> routes;

  /// Hamma chaqiruvlar: `"METHOD /path"` (yuklash — `"UPLOAD /path"`, yuklab olish — `"DOWNLOAD /path"`).
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final queries = <String, Map<String, dynamic>?>{};
  final uploads = <DrUpload>[];

  /// Javobi yozilmagan so'rovlar (test buni bo'sh deb tekshiradi).
  final unexpected = <String>[];

  /// Yuklash javobi (null — `routes['UPLOAD …']`).
  Future<Object?> Function(String path, void Function(double)? onProgress, CancelToken? cancel)? onUpload;

  int count(String call) => calls.where((c) => c == call).length;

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
    final key = '$method $path';
    calls.add(key);
    bodies[key] = body;
    queries[key] = query;
    await Future<void>.delayed(Duration.zero);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    return h(body);
  }

  @override
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    final key = 'UPLOAD $path';
    calls.add(key);
    final fd = form();
    uploads.add(
      DrUpload(
        path,
        {for (final f in fd.fields) f.key: f.value},
        {for (final f in fd.files) f.key: f.value.filename ?? ''},
      ),
    );
    final custom = onUpload;
    if (custom != null) return custom(path, onProgress, cancelToken);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    onProgress?.call(0.5);
    onProgress?.call(1);
    return h(null);
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    final key = 'DOWNLOAD $path';
    calls.add(key);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    return h(null)! as DownloadedFile;
  }
}

/// So'rov JSON'i (web shakli).
Map<String, dynamic> drJson(
  String id, {
  String title = 'Pasport nusxasi',
  String status = 'requested',
  String message = '',
  String by = 'Dilnoza Rahimova',
  String byId = '',
  String client = '',
  String clientName = '',
  String created = '2026-11-21T09:05:00Z',
  Map<String, dynamic>? file,
}) => {
  'id': id,
  'title': title,
  'status': status,
  'message': message,
  'requested_by_name': by,
  if (byId.isNotEmpty) 'requested_by_user_id': byId,
  if (client.isNotEmpty) 'client_user_id': client,
  if (clientName.isNotEmpty) 'client_name': clientName,
  'created_at': created,
  'file': file,
};

/// Yuborilgan fayl JSON'i.
Map<String, dynamic> drFile({
  String name = 'Pasport nusxasi.pdf',
  String url = '/workspace/files/f1/download',
  String mime = 'application/pdf',
  int size = 1992294,
  String id = 'f1',
  String scan = '',
}) => {
  'id': id,
  'file_name': name,
  'download_url': url,
  'mime_type': mime,
  'size': size,
  if (scan.isNotEmpty) 'scan_status': scan,
};

class DrClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Aziz Karimov', 'lexgo_id': 'TH-100245'}),
  );
}

/// Tasdiqlangan advokat.
class DrSellerSession extends SessionController {
  DrSellerSession({this.limited = false});

  final bool limited;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': 'advokat',
      'name': 'Dilnoza Rahimova',
      'lexgo_id': 'TH-200118',
      'account_status': limited ? 'pending' : 'active',
    }),
    seller: SellerAccess.fromJson({'limited_access': limited, 'secure_chat': true}),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

class DrSignedOutSession extends SessionController {
  @override
  SessionState build() => const SessionState(status: AuthStatus.signedOut);
}

/// Boshqariladigan socket: [emit] — hodisa, [reconnect] — qayta ulanish.
class DrSocket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnected = StreamController<void>.broadcast();

  void emit(Map<String, dynamic> frame) => _events.add(frame);
  void reconnect() => _reconnected.add(null);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) =>
      events.where((m) => (m['event'] as String? ?? '').startsWith(prefix));

  @override
  Stream<void> get reconnected => _reconnected.stream;

  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();

  @override
  bool get isOpen => false;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  Future<void> reconnectNow() async {}

  @override
  Future<void> dispose() async {
    await _events.close();
    await _reconnected.close();
  }
}

/// Soxta fayl tanlagich: natijalar oldindan beriladi, chaqiruvlar yoziladi.
class FakeDocPicker implements DocPicker {
  FakeDocPicker({this.scanner = false, this.scanResult, this.galleryResult, this.filesResult, this.error});

  bool scanner;
  PickedDocFile? scanResult;
  PickedDocFile? galleryResult;
  PickedDocFile? filesResult;

  /// Tanlashda tashlanadigan xato (masalan, `DocScanException`).
  Object? error;
  final calls = <String>[];
  final discarded = <String>[];
  List<String>? lastExtensions;

  @override
  Future<bool> scannerAvailable() async => scanner;

  @override
  Future<PickedDocFile?> scan({required String title}) async {
    calls.add('scan:$title');
    if (error != null) throw error!;
    return scanResult;
  }

  @override
  Future<PickedDocFile?> gallery({required String title}) async {
    calls.add('gallery:$title');
    if (error != null) throw error!;
    return galleryResult;
  }

  @override
  Future<PickedDocFile?> files({required List<String> extensions}) async {
    calls.add('files');
    lastExtensions = extensions;
    if (error != null) throw error!;
    return filesResult;
  }

  @override
  Future<void> discard(PickedDocFile file) async => discarded.add(file.path);
}

/// Imkoniyat yoqilgan holatdagi asosiy soxtalar.
List<Override> drOverrides(
  DrFakeApi api, {
  bool seller = false,
  bool limited = false,
  DrSocket? socket,
  DocPicker? picker,
  bool signedIn = true,
  bool enabled = true,
  SessionController Function()? session,
}) => [
  apiClientProvider.overrideWithValue(api),
  docRequestsEnabledProvider.overrideWithValue(enabled),
  userSocketProvider.overrideWithValue(socket ?? DrSocket()),
  appResumesProvider.overrideWithValue(const Stream.empty()),
  if (session != null)
    sessionProvider.overrideWith(session)
  else if (!signedIn)
    sessionProvider.overrideWith(DrSignedOutSession.new)
  else if (seller)
    sessionProvider.overrideWith(() => DrSellerSession(limited: limited))
  else
    sessionProvider.overrideWith(DrClientSession.new),
  if (picker != null) docPickerProvider.overrideWithValue(picker),
];
