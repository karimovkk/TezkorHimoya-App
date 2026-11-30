import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart';

/// Tarmoq o'rnida: so'rovlarni yozadi; [fail] bo'lsa ApiError (production'ga hech narsa ketmaydi).
class _Api extends ApiClient {
  _Api({this.fail = false, this.error}) : super(tokens: SecureStore());

  final bool fail;

  /// Berilsa — shu xato tashlanadi.
  final Object? error;
  final calls = <({String method, String path, Object? body, bool silent})>[];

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
    calls.add((method: method, path: path, body: body, silent: ApiClient.forbiddenSilenced));
    final e = error;
    if (e != null) throw e;
    if (fail) throw ApiError(403, message: 'forbidden');
    return <String, dynamic>{'recording_status': 'requested'};
  }
}

void main() {
  test('paths, methods and bodies match the web contract (backend.ts:7073-7089) and the 11-23 answers', () async {
    final api = _Api();
    final r = RecordingApi(api);
    expect(await r.request('room 1', 'c/2'), isTrue);
    expect(await r.permission('room 1', 'c/2', allowed: false), isTrue);
    expect(await r.start('room 1', 'c/2'), isA<RecStartOk>());
    expect(await r.stop('room 1', 'c/2'), isTrue);
    expect(api.calls.map((c) => '${c.method} ${c.path}'), [
      'POST /secure-chats/room%201/calls/c%2F2/recording-request',
      'PATCH /secure-chats/room%201/calls/c%2F2/recording-permission',
      'POST /secure-chats/room%201/calls/c%2F2/recording/start',
      'POST /secure-chats/room%201/calls/c%2F2/recording/stop',
    ]);
    // Q45/Q52: telefondagi yozuv — `local_audio` (standart `server` LiveKit nusxasini ochadi).
    expect(api.calls[0].body, {'mode': 'local_audio'});
    expect(api.calls[1].body, {'allowed': false, 'reason': ''});
    expect(api.calls[2].body, <String, dynamic>{});
    expect(api.calls[3].body, <String, dynamic>{});
    // Background bookkeeping: a 403 must not reload the session.
    expect(api.calls.every((c) => c.silent), isTrue);
  });

  test('request/permission errors are swallowed; start reports them; empty ids send nothing', () async {
    final api = _Api(fail: true);
    final r = RecordingApi(api);
    expect(await r.request('r', 'c'), isFalse);
    expect(await r.permission('r', 'c', allowed: true), isFalse);
    final failed = await r.start('r', 'c');
    expect(failed, isA<RecStartFailed>());
    expect((failed as RecStartFailed).error, isA<ApiError>().having((e) => e.status, 'status', 403));
    expect(await r.stop('r', 'c'), isFalse, reason: 'stop is best-effort');
    expect(api.calls, hasLength(4));
    final quiet = _Api();
    final q = RecordingApi(quiet);
    expect(await q.request('', 'c'), isFalse);
    expect(await q.start('r', ' '), isA<RecStartFailed>());
    expect(await q.stop('', 'c'), isFalse);
    expect(quiet.calls, isEmpty);
  });

  test('client consent (prepared, off until backend question 1): POST …/recording-consent {allowed, mode}', () async {
    expect(RecordingApi.consentEnabled, isFalse, reason: 'X-Client-Platform bilan birga yoqiladi');
    final api = _Api();
    final r = RecordingApi(api);
    expect(await r.consent('room 1', 'c/2', allowed: true), isTrue);
    expect(await r.consent('room 1', 'c/2', allowed: false), isTrue);
    expect(api.calls.map((c) => '${c.method} ${c.path}'), [
      'POST /secure-chats/room%201/calls/c%2F2/recording-consent',
      'POST /secure-chats/room%201/calls/c%2F2/recording-consent',
    ]);
    expect(api.calls.map((c) => c.body), [
      {'allowed': true, 'mode': 'local_audio'},
      {'allowed': false, 'mode': 'local_audio'},
    ]);
    expect(api.calls.every((c) => c.silent), isTrue);
    expect(await RecordingApi(_Api(fail: true)).consent('r', 'c', allowed: true), isFalse);
    expect(await r.consent('', 'c', allowed: true), isFalse);
    expect(api.calls, hasLength(2));
  });

  test('409 recording_consent_required (MOBILE §7.5): pending users from detail or the top level', () async {
    Future<RecStartResult> start(Object error) => RecordingApi(_Api(error: error)).start('r', 'c');

    final detail = await start(
      ApiError.fromResponse(409, {
        'detail': {
          'code': 'recording_consent_required',
          'pending_user_ids': ['u-1', 7, '', 'u-1'],
        },
      }),
    );
    expect(detail, isA<RecStartConsentRequired>());
    expect((detail as RecStartConsentRequired).pendingUserIds, ['u-1', '7']);

    final top = await start(
      ApiError.fromResponse(409, {
        'code': 'recording_consent_required',
        'pending_user_ids': ['u-2'],
      }),
    );
    expect((top as RecStartConsentRequired).pendingUserIds, ['u-2']);

    // Boshqa 409, tarmoq, 5xx, 404, 405 — oddiy xato (yozuv telefonda davom etadi).
    for (final e in [
      ApiError.fromResponse(409, {
        'detail': {'code': 'recording_already_started'},
      }),
      ApiError.network(),
      ApiError(500),
      ApiError(404, message: 'Not Found'),
      ApiError(405),
    ]) {
      expect(await start(e), isA<RecStartFailed>(), reason: '$e');
    }
    expect(RecordingApi.consentPendingOf(ApiError(403)), isNull);
  });
}
