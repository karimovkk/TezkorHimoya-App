import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Soxta HTTP: [reply] — status va JSON (null — tarmoq xatosi); [hold] —
/// javob shu tugaguncha kutadi. Tarmoqqa chiqilmaydi.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);

  (int, Object?)? Function() reply;
  Completer<void>? hold;
  final hits = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    hits.add('${options.method} ${options.path}');
    final wait = hold;
    if (wait != null) await wait.future;
    final r = reply();
    if (r == null) throw DioException.connectionError(requestOptions: options, reason: 'offline');
    return ResponseBody.fromString(
      jsonEncode(r.$2),
      r.$1,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens extends SecureStore {
  @override
  Future<String?> readAccess() async => 'tok';

  @override
  Future<String?> readRefresh() async => null;
}

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void set(SessionState s) => state = s;
}

SessionState _signedIn(String role, {String id = 'u-1', String status = 'active'}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': id, 'role': role, 'name': 'Dilnoza Rahimova', 'account_status': status}),
);

const _caps = {
  'role': 'advokat',
  'permissions': ['ai.copilot'],
  'tools': [
    {'name': 'get_my_works', 'risk': 'read', 'description': 'Works'},
    {'name': 'get_deadlines', 'risk': 'read', 'description': 'Deadlines'},
    {'name': '', 'risk': 'read'},
  ],
  'pages': <Object>[],
};

void main() {
  late _Adapter adapter;
  late ApiClient api;
  late List<ApiEvent> events;

  ProviderContainer make(SessionState session) {
    final c = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(() => _Session(session))],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// So'rov javobi kelib, holat yangilanguncha (haqiqiy vaqt, eng ko'pi 2 s).
  Future<void> settle() async {
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  setUp(() {
    adapter = _Adapter(() => (200, _caps));
    Dio dio() =>
        Dio(BaseOptions(baseUrl: 'https://api.test', validateStatus: (_) => true))..httpClientAdapter = adapter;
    api = ApiClient(tokens: _Tokens(), dio: dio(), plainDio: dio());
    events = [];
    api.events.listen(events.add);
  });

  tearDown(() => api.dispose());

  test('capabilities JSON: lawyer roles open (tools kept), any other role is refused', () {
    final open = lawyerAiAccessFromJson(_caps);
    expect(open.status, LawyerAiStatus.available);
    expect(open.tools, ['get_my_works', 'get_deadlines']);
    expect(lawyerAiAccessFromJson(const {'role': 'yurist'}).status, LawyerAiStatus.available);
    expect(lawyerAiAccessFromJson(const {'role': 'ADVOKAT_TASHKILOTI'}).status, LawyerAiStatus.available);
    expect(lawyerAiAccessFromJson(const {'tools': 'x'}).status, LawyerAiStatus.available, reason: 'no role — open');
    expect(lawyerAiAccessFromJson(const {'role': 'client'}).status, LawyerAiStatus.denied);
    expect(lawyerAiAccessFromJson(null).tools, isEmpty);
  });

  test('a client, a signed-out user and an unverified lawyer: hidden, no request at all', () async {
    for (final s in [
      _signedIn('client'),
      const SessionState(status: AuthStatus.signedOut),
      _signedIn('advokat', status: 'pending'),
    ]) {
      final c = make(s);
      expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.hidden);
      expect(c.read(lawyerAiAccessProvider).visible, isFalse);
    }
    await settle();
    expect(adapter.hits, isEmpty);
  });

  test('a verified lawyer: shown at once (unknown), then available with the tools — one request', () async {
    final c = make(_signedIn('yurist'));
    final first = c.read(lawyerAiAccessProvider);
    expect(first.status, LawyerAiStatus.unknown);
    expect(first.visible, isTrue, reason: 'optimistic, like the web launcher');
    await settle();
    final ready = c.read(lawyerAiAccessProvider);
    expect(ready.status, LawyerAiStatus.available);
    expect(ready.tools, contains('get_deadlines'));
    expect(adapter.hits, ['GET /api/ai/capabilities']);

    // Qayta qurilsa ham (masalan, sessiya yangilandi) — keshdan, so'rovsiz.
    c.invalidate(lawyerAiAccessProvider);
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.available);
    await settle();
    expect(adapter.hits, hasLength(1));
  });

  test('403 copilot_role_required: refused and remembered; the session is not told (no /auth/me reload)', () async {
    adapter.reply = () => (
      403,
      {
        'detail': {'code': 'lawyer_copilot_role_required', 'message': 'Ruxsat yo\'q'},
      },
    );
    final c = make(_signedIn('advokat'));
    c.read(lawyerAiAccessProvider);
    await settle();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.denied);
    expect(c.read(lawyerAiAccessProvider).visible, isFalse);
    expect(events, isEmpty, reason: 'withSilentForbidden');
    c.invalidate(lawyerAiAccessProvider);
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.denied);
    await settle();
    expect(adapter.hits, hasLength(1));
  });

  test('offline or 5xx: stays shown (unknown), not remembered — retry() asks again', () async {
    adapter.reply = () => null;
    final c = make(_signedIn('advokat'));
    c.read(lawyerAiAccessProvider);
    await settle();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.unknown);
    expect(c.read(lawyerAiAccessProvider).visible, isTrue);

    adapter.reply = () => (200, _caps);
    c.read(lawyerAiAccessProvider.notifier).retry();
    c.read(lawyerAiAccessProvider);
    await settle();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.available);
    expect(adapter.hits, hasLength(2));

    // Aniq natijadan keyin retry() hech narsa qilmaydi.
    c.read(lawyerAiAccessProvider.notifier).retry();
    await settle();
    expect(adapter.hits, hasLength(2));
  });

  test('markDenied (an ask got the role 403) hides the entry for this user', () async {
    final c = make(_signedIn('advokat'));
    c.read(lawyerAiAccessProvider);
    await settle();
    c.read(lawyerAiAccessProvider.notifier).markDenied();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.denied);
    c.invalidate(lawyerAiAccessProvider);
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.denied);
  });

  test('another user signs in: probed on its own; signing out hides it', () async {
    final c = make(_signedIn('advokat'));
    c.read(lawyerAiAccessProvider);
    await settle();
    final session = c.read(sessionProvider.notifier) as _Session;
    session.set(_signedIn('yurist', id: 'u-2'));
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.unknown);
    await settle();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.available);
    expect(adapter.hits, hasLength(2));
    session.set(const SessionState(status: AuthStatus.signedOut));
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.hidden);
  });

  test('the probe answer arriving after sign-out does not touch the state (it is kept for that user)', () async {
    final gate = adapter.hold = Completer<void>();
    final c = make(_signedIn('advokat'));
    final sub = c.listen(lawyerAiAccessProvider, (_, _) {});
    addTearDown(sub.close);
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.unknown);
    await settle();
    expect(adapter.hits, hasLength(1), reason: 'the probe is waiting for the answer');
    final session = c.read(sessionProvider.notifier) as _Session;
    session.set(const SessionState(status: AuthStatus.signedOut));
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.hidden);
    gate.complete();
    await settle();
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.hidden, reason: 'a stale answer is not applied');
    // Shu foydalanuvchi qayta kirsa — natija keshdan, yangi so'rovsiz.
    session.set(_signedIn('advokat'));
    expect(c.read(lawyerAiAccessProvider).status, LawyerAiStatus.available);
    await settle();
    expect(adapter.hits, hasLength(1));
  });
}
