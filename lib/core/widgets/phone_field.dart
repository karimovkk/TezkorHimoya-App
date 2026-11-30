import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../platform/android_autofill.dart';
import '../utils/phone_format.dart';
import '../utils/validators.dart';

/// "+998" prefiksli telefon maydoni. Maydonda faqat 9 ta raqam turadi
/// (`90 123 45 67` ko'rinishida). Backendga `normUzPhone(controller.text)`
/// bilan E.164 yuboriladi.
///
/// Yorliq boshqa maydonlardagidek ichida turadi (bosilganda tepaga chiqadi,
/// namuna "90 123 45 67" shunda ko'rinadi). Faqat "+998 │" yonida
/// sig'masa (tor ekran, katta matn, uzun tarjima) — doim tepada, kichrayib;
/// namuna ham joy yetsagina ko'rsatiladi. Xato matni 3 qatorgacha o'raladi.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.label,
    this.errorText,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.simHint = true,
  });

  final TextEditingController controller;
  final String? label;
  final String? errorText;

  /// Matnsiz qizil chegara: xato matni maydon ostidagi alohida xabarda
  /// (masalan, ro'yxatdan o'tishda "bu raqam bilan hisob bor" va "Kirish").
  final bool hasError;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Android: maydon birinchi bosilganda (bo'sh bo'lsa) SIM raqamlari taklif
  /// qilinadi — tanlansa maydon to'ladi va keyingi maydonga o'tiladi
  /// (`AndroidAutofill`). Har sahifada (controller'da) bir marta. Boshqa
  /// birovning raqami yoziladigan joyda (oila a'zosi) — `false`.
  final bool simHint;

  static final _simAsked = Expando<bool>('simHint');

  static const _sample = '90 123 45 67';

  /// "+998 │" atrofidagi bo'shliqlar: chapda 16, raqamdan keyin 12, chiziq 1, undan keyin 12.
  static const _prefixGaps = 16.0 + 12 + 1 + 12;

  /// Yorliq joyidan qolgani: o'ngdagi ichki chekka (16) va chegara oralig'i (2 × 4).
  static const _endGaps = 16.0 + 8;

  Future<void> _offerSimNumber(BuildContext context) async {
    final autofill = AndroidAutofill.instance;
    if (!autofill.supported || !enabled || controller.text.isNotEmpty || _simAsked[controller] == true) return;
    _simAsked[controller] = true;
    final digits = await autofill.phoneHint();
    if (!context.mounted) return;
    if (digits == null || controller.text.isNotEmpty) {
      // Tizim oynasi yopilgach klaviatura qaytadi (maydon hamon fokusda).
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
      return;
    }
    final text = formatUzSubscriber(digits);
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (textInputAction == TextInputAction.next) FocusScope.of(context).nextFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = label ?? l.commonPhone;
    final codeStyle = theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600);
    // Band raqam (matnsiz qizil chegara): eski tekshiruv xatosi ham matnsiz —
    // aks holda `error` va `errorText` birga bo'lib qoladi.
    final silentError = hasError && errorText == null;
    return LayoutBuilder(
      builder: (context, c) {
        final room = _inlineRoom(context, c.maxWidth, codeStyle);
        final fieldStyle = DefaultTextStyle.of(context).style.merge(theme.textTheme.bodyLarge);
        final labelFits = _width(context, text, fieldStyle) <= room;
        final sampleFits = _width(context, _sample, fieldStyle) <= room;
        return TextFormField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          keyboardType: TextInputType.phone,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted,
          onTap: simHint ? () => unawaited(_offerSimNumber(context)) : null,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: [_UzPhoneFormatter()],
          validator: (v) => Validators.uzPhone(l, v),
          errorBuilder: silentError ? (_, _) => const SizedBox.shrink() : null,
          decoration: InputDecoration(
            // Sig'sa — boshqa maydonlardagidek ichida; sig'masa — doim tepada va
            // bir qatorga sig'adigan qilib kichrayadi.
            labelText: labelFits ? text : null,
            label: labelFits
                ? null
                : FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(text)),
            floatingLabelBehavior: labelFits ? null : FloatingLabelBehavior.always,
            hintText: sampleFits ? _sample : null,
            errorText: errorText,
            errorMaxLines: 3,
            error: silentError ? const SizedBox.shrink() : null,
            // "+998 │" — davlat kodi alohida, maydonda faqat 9 ta raqam.
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('+998', style: codeStyle),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 22,
                    child: VerticalDivider(width: 1, thickness: 1, color: theme.colorScheme.outline),
                  ),
                ],
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        );
      },
    );
  }

  /// "+998 │" yonida yorliq (va namuna) uchun qolgan joy.
  static double _inlineRoom(BuildContext context, double width, TextStyle? codeStyle) {
    if (!width.isFinite) return double.infinity;
    final code = _width(context, '+998', DefaultTextStyle.of(context).style.merge(codeStyle));
    return width - _prefixGaps - code - _endGaps;
  }

  /// Bir qatordagi matn eni (joriy matn kattaligi bilan).
  static double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    // Yaxlitlash farqi: chegarada sig'maydi deb hisoblanadi.
    return w + 1;
  }
}

/// Yozilganini `90 123 45 67` ko'rinishiga keltiradi (joylashtirilgan
/// `+998 90 ...` ham tushuniladi).
class _UzPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = formatUzSubscriber(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
