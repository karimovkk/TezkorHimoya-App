import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_values_row.dart' show clientBareField;

/// Mijoz telefoni qatori — forma to'plamidagi qatorlar (`FormTextRow`)
/// ko'rinishida: chapda telefon glifi, tepada kichik yorliq (yozayotganda —
/// ko'k, xatoda — qizil), ostida "+998 │" va ramkasiz maydon — faqat 9 ta
/// raqam (`90 123 45 67`). Backendga `normUzPhone` bilan E.164 yuboriladi.
///
/// Bu — boshqa odamning raqami: SIM raqamlari taklif qilinmaydi va
/// avtomatik to'ldirish o'chiq (`PhoneField(simHint: false)` qoidasi).
class ClientPhoneRow extends StatefulWidget {
  const ClientPhoneRow({
    super.key,
    required this.label,
    required this.controller,
    this.error,
    this.onChanged,
    this.enabled = true,
    this.fieldKey,
  });

  final String label;
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final Key? fieldKey;

  /// Namuna — maydon bo'shligida.
  static const sample = '90 123 45 67';

  @override
  State<ClientPhoneRow> createState() => _ClientPhoneRowState();
}

class _ClientPhoneRowState extends State<ClientPhoneRow> {
  final _focus = FocusNode(debugLabel: 'ClientPhoneRow');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final err = widget.error;
    final bad = err != null && err.isNotEmpty;
    final value = FormRowLabel.valueStyle(theme, enabled: widget.enabled);
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _focus.requestFocus : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TintedGlyph(
                      icon: AppIcons.phoneField,
                      size: 24,
                      color: widget.enabled ? null : cs.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: FormRowLabel.glyphGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FormRowLabel(widget.label, error: bad, focused: _focus.hasFocus),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text('+998', style: value?.copyWith(fontWeight: FontWeight.w600)),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: MediaQuery.textScalerOf(context).scale(18),
                                child: VerticalDivider(width: 1, thickness: 1, color: cs.outline),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: LayoutBuilder(
                                  // Namuna faqat bir qatorga sig'sa (tor ekran, katta matn — yo'q).
                                  builder: (context, c) => TextField(
                                    key: widget.fieldKey,
                                    controller: widget.controller,
                                    focusNode: _focus,
                                    enabled: widget.enabled,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    // Boshqa odamning raqami — telefon egasining raqami taklif qilinmasin.
                                    autofillHints: null,
                                    enableSuggestions: false,
                                    autocorrect: false,
                                    inputFormatters: [_SubscriberFormatter()],
                                    onChanged: widget.onChanged,
                                    onTapOutside: (_) => _focus.unfocus(),
                                    cursorColor: cs.primary,
                                    style: value?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                                    decoration: clientBareField(
                                      theme,
                                      hint: _fits(context, ClientPhoneRow.sample, value, c.maxWidth)
                                          ? ClientPhoneRow.sample
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: FormRowLabel.textIndent),
                  child: FormRowError(err),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [text] [style] bilan bir qatorda [width] ga sig'adimi (tizim matn kattaligi bilan).
bool _fits(BuildContext context, String text, TextStyle? style, double width) {
  if (!width.isFinite) return true;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final w = painter.width;
  painter.dispose();
  return w + 1 <= width;
}

/// Yozilganini `90 123 45 67` ko'rinishiga keltiradi (joylashtirilgan
/// `+998 90 ...` ham tushuniladi).
class _SubscriberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = formatUzSubscriber(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
