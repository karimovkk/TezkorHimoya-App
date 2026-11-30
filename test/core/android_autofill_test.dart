import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/platform/android_autofill.dart';
import 'package:tezkor_himoya_app/core/platform/sms_code_retriever.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';

import '../helpers/app_harness.dart';

/// smart_auth 4.0 kabi: yangi kutish eskisini, to'xtatish kutayotganini
/// bekor qilib tugatadi.
class _FakeAutofill extends AndroidAutofill {
  _FakeAutofill({this.hint});

  String? hint;
  int hintCalls = 0;
  int stopCalls = 0;
  final waits = <Completer<SmsWait>>[];

  Completer<SmsWait> get last => waits.last;

  @override
  bool get supported => true;

  @override
  Future<String?> phoneHint() async {
    hintCalls++;
    // Haqiqiysi kabi: faqat O'zbekiston raqami, 9 ta raqam.
    return simPhoneDigits(hint);
  }

  @override
  Future<SmsWait> waitSms() {
    _cancelPending();
    final c = Completer<SmsWait>();
    waits.add(c);
    return c.future;
  }

  @override
  Future<void> stopSms() async {
    stopCalls++;
    _cancelPending();
  }

  void _cancelPending() {
    for (final c in waits) {
      if (!c.isCompleted) c.complete(const SmsWait.canceled());
    }
  }
}

/// Android'da kirish/ro'yxatdan o'tishni tezlashtirish (2026-11-20):
/// SIM raqami taklifi va SMS'dagi kodni o'qish.
void main() {
  group('helpers', () {
    test('SIM number: only Uzbek numbers become the 9 field digits', () {
      expect(simPhoneDigits('+998901234567'), '901234567');
      expect(simPhoneDigits('+998 (90) 123-45-67'), '901234567');
      expect(simPhoneDigits('998901234567'), '901234567');
      expect(simPhoneDigits('+79161234567'), isNull);
      expect(simPhoneDigits('+99890123456'), isNull);
      expect(simPhoneDigits(''), isNull);
      expect(simPhoneDigits(null), isNull);
    });

    test('SMS code: exactly 6 digits, never part of a longer number', () {
      expect(smsCodeIn('Tezkor Himoya: tasdiqlash kodi 482915. Kodni hech kimga bermang.', 6), '482915');
      expect(smsCodeIn('Код подтверждения: 048291', 6), '048291');
      expect(smsCodeIn('Karta 8600123412341234 dan 1234567 so\'m', 6), isNull);
      expect(smsCodeIn('Kod: 12 34 56', 6), isNull);
      expect(smsCodeIn('Kod 123456, eski kod 654321', 6), '123456');
      expect(smsCodeIn('Kod 4829', 4), '4829');
    });
  });

  group('SmsCodeRetriever', () {
    late _FakeAutofill fake;
    late DateTime now;

    SmsCodeRetriever retriever() => SmsCodeRetriever(source: fake, now: () => now);

    setUp(() {
      fake = _FakeAutofill();
      now = DateTime(2026, 11, 20, 12);
      SmsCodeRetriever.debugReset();
    });

    test('returns the code and keeps listening for a resent one', () async {
      final r = retriever();
      final code = r.getSmsCode();
      now = now.add(const Duration(seconds: 20));
      fake.last.complete(const SmsWait.message('Tezkor Himoya: kod 482915'));
      expect(await code, '482915');
      expect(r.listenForMultipleSms, isTrue);
    });

    test('an SMS without a code is skipped, listening goes on', () async {
      final r = retriever();
      final code = r.getSmsCode();
      now = now.add(const Duration(seconds: 20));
      fake.last.complete(const SmsWait.message('Bank: hisobingizga 120 000 so\'m tushdi'));
      expect(await code, isNull);
      expect(r.listenForMultipleSms, isTrue);
    });

    test('user said "deny" (some other SMS) — keeps listening', () async {
      final r = retriever();
      final code = r.getSmsCode();
      now = now.add(const Duration(seconds: 15));
      fake.last.complete(const SmsWait.canceled());
      expect(await code, isNull);
      expect(r.listenForMultipleSms, isTrue);
    });

    test('the 5 minute wait ran out — keeps listening', () async {
      final r = retriever();
      final code = r.getSmsCode();
      now = now.add(const Duration(minutes: 5));
      fake.last.complete(const SmsWait.failed());
      expect(await code, isNull);
      expect(r.listenForMultipleSms, isTrue);
    });

    test('a wait that ends at once without a code (no Play services) stops — no busy loop', () async {
      final r = retriever();
      final code = r.getSmsCode();
      now = now.add(const Duration(milliseconds: 300));
      fake.last.complete(const SmsWait.failed());
      expect(await code, isNull);
      expect(r.listenForMultipleSms, isFalse);

      final r2 = retriever();
      final code2 = r2.getSmsCode();
      fake.last.complete(const SmsWait.canceled());
      expect(await code2, isNull);
      expect(r2.listenForMultipleSms, isFalse);
    });

    test('two code fields: the newer one takes over, the older stops (no cancel ping-pong)', () async {
      final a = retriever();
      final codeA = a.getSmsCode();
      now = now.add(const Duration(seconds: 10));
      final b = retriever();
      final codeB = b.getSmsCode();
      expect(await codeA, isNull);
      expect(a.listenForMultipleSms, isFalse);
      expect(b.listenForMultipleSms, isTrue);
      // Disposing the old one must not cancel the new one's wait.
      await a.dispose();
      expect(fake.stopCalls, 0);
      fake.last.complete(const SmsWait.message('kod 111222'));
      expect(await codeB, '111222');
    });

    test('dispose stops listening and ends the pending wait; a late code is dropped', () async {
      final r = retriever();
      final code = r.getSmsCode();
      await r.dispose();
      expect(fake.stopCalls, 1);
      expect(await code, isNull);
      expect(r.listenForMultipleSms, isFalse);
      expect(await r.getSmsCode(), isNull);
      expect(fake.waits, hasLength(1));
    });
  });

  group('widgets', () {
    late _FakeAutofill fake;
    late AndroidAutofill original;

    setUp(() {
      original = AndroidAutofill.instance;
      fake = _FakeAutofill(hint: '+998901234567');
      AndroidAutofill.instance = fake;
      SmsCodeRetriever.debugReset();
    });

    tearDown(() => AndroidAutofill.instance = original);

    Widget form(TextEditingController phone, {bool simHint = true}) => appHarness(
      Scaffold(
        body: Column(
          children: [
            PhoneField(controller: phone, textInputAction: TextInputAction.next, simHint: simHint),
            const TextField(key: Key('password')),
          ],
        ),
      ),
    );

    bool focused(WidgetTester tester, Finder field) =>
        tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText))).focusNode.hasFocus;

    testWidgets('first tap offers the SIM number: the field fills and focus moves on', (tester) async {
      final phone = TextEditingController();
      await tester.pumpWidget(form(phone));
      await tester.tap(find.byType(PhoneField));
      await tester.pumpAndSettle();
      expect(fake.hintCalls, 1);
      expect(phone.text, '90 123 45 67');
      expect(focused(tester, find.byKey(const Key('password'))), isTrue);

      // Once per page: cleared and tapped again — no second offer.
      phone.clear();
      await tester.tap(find.byType(PhoneField));
      await tester.pumpAndSettle();
      expect(fake.hintCalls, 1);
      expect(phone.text, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no offer when the field already has a number or for someone else\'s number', (tester) async {
      final typed = TextEditingController(text: '93 000 00 00');
      await tester.pumpWidget(form(typed));
      await tester.tap(find.byType(PhoneField));
      await tester.pumpAndSettle();
      expect(fake.hintCalls, 0);

      final family = TextEditingController();
      await tester.pumpWidget(form(family, simHint: false));
      await tester.tap(find.byType(PhoneField));
      await tester.pumpAndSettle();
      expect(fake.hintCalls, 0);
      expect(family.text, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a foreign SIM number or a cancel leaves the field empty and focused', (tester) async {
      fake.hint = '+79161234567';
      final phone = TextEditingController();
      await tester.pumpWidget(form(phone));
      await tester.tap(find.byType(PhoneField));
      await tester.pumpAndSettle();
      expect(fake.hintCalls, 1);
      expect(phone.text, isEmpty);
      expect(focused(tester, find.byType(PhoneField)), isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('code field: the allowed SMS fills the code and completes it; closing stops listening', (tester) async {
      final code = TextEditingController();
      final completed = <String>[];
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: OtpField(controller: code, onCompleted: completed.add),
          ),
        ),
      );
      await tester.pump();
      expect(fake.waits, hasLength(1));
      fake.last.complete(const SmsWait.message('Tezkor Himoya: tasdiqlash kodi 482915'));
      await tester.pumpAndSettle();
      expect(code.text, '482915');
      expect(completed, ['482915']);
      // Listening again for a resent code until the field closes.
      expect(fake.waits, hasLength(2));
      expect(fake.last.isCompleted, isFalse);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(fake.stopCalls, 1);
      expect(fake.last.isCompleted, isTrue);
      expect(fake.waits, hasLength(2));
    });

    testWidgets('authenticator-app code field does not listen for SMS', (tester) async {
      await tester.pumpWidget(
        appHarness(Scaffold(body: OtpField(controller: TextEditingController(), smsAutofill: false))),
      );
      await tester.pump();
      expect(fake.waits, isEmpty);
      await tester.pumpWidget(const SizedBox());
      expect(fake.stopCalls, 0);
    });
  });
}
