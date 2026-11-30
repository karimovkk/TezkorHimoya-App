import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/regions/region_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_notice_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/register_controller.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';

import 'auth_fakes.dart';

void main() {
  late FakeAuthRepository repo;
  late FakeSession session;
  late Prefs prefs;
  late ProviderContainer container;

  const request = RegisterRequest(
    role: RegisterRole.advocate,
    firstName: 'Aziz',
    lastName: 'Karimov',
    region: 'tashkent',
    phone: '+998901234567',
    password: 'secret-pass',
    channel: OtpChannel.telegramBot,
  );
  final consents = [
    ConsentDoc.fromJson({'id': 'doc-offer', 'slug': 'user_offer', 'version': '1.0', 'title': 'Oferta'}),
    ConsentDoc.fromJson({'id': 'doc-org', 'slug': 'organization_agreement', 'version': '2.1', 'title': 'Shartnoma'}),
  ];

  RegisterController ctrl() => container.read(registerControllerProvider.notifier);
  RegisterState state() => container.read(registerControllerProvider);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
    repo = FakeAuthRepository();
    session = FakeSession();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(() => session),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
    container.listen(registerControllerProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  test('start issues a code; the same details reuse the live code', () async {
    repo.starts.add(challenge('v1', method: 'telegram_bot'));
    expect(await ctrl().start(request, consents: consents), isNull);
    expect(state().challenge?.verificationId, 'v1');
    expect(state().sentVia, OtpChannel.telegramBot);
    expect(state().phone, '+998901234567');
    expect(await ctrl().start(request, consents: consents), isNull);
    expect(repo.calls, ['start +998901234567 telegram_bot']);
    // Kanal o'zgarsa — yangi kod.
    repo.starts.add(challenge('v2'));
    await ctrl().start(request.withChannel(OtpChannel.sms), consents: consents);
    expect(state().challenge?.verificationId, 'v2');
  });

  test('start errors: 409 phone exists, 503 names the channel, 429 waits', () async {
    repo.starts.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
    expect((await ctrl().start(request, consents: consents))?.kind, AuthFeedbackKind.phoneExists);

    repo.starts.add(ApiError.fromResponse(503, {'detail': 'provider down'}));
    final down = await ctrl().start(request, consents: consents);
    expect(down?.kind, AuthFeedbackKind.channelUnavailable);
    expect(down?.channel, OtpChannel.telegramBot);

    repo.starts.add(ApiError.fromResponse(429, {'detail': 'Qayta yuborish uchun kuting', 'retry_after': 40}));
    final wait = await ctrl().start(request, consents: consents);
    expect(wait?.kind, AuthFeedbackKind.rateLimited);
    expect(state().startWaitLeft(DateTime.now()), inInclusiveRange(39, 40));
    expect(await ctrl().start(request, consents: consents), isNull);
    expect(repo.calls.length, 3);
  });

  test('verify with tokens queues the consents before signing in', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(RegisterSignedIn(tokens('t-new')));
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.home);
    expect(prefs.pendingConsents, ['doc-offer|1.0', 'doc-org|2.1']);
    // Sessiya ekran yakun animatsiyasini ko'rsatgandan keyin ochiladi.
    expect(session.signIns, isEmpty);
    expect(await ctrl().completeSignIn(), isTrue);
    expect(session.signIns, ['t-new']);
    // Tokenlar bir martalik.
    expect(await ctrl().completeSignIn(), isFalse);
    expect(session.signIns, hasLength(1));
  });

  test('completeSignIn failure: account exists, back to login with a notice', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(RegisterSignedIn(tokens('t-new')));
    expect((await ctrl().verify('123456')).next, RegisterNext.home);
    session.signInError = ApiError.network();
    expect(await ctrl().completeSignIn(), isFalse);
    expect(container.read(authNoticeProvider)?.kind, AuthNoticeKind.accountCreated);
  });

  test('verify → 2FA role: back to login with a notice, consents kept for the first login', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(const RegisterLoginRequired(message: ''));
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.login);
    expect(container.read(authNoticeProvider)?.kind, AuthNoticeKind.loginRequired);
    expect(session.signIns, isEmpty);
    expect(prefs.pendingConsents.length, 2);
    // Egasi xotirada emas, Prefs'da: ilova qayta ochilsa ham faqat shu raqamga yuboriladi.
    expect(prefs.pendingConsentsOwner, '901234567');
    expect(prefs.pendingConsentsSavedAt, isNotNull);
  });

  test('verify → legacy pending answer', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: const []);
    repo.verifies.add(const RegisterPending(requestId: 'r1', status: 'pending', role: 'advokat', message: 'Yuborildi'));
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.pending);
    final notice = container.read(authNoticeProvider);
    expect(notice?.kind, AuthNoticeKind.pending);
    expect(notice?.message, 'Yuborildi');
    expect(prefs.pendingConsents, isEmpty);
  });

  test('verify errors: wrong code, expiry, lock', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);

    repo.verifies.add(ApiError.fromResponse(400, {'detail': "Tasdiqlash kodi noto'g'ri"}));
    final wrong = await ctrl().verify('111111');
    expect(wrong.next, RegisterNext.stay);
    expect(wrong.feedback?.kind, AuthFeedbackKind.wrongCode);

    repo.verifies.add(ApiError.fromResponse(429, {'detail': "Kod 3 marta noto'g'ri kiritildi", 'retry_after': 900}));
    final locked = await ctrl().verify('222222');
    expect(locked.feedback?.kind, AuthFeedbackKind.rateLimited);
    expect(state().locked, isTrue);
    expect(state().clock.blockedIn(DateTime.now()), inInclusiveRange(899, 900));
  });

  test('resend waits for the 60 s cooldown after a new code', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    expect(await ctrl().resend(), isNull); // 60 s kutish
    expect(repo.calls.length, 1);
  });

  test('prepare keeps the form; startVia asks for the code on the chosen channel', () async {
    // Forma to'ldirilmagan: kod so'ralmaydi.
    expect(ctrl().draft, isNull);
    expect((await ctrl().startVia(OtpChannel.sms))?.kind, AuthFeedbackKind.startFailed);
    expect(repo.calls, isEmpty);

    // "Davom etish" faqat saqlaydi — so'rov yo'q.
    ctrl().prepare(request, consents: consents);
    expect(ctrl().draft?.phone, '+998901234567');
    expect(repo.calls, isEmpty);

    // 2-qadam: tanlangan kanal so'rovga yoziladi.
    repo.starts.add(challenge('v1'));
    expect(await ctrl().startVia(OtpChannel.sms), isNull);
    expect(repo.calls, ['start +998901234567 sms']);
    expect(ctrl().requestedChannel, OtpChannel.sms);
    // Shu kanal bilan yana — amal qilayotgan kod qayta ishlatiladi.
    expect(await ctrl().startVia(OtpChannel.sms), isNull);
    expect(repo.calls, hasLength(1));

    // Formadagi hujjatlar kod tasdiqlangach navbatga yoziladi.
    repo.verifies.add(RegisterSignedIn(tokens('t-new')));
    expect((await ctrl().verify('123456')).next, RegisterNext.home);
    expect(prefs.pendingConsents, ['doc-offer|1.0', 'doc-org|2.1']);
  });

  test('the queued consents follow the live code, not a failed request for other details', () async {
    const client = RegisterRequest(
      role: RegisterRole.client,
      firstName: 'Aziz',
      lastName: 'Karimov',
      region: 'tashkent',
      phone: '+998901234567',
      password: 'secret-pass',
      channel: OtpChannel.telegramGateway,
    );
    const advocate = RegisterRequest(
      role: RegisterRole.advocate,
      firstName: 'Aziz',
      lastName: 'Karimov',
      region: 'tashkent',
      phone: '+998901234568',
      password: 'secret-pass',
      channel: OtpChannel.telegramGateway,
    );
    final clientDocs = [consents.first];

    // 1) Mijoz: kod berildi.
    ctrl().prepare(client, consents: clientDocs);
    repo.starts.add(challenge('v1'));
    expect(await ctrl().startVia(OtpChannel.telegramGateway), isNull);

    // 2) Boshqa raqam, advokat: 409 — mijoz kodi va uning hujjatlari o'zgarmaydi.
    ctrl().prepare(advocate, consents: consents);
    repo.starts.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
    expect((await ctrl().startVia(OtpChannel.telegramGateway))?.kind, AuthFeedbackKind.phoneExists);

    // 3) Amal qilayotgan kod hamon mijoz ma'lumotlariniki (forma qayta tasdiqlanmasa ham).
    expect(ctrl().hasLiveCodeFor(client, DateTime.now()), isTrue);

    // 4) Tasdiqlanganda faqat mijoz hujjatlari navbatga yoziladi.
    repo.verifies.add(RegisterSignedIn(tokens('t-new')));
    expect((await ctrl().verify('123456')).next, RegisterNext.home);
    expect(repo.startRoles, ['client', 'advokat']);
    expect(prefs.pendingConsents, ['doc-offer|1.0']);
  });

  test('confirming the form again with the same details hands its consents to the live code', () async {
    ctrl().prepare(request, consents: consents);
    repo.starts.add(challenge('v1'));
    await ctrl().startVia(OtpChannel.telegramBot);
    // Xuddi shu ma'lumotlar (hujjatlar ro'yxati yangilangan): kod o'sha, hujjatlar — oxirgi forma.
    ctrl().prepare(request, consents: [consents.first]);
    expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isTrue);
    repo.verifies.add(RegisterSignedIn(tokens('t-new')));
    await ctrl().verify('123456');
    expect(repo.calls.where((c) => c.startsWith('start')), hasLength(1));
    expect(prefs.pendingConsents, ['doc-offer|1.0']);
  });

  group('hasLiveCodeFor', () {
    test('false before a code; true for the same details on any channel', () async {
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isFalse);
      repo.starts.add(challenge('v1'));
      await ctrl().start(request, consents: consents);
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isTrue);
      expect(ctrl().hasLiveCodeFor(request.withChannel(OtpChannel.sms), DateTime.now()), isTrue);
    });

    test('false once the role, phone, name or password changes', () async {
      repo.starts.add(challenge('v1'));
      await ctrl().start(request, consents: consents);
      final now = DateTime.now();
      RegisterRequest copy({RegisterRole? role, String? phone, String? firstName, String? password}) => RegisterRequest(
        role: role ?? request.role,
        firstName: firstName ?? request.firstName,
        lastName: request.lastName,
        region: request.region,
        phone: phone ?? request.phone,
        password: password ?? request.password,
        channel: request.channel,
      );
      expect(ctrl().hasLiveCodeFor(copy(role: RegisterRole.lawyer), now), isFalse);
      expect(ctrl().hasLiveCodeFor(copy(phone: '+998901234568'), now), isFalse);
      expect(ctrl().hasLiveCodeFor(copy(firstName: 'Bobur'), now), isFalse);
      expect(ctrl().hasLiveCodeFor(copy(password: 'other-pass'), now), isFalse);
    });

    test('false after an expired code (410) and after a successful verify', () async {
      repo.starts.add(challenge('v1'));
      await ctrl().start(request, consents: consents);
      repo.verifies.add(ApiError.fromResponse(410, {'detail': 'Kod muddati tugagan'}));
      await ctrl().verify('123456');
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isFalse);

      repo.starts.add(challenge('v2'));
      await ctrl().start(request.withChannel(OtpChannel.sms), consents: consents);
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isTrue);
      repo.verifies.add(RegisterSignedIn(tokens('t-new')));
      await ctrl().verify('123456');
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isFalse);
    });

    test('true while the code is locked (the code step shows the lock)', () async {
      repo.starts.add(challenge('v1'));
      await ctrl().start(request, consents: consents);
      repo.verifies.add(ApiError.fromResponse(429, {'detail': "Kod 3 marta noto'g'ri kiritildi", 'retry_after': 900}));
      await ctrl().verify('111111');
      expect(state().locked, isTrue);
      expect(ctrl().hasLiveCodeFor(request, DateTime.now()), isTrue);
    });
  });

  group('startWaitFor', () {
    test('0 before any code; after a code only a different channel or different details wait', () async {
      ctrl().prepare(request, consents: consents);
      expect(ctrl().startWaitFor(OtpChannel.sms, DateTime.now()), 0);
      repo.starts.add(challenge('v1'));
      await ctrl().startVia(request.channel);
      final now = DateTime.now();
      // Shu ma'lumot va kanal — amal qilayotgan kod qayta ishlatiladi.
      expect(ctrl().startWaitFor(request.channel, now), 0);
      // Boshqa kanal — yangi kod 60 soniyadan keyin.
      expect(ctrl().startWaitFor(OtpChannel.sms, now), greaterThan(0));
      // Shu raqamda boshqa rol — ham kutadi.
      ctrl().prepare(
        RegisterRequest(
          role: RegisterRole.lawyer,
          firstName: request.firstName,
          lastName: request.lastName,
          region: request.region,
          phone: request.phone,
          password: request.password,
          channel: request.channel,
        ),
        consents: consents,
      );
      expect(ctrl().startWaitFor(request.channel, now), greaterThan(0));
      // Boshqa raqam — kutishsiz.
      ctrl().prepare(
        RegisterRequest(
          role: request.role,
          firstName: request.firstName,
          lastName: request.lastName,
          region: request.region,
          phone: '+998901234568',
          password: request.password,
          channel: request.channel,
        ),
        consents: consents,
      );
      expect(ctrl().startWaitFor(OtpChannel.sms, now), 0);
    });

    test('a 429 on start makes every channel wait', () async {
      ctrl().prepare(request, consents: consents);
      repo.starts.add(ApiError.fromResponse(429, {'detail': 'Kuting', 'retry_after': 30}));
      await ctrl().startVia(OtpChannel.sms);
      final now = DateTime.now();
      for (final c in OtpChannel.values) {
        expect(ctrl().startWaitFor(c, now), greaterThanOrEqualTo(29), reason: c.wire);
      }
    });
  });

  test('verify outcome: 428 → login with "created"', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(const RegisterLoginRequired(message: ''));
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.login);
    expect(out.created, isTrue);
  });

  test('verify outcome: 409 (phone taken) → login, account not created', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.login);
    expect(out.created, isFalse);
    expect(container.read(authNoticeProvider)?.kind, AuthNoticeKind.phoneExists);
  });

  test('verify 422 region_invalid → back to the form, not "wrong code"; the OTP stays', () async {
    repo.starts.add(challenge('v1'));
    await ctrl().start(request, consents: consents);
    repo.verifies.add(
      ApiError.fromResponse(422, {
        'detail': {'code': 'region_invalid', 'message': "Hudud noto'g'ri"},
      }),
    );
    final out = await ctrl().verify('123456');
    expect(out.next, RegisterNext.stay);
    expect(out.formInvalid, isTrue);
    expect(out.feedback?.kind, AuthFeedbackKind.validation);
    expect(out.feedback?.clearCode, isFalse, reason: 'the typed OTP is not wiped');
    expect(isRegionInvalid(out.feedback?.error), isTrue);
    expect(state().verifying, isFalse);
    expect(state().locked, isFalse);
    expect(state().challenge?.verificationId, 'v1', reason: 'the challenge is kept');
    // Oddiy xatolar bu belgini olmaydi.
    repo.verifies.add(ApiError.fromResponse(400, {'detail': "Tasdiqlash kodi noto'g'ri"}));
    final wrong = await ctrl().verify('111111');
    expect(wrong.formInvalid, isFalse);
    expect(wrong.feedback?.kind, AuthFeedbackKind.wrongCode);
  });
}
