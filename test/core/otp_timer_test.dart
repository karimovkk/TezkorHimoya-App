import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_status_line.dart';

/// Qayta yuborish taymeri: soniyalar yuqoriga yaxlitlanadi (kod soatlaridagidek
/// "1:00 → 0:59"), ko'rinishi — berilgan [OtpTimer.format] (kirish oqimlarida
/// kod holati qatori va kod oynasi bilan bir xil `m:ss`; standart — `mm:ss`).
void main() {
  Widget host(OtpTimer timer) => MaterialApp(
    home: Scaffold(body: Center(child: timer)),
  );

  OtpTimer timer(DateTime resendAt, {String Function(int)? format}) => format == null
      ? OtpTimer(resendAt: resendAt, onResend: () {}, resendLabel: 'R', waitLabel: (t) => 'W $t')
      : OtpTimer(resendAt: resendAt, onResend: () {}, resendLabel: 'R', waitLabel: (t) => 'W $t', format: format);

  testWidgets('a fresh 60 s wait reads 1:00 (rounded up) in the auth format', (tester) async {
    await tester.pumpWidget(host(timer(DateTime.now().add(const Duration(seconds: 60)), format: otpClockText)));
    expect(find.text('W 1:00'), findsOneWidget);
    expect(find.text('R'), findsNothing);
  });

  testWidgets('the default format stays mm:ss (profile screens)', (tester) async {
    await tester.pumpWidget(host(timer(DateTime.now().add(const Duration(seconds: 60)))));
    expect(find.text('W 01:00'), findsOneWidget);
  });

  testWidgets('the resend button appears only once the wait has fully passed', (tester) async {
    await tester.pumpWidget(host(timer(DateTime.now().add(const Duration(milliseconds: 400)), format: otpClockText)));
    expect(find.text('W 0:01'), findsOneWidget);
    expect(find.text('R'), findsNothing);

    await tester.pumpWidget(
      host(timer(DateTime.now().subtract(const Duration(milliseconds: 1)), format: otpClockText)),
    );
    expect(find.text('R'), findsOneWidget);
  });
}
