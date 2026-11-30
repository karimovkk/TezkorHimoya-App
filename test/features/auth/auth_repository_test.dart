import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_api.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';

/// HTTP qatlami o'rnida: javob yoki `ApiError`.
class _FakeAuthApi implements AuthApi {
  Object? reply;
  final sent = <String, Map<String, dynamic>>{};

  Future<dynamic> _answer(String path, Map<String, dynamic> body) async {
    sent[path] = body;
    final r = reply;
    if (r is ApiError) throw r;
    return r;
  }

  @override
  Future<dynamic> login({required String phone, required String password}) =>
      _answer('/auth/login', {'phone': phone, 'password': password});

  @override
  Future<dynamic> loginTwoFactor({required String verificationId, required String code}) =>
      _answer('/auth/login/2fa', {'verification_id': verificationId, 'code': code});

  @override
  Future<dynamic> registerStart(Map<String, dynamic> body) => _answer('/auth/register/start', body);

  @override
  Future<dynamic> registerVerify({required String verificationId, required String code}) =>
      _answer('/auth/register/verify', {'verification_id': verificationId, 'code': code});

  @override
  Future<dynamic> forgotPassword({required String phone}) => _answer('/auth/password/forgot', {'phone': phone});

  @override
  Future<dynamic> verifyResetCode({required String verificationId, required String code}) =>
      _answer('/auth/password/verify', {'verification_id': verificationId, 'code': code});

  @override
  Future<dynamic> resetPassword({
    required String verificationId,
    required String code,
    required String password,
    String? resetToken,
  }) => _answer('/auth/password/reset', {
    'verification_id': verificationId,
    'code': code,
    'password': password,
    'reset_token': ?resetToken,
  });
}

void main() {
  late _FakeAuthApi api;
  late AuthRepository repo;

  setUp(() {
    api = _FakeAuthApi();
    repo = AuthRepository(api);
  });

  test('login 428 becomes a challenge read from detail', () async {
    api.reply = ApiError.fromResponse(428, {
      'detail': {
        'code': 'two_factor_required',
        'method': 'sms',
        'verification_id': 'uuid',
        'phone': '+998901234567',
        'expires_at': '2026-11-09T12:00:00+00:00',
        'message': 'Enter the 6-digit verification code',
      },
    });
    final r = await repo.login(phone: '+998901234567', password: 'pw');
    expect(r, isA<LoginChallenged>());
    expect((r as LoginChallenged).challenge.verificationId, 'uuid');
    expect(api.sent['/auth/login'], {'phone': '+998901234567', 'password': 'pw'});
  });

  test('login wrong credentials surface as ApiError', () async {
    api.reply = ApiError.fromResponse(401, {'detail': "Phone yoki password noto'g'ri"});
    expect(() => repo.login(phone: '+998901234567', password: 'pw'), throwsA(isA<ApiError>()));
  });

  test('2FA answer without a token is rejected', () async {
    api.reply = {'detail': 'ok'};
    expect(() => repo.loginTwoFactor(verificationId: 'v', code: '123456'), throwsA(isA<MissingTokenException>()));
  });

  test('register verify 428 means sign in through login', () async {
    api.reply = ApiError.fromResponse(428, {'detail': "Ikki bosqichli tasdiqlash bilan kiring"});
    final r = await repo.registerVerify(verificationId: 'v', code: '123456');
    expect(r, isA<RegisterLoginRequired>());
    expect((r as RegisterLoginRequired).message, 'Ikki bosqichli tasdiqlash bilan kiring');
  });

  test('forgot password: legacy 404 looks like a sent code', () async {
    api.reply = ApiError.fromResponse(404, {'detail': 'User topilmadi'});
    expect(await repo.forgotPassword(phone: '+998901234567'), isNull);
    api.reply = {'verification_id': 'r1', 'expires_in': 120, 'delivery_method': 'telegram_bot'};
    final c = await repo.forgotPassword(phone: '+998901234567');
    expect(c?.verificationId, 'r1');
  });

  group('password verify and token reset (2026-11-23)', () {
    test('verify reads valid, reset_token and expires_at; the token is not printed', () async {
      api.reply = {'valid': true, 'reset_token': 'rt-secret', 'expires_at': '2026-11-23T10:10:00Z'};
      final c = await repo.verifyResetCode(verificationId: 'v1', code: '123456');
      expect(c.usable, isTrue);
      expect(c.resetToken, 'rt-secret');
      expect(c.expiresAt, DateTime.utc(2026, 11, 23, 10, 10));
      expect('$c', isNot(contains('rt-secret')));
      expect(api.sent['/auth/password/verify'], {'verification_id': 'v1', 'code': '123456'});
    });

    test('the real API sends reset_token instead of the code (and the code without a token)', () async {
      final client = _RecordingClient();
      final real = AuthApi(client);
      void sent(String path, Map<String, dynamic> body) {
        expect(client.last?.$1, 'POST');
        expect(client.last?.$2, path);
        expect(client.last?.$3, body);
      }

      await real.resetPassword(verificationId: 'v1', code: '123456', password: 'pw-12345', resetToken: 'rt');
      sent('/auth/password/reset', {'verification_id': 'v1', 'reset_token': 'rt', 'password': 'pw-12345'});
      await real.resetPassword(verificationId: 'v1', code: '123456', password: 'pw-12345');
      sent('/auth/password/reset', {'verification_id': 'v1', 'code': '123456', 'password': 'pw-12345'});
      await real.verifyResetCode(verificationId: 'v1', code: '123456');
      sent('/auth/password/verify', {'verification_id': 'v1', 'code': '123456'});
      expect(client.authorized, everyElement(isFalse));
    });
  });
}

/// Tarmoqqa chiqmaydigan mijoz: so'nggi so'rovni yozib oladi.
class _RecordingClient extends ApiClient {
  _RecordingClient() : super(tokens: SecureStore());

  (String, String, Object?)? last;
  final authorized = <bool>[];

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
    last = (method, path, body);
    this.authorized.add(authorized);
    return const {'ok': true};
  }
}
