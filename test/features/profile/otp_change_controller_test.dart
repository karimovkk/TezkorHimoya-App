import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/otp_change_controller.dart';

import 'fake_api.dart';

void main() {
  Object? verifyReply = const <String, dynamic>{};
  Object? startReply = const <String, dynamic>{};
  late ProviderContainer c;

  setUp(() {
    verifyReply = const <String, dynamic>{};
    startReply = {'verification_id': 'v1', 'phone': '+998901234567', 'delivery_method': 'sms'};
    final api = FakeApi((method, path, body) {
      final reply = path.endsWith('/change/start') ? startReply : verifyReply;
      if (reply is ApiError) throw reply;
      return reply;
    });
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api)))],
    );
    c.listen(otpChangeProvider, (_, _) {});
  });

  tearDown(() => c.dispose());

  OtpChangeController ctrl() => c.read(otpChangeProvider.notifier);
  OtpChangeState st() => c.read(otpChangeProvider);

  test('send opens the code panel with the newest id and timers', () async {
    ctrl().choose(OtpDeliveryMethod.sms);
    final r = await ctrl().send(OtpDeliveryMethod.sms, language: 'uz_latn');
    expect(r, isA<FlowDone>());
    expect(st().pending, OtpDeliveryMethod.sms);
    expect(st().verificationId, 'v1');
    expect(st().phone, '+998901234567');
    expect(st().expiresAt!.isAfter(DateTime.now()), isTrue);
    expect(st().resendWaitAt(DateTime.now()), isTrue, reason: '60 s resend cooldown');
    expect(st().pick, OtpDeliveryMethod.sms);
  });

  test('503 on send names the channel and never switches silently', () async {
    startReply = ApiError(503);
    final r = await ctrl().send(OtpDeliveryMethod.telegramGateway, language: 'ru');
    expect(r, isA<FlowQuiet>());
    expect(st().isOpen, isFalse);
    expect(st().cardIssue!.kind, CodeIssueKind.channelDown);
    expect(st().cardIssue!.method, OtpDeliveryMethod.telegramGateway);
  });

  test('429 on send sets a cooldown', () async {
    startReply = ApiError(429, retryAfter: 30);
    await ctrl().send(OtpDeliveryMethod.sms, language: 'en');
    expect(st().cardIssue!.kind, CodeIssueKind.rateLimited);
    expect(st().resendWaitAt(DateTime.now()), isTrue);
  });

  test('verify: 400 wrong, 404 used → new code needed, 429 blocks, expired message', () async {
    await ctrl().send(OtpDeliveryMethod.sms, language: 'uz_latn');

    verifyReply = ApiError(400, message: "Kod noto'g'ri");
    await ctrl().verify('123456');
    expect(st().codeIssue!.kind, CodeIssueKind.incorrect);
    expect(st().wrongCount, 1);

    verifyReply = ApiError(400, message: 'Tasdiqlash kodi muddati tugagan');
    await ctrl().verify('123456');
    expect(st().expiredAt(DateTime.now()), isTrue);
    expect(st().needsNewCodeAt(DateTime.now()), isTrue);
  });

  test('verify: 404 marks the id as used', () async {
    await ctrl().send(OtpDeliveryMethod.sms, language: 'uz_latn');
    verifyReply = ApiError(404);
    await ctrl().verify('123456');
    expect(st().dead, isTrue);
    expect(st().codeIssue!.kind, CodeIssueKind.notFound);
    // Ishlatilgan ID bilan qayta tasdiqlanmaydi.
    expect(await ctrl().verify('123456'), isA<FlowQuiet>());
  });

  test('verify: 429 blocks further attempts', () async {
    await ctrl().send(OtpDeliveryMethod.sms, language: 'uz_latn');
    verifyReply = ApiError(429, retryAfter: 900);
    await ctrl().verify('123456');
    expect(st().blockedAt(DateTime.now()), isTrue);
    expect(st().codeIssue!.kind, CodeIssueKind.rateLimited);
  });

  test('verify success drops the id and shows done; malformed codes are ignored', () async {
    await ctrl().send(OtpDeliveryMethod.sms, language: 'uz_latn');
    expect(await ctrl().verify('12345'), isA<FlowQuiet>());
    final r = await ctrl().verify('123456');
    expect(r, isA<FlowDone>());
    expect(st().done, OtpDeliveryMethod.sms);
    expect(st().verificationId, '');
    ctrl().close();
    expect(st().isOpen, isFalse);
    expect(st().pick, isNull, reason: 'selection follows the re-read settings');
  });

  test('otp language mapping', () {
    expect(otpLanguageOf('ru'), 'ru');
    expect(otpLanguageOf('en'), 'en');
    expect(otpLanguageOf('uz'), 'uz_latn');
  });
}
