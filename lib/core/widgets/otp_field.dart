import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import '../platform/android_autofill.dart';
import '../platform/sms_code_retriever.dart';

/// 6 xonali OTP kod maydoni (pinput).
///
/// Kataklar mavjud kenglikka teng taqsimlanadi: chetlari forma maydonlari
/// va tugmalar bilan bir chiziqda turadi (eng kattasi 56 px). Burchagi va
/// chegarasi forma maydonlari bilan bir xil; faol katak ko'k va qalinroq.
///
/// Android'da SMS'dagi kod o'zi yoziladi (foydalanuvchi tizim oynasida
/// ruxsat beradi — `SmsCodeRetriever`), iOS'da klaviatura ustida taklif
/// qilinadi (`AutofillHints.oneTimeCode`).
///
/// XAVFSIZLIK: kod hech qayerda saqlanmaydi va log qilinmaydi.
class OtpField extends StatelessWidget {
  const OtpField({
    super.key,
    required this.controller,
    this.onCompleted,
    this.enabled = true,
    this.autofocus = true,
    this.hasError = false,
    this.length = 6,
    this.smsAutofill = true,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;
  final bool enabled;
  final bool autofocus;
  final bool hasError;
  final int length;

  /// Android: SMS'dagi kodni o'qish. Kod SMS'da kelmaydigan joyda
  /// (autentifikator ilovasi) — `false`.
  final bool smsAutofill;

  static const _gap = 10.0;
  static const _maxBox = 56.0;
  static const _minBox = 36.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = dark ? cs.surfaceContainerLow : cs.surface;
    return LayoutBuilder(
      builder: (context, constraints) {
        final natural = _maxBox * length + _gap * (length - 1);
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : natural;
        final box = ((width - _gap * (length - 1)) / length).clamp(_minBox, _maxBox);
        PinTheme pin(Color border, {double stroke = 1}) => PinTheme(
          width: box,
          height: box + 6,
          textStyle: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface),
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border, width: stroke),
            borderRadius: BorderRadius.circular(14),
          ),
        );
        return Pinput(
          length: length,
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          onCompleted: onCompleted,
          forceErrorState: hasError,
          autofillHints: const [AutofillHints.oneTimeCode],
          // pinput birinchisini oladi (initState) va o'zi yopadi (dispose).
          smsRetriever: smsAutofill && AndroidAutofill.instance.supported ? SmsCodeRetriever(length: length) : null,
          mainAxisAlignment: MainAxisAlignment.center,
          separatorBuilder: (_) => const SizedBox(width: _gap),
          defaultPinTheme: pin(cs.outline),
          focusedPinTheme: pin(cs.primary, stroke: 2),
          submittedPinTheme: pin(cs.onSurfaceVariant.withValues(alpha: 0.6)),
          errorPinTheme: pin(cs.error, stroke: 1.6),
          disabledPinTheme: pin(cs.outlineVariant),
        );
      },
    );
  }
}
