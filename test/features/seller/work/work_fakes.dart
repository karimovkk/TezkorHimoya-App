import 'dart:async';

import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart' show WsStatus;
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Javob funksiyasi: tana (yuklashda — forma maydonlari) va so'rov
/// parametrlari bilan chaqiriladi; qiymat, Future yoki xato qaytaradi.
typedef WorkRoute = FutureOr<Object?> Function(Object? body, Map<String, dynamic>? query);

/// Tarmoqsiz ApiClient: `"METHOD /path"` (yuklash — `"UPLOAD METHOD /path"`)
/// bo'yicha javob qaytaradi va har chaqiruvni yozib boradi.
class FakeWorkApi extends ApiClient {
  FakeWorkApi(this.routes) : super(tokens: SecureStore());

  final Map<String, WorkRoute> routes;

  /// Chaqiruvlar ketma-ketligi.
  final calls = <String>[];

  /// Har chaqiruvning so'rov parametrlari (kalit — `"METHOD /path"`).
  final queries = <String, List<Map<String, dynamic>?>>{};

  /// Oxirgi tana (kalit — `"METHOD /path"`).
  final bodies = <String, Object?>{};

  /// `upload` chaqiruvlari: metod, yo'l va forma yasash funksiyasi.
  final uploads = <({String method, String path, FormData Function() form})>[];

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
    (queries[key] ??= []).add(query);
    bodies[key] = body;
    final h = routes[key];
    if (h == null) throw ApiError(404, message: 'Not Found');
    return h(body, query);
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
    final key = 'UPLOAD $method $path';
    calls.add(key);
    uploads.add((method: method, path: path, form: form));
    final h = routes[key];
    if (h == null) throw ApiError(404, message: 'Not Found');
    return h(fields, null);
  }
}

/// Tasdiqlangan advokat ([hidden] — yopiq sahifalar).
class FakeWorkSession extends SessionController {
  FakeWorkSession([this.hidden = const []]);

  final List<String> hidden;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat', 'name': 'Advokat'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
    seller: SellerAccess.fromJson(const {
      'limited_access': false,
      'available_actions': {'accept_orders': true},
    }),
  );
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// Boshqariladigan socket (tarmoqsiz): [emit] — hodisa, [reconnect] — qayta ulanish.
class WorkSocket implements UserSocket {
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

/// [api] bilan ishlaydigan provayderlar: socket ulanmaydi, sessiya tayyor.
/// [hidden] — rol siyosati yopgan sahifalar; [session] — boshqa sessiya
/// (masalan, tasdiqlanmagan advokat); [socket] — boshqariladigan socket.
List<Override> workOverrides(
  FakeWorkApi api, {
  List<String> hidden = const [],
  SessionController Function()? session,
  UserSocket? socket,
}) => [
  apiClientProvider.overrideWithValue(api),
  userSocketProvider.overrideWithValue(socket ?? UserSocket(api)),
  sessionProvider.overrideWith(session ?? () => FakeWorkSession(hidden)),
  badgesProvider.overrideWith(_Badges.new),
];

/// Kontrollerlar uchun konteyner (avtomatik retry o'chiq).
ProviderContainer workContainer(FakeWorkApi api, {UserSocket? socket, SessionController Function()? session}) {
  final c = ProviderContainer(
    retry: (retryCount, error) => null,
    overrides: workOverrides(api, socket: socket, session: session),
  );
  addTearDown(c.dispose);
  return c;
}
