// Android emulyatori/telefonida haqiqiy smart_auth bilan tekshiruv: SMS'dagi
// kod (SMS User Consent API) va SIM raqami taklifi (Phone Number Hint).
// Tarmoq yo'q — faqat ikki maydon.
//
//   flutter test integration_test/android_autofill_tour_test.dart -d emulator-5554
//
// "AUTOFILL_SMS_READY" chiqqach hostdan:
//   adb emu sms send 5551234 "Tezkor Himoya: tasdiqlash kodi 482915"
// va tizim oynasida "Allow". "AUTOFILL_HINT_OPEN" chiqqach SIM oynasini
// yoping ("orqaga") — maydon bo'sh va fokusda qolishi kerak.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/platform/android_autofill.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';

import '../test/helpers/app_harness.dart';

/// Haqiqiy [AndroidAutofill] ustidan kuzatuvchi (natijalar sonini sanaydi).
class _Watch extends AndroidAutofill {
  _Watch(this.real);

  final AndroidAutofill real;
  int hintsDone = 0;
  String? lastHint;

  @override
  bool get supported => real.supported;

  @override
  Future<String?> phoneHint() async {
    final r = await real.phoneHint();
    lastHint = r;
    hintsDone++;
    return r;
  }

  @override
  Future<SmsWait> waitSms() => real.waitSms();

  @override
  Future<void> stopSms() => real.stopSms();
}

Future<void> _waitUntil(WidgetTester tester, bool Function() done, Duration limit) async {
  final end = DateTime.now().add(limit);
  while (!done() && DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SMS code fills itself after consent, then the SIM hint opens and closes cleanly', (tester) async {
    final watch = _Watch(AndroidAutofill.instance);
    AndroidAutofill.instance = watch;
    expect(watch.supported, isTrue, reason: 'Android device expected');

    final phone = TextEditingController();
    final code = TextEditingController();
    String? completed;
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  PhoneField(controller: phone, textInputAction: TextInputAction.next),
                  const SizedBox(height: 24),
                  OtpField(controller: code, autofocus: false, onCompleted: (v) => completed = v),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    debugPrint('AUTOFILL_SMS_READY');
    await _waitUntil(tester, () => completed != null, const Duration(seconds: 150));
    expect(code.text, '482915');
    expect(completed, '482915');
    debugPrint('AUTOFILL_SMS_OK');

    await tester.tap(find.byType(PhoneField));
    await tester.pump();
    debugPrint('AUTOFILL_HINT_OPEN');
    await _waitUntil(tester, () => watch.hintsDone > 0, const Duration(seconds: 150));
    expect(watch.hintsDone, 1);
    debugPrint('AUTOFILL_HINT_RESULT ${watch.lastHint == null ? 'none' : 'uz-number'}');
    await tester.pump(const Duration(milliseconds: 500));
    if (watch.lastHint == null) {
      expect(phone.text, isEmpty);
    } else {
      expect(phone.text.replaceAll(' ', ''), watch.lastHint);
    }
    debugPrint('AUTOFILL_DONE');
  });
}
