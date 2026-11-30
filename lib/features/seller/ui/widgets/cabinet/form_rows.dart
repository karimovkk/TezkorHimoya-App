/// Advokatning profil formalari (2026-11-21, v3 "A" prototipi
/// `build/previews/seller_v3/profile_edit*.png`): mijozning profil tilidagi
/// guruhlar — kichik katta harfli sarlavha, oq karta, karta ichida oddiy
/// qatorlar (kulrang nom, ostida qiymat; tanlanadiganida "›"), karta ostida
/// kulrang izoh. Ramkali qutilar yo'q, hech narsa "…" bilan kesilmaydi.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

/// Guruh sarlavhasi — qalin nom, oddiy yozuvda (2026-11-27, dizayn qoidasi 4: kulrang KATTA HARF sarlavhalar
/// "shablon" ko'rinish edi; «Sozlamalar»dagi guruh nomi bilan bir uslub).
class RowsCaption extends StatelessWidget {
  const RowsCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Semantics(
        header: true,
        // Uzun so'z sig'masa (tor ekran, katta matn) — shrift biroz kichrayadi, so'z bo'linmaydi.
        child: FitText(
          text,
          minScale: 0.7,
          style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }
}

/// Karta ostidagi qisqa izoh (kulrang, fonsiz); [error] — qizil.
class RowsHint extends StatelessWidget {
  const RowsHint(this.text, {super.key, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(color: error ? cs.error : cs.onSurfaceVariant, height: 1.35),
      ),
    );
  }
}

/// Oq karta, qatorlar orasida ingichka chiziq (`MenuGroup` kabi).
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, indent: 16, color: cs.outlineVariant.withValues(alpha: 0.6)),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Qiymat qatori: kulrang nom, ostida qiymat (bo'sh bo'lsa — kulrang
/// [placeholder]); [onTap] bo'lsa o'ngda "›" va butun qator bosiladi
/// (kamida 60 pt). [error] — qiymat ostida qizil.
class ValueRow extends StatelessWidget {
  const ValueRow({
    super.key,
    required this.label,
    required this.value,
    this.placeholder = '',
    this.onTap,
    this.error,
    this.note = '',
    this.trailing,
  });

  final String label;
  final String value;
  final String placeholder;
  final VoidCallback? onTap;
  final String? error;

  /// Qiymat ostidagi qisqa kulrang izoh ('' — yo'q).
  final String note;

  /// "›" o'rnida (masalan, qulf belgisi).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final empty = value.trim().isEmpty;
    final shown = empty ? placeholder : value;
    final err = error;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tor ekran va katta matnda ham so'z bo'linmaydi (kerak bo'lsa shrift biroz kichrayadi).
                      FitText(
                        label,
                        minScale: 0.7,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                      ),
                      if (shown.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        FitText(
                          shown,
                          minScale: 0.7,
                          style: theme.textTheme.bodyLarge!.copyWith(
                            fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
                            color: empty ? cs.onSurfaceVariant : cs.onSurface,
                          ),
                        ),
                      ],
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        FitText(
                          note,
                          minScale: 0.7,
                          style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                      if (err != null) ...[
                        const SizedBox(height: 4),
                        Text(err, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ] else if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ramkasiz maydon bezagi: karta ichidagi qatorlar uchun (tema chegaralari,
/// foni va ichki bo'shlig'i olib tashlanadi).
InputDecoration bareInputDecoration({String? hint, String? suffixText}) => InputDecoration(
  isDense: true,
  filled: false,
  contentPadding: EdgeInsets.zero,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  hintText: hint,
  // Ko'p qatorli maydonda namuna to'liq (cheklovsiz); bir qatorlida — bir qator.
  suffixText: suffixText,
  counterText: '',
);

/// Kiritish qatori: kulrang nom, ostida ramkasiz matn maydoni (qiymat
/// qalinroq); butun qator bosilsa maydon faollashadi. [error] — ostida qizil.
class InputRow extends StatefulWidget {
  const InputRow({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.suffixText,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  /// null — cheksiz (matn o'raladi).
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final String? suffixText;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  @override
  State<InputRow> createState() => _InputRowState();
}

class _InputRowState extends State<InputRow> {
  final _focus = FocusNode(debugLabel: 'InputRow');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final err = widget.error;
    // Nom va maydon bitta semantik tugun (ekran o'quvchi nomi bilan o'qiydi);
    // bosiladigan joy — butun qator (≥ 60 pt).
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  style: theme.textTheme.bodySmall?.copyWith(color: err != null ? cs.error : cs.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  maxLines: widget.maxLines,
                  minLines: widget.minLines,
                  maxLength: widget.maxLength,
                  textCapitalization: widget.textCapitalization,
                  textInputAction: widget.textInputAction,
                  onChanged: widget.onChanged,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                  decoration: bareInputDecoration(hint: widget.hint, suffixText: widget.suffixText),
                ),
                if (err != null) ...[
                  const SizedBox(height: 6),
                  Text(err, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Son qatori: chapda nom, o'ngda ixcham son maydoni (ramkasiz, qalin).
/// Nomning eng uzun so'zi maydon yonida sig'masa (tor ekran, katta matn) —
/// maydon nom ostiga tushadi (so'z bo'linmaydi).
class CountRow extends StatefulWidget {
  const CountRow({super.key, required this.label, required this.controller, this.error, this.maxDigits = 6});

  final String label;
  final TextEditingController controller;
  final String? error;
  final int maxDigits;

  @override
  State<CountRow> createState() => _CountRowState();
}

class _CountRowState extends State<CountRow> {
  final _focus = FocusNode(debugLabel: 'CountRow');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w500);
    final valueStyle = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Maydon eni — eng ko'p raqam sig'adigan qilib (matn kattaligi bilan o'sadi).
    final digit = TextPainter(
      text: TextSpan(text: '0' * widget.maxDigits, style: valueStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final fieldWidth = digit.width + 4;
    digit.dispose();
    final err = widget.error;
    TextField field({required bool end}) => TextField(
      controller: widget.controller,
      focusNode: _focus,
      keyboardType: TextInputType.number,
      textAlign: end ? TextAlign.end : TextAlign.start,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.maxDigits)],
      style: valueStyle,
      decoration: bareInputDecoration(hint: '0'),
    );
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: LayoutBuilder(
              builder: (context, c) {
                final word = TextPainter(
                  text: TextSpan(text: widget.label, style: labelStyle),
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                )..layout();
                final longest = word.minIntrinsicWidth;
                word.dispose();
                final side = longest + 12 + fieldWidth <= c.maxWidth;
                final label = Text(widget.label, style: labelStyle.copyWith(color: err != null ? cs.error : null));
                final error = err == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(err, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                      );
                if (!side) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [label, const SizedBox(height: 4), field(end: false), ?error],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(child: label),
                        const SizedBox(width: 12),
                        SizedBox(width: fieldWidth, child: field(end: true)),
                      ],
                    ),
                    ?error,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Raqamlarni uchtadan bo'shliq bilan ajratib yozadi ("400 000"); faqat
/// raqamlar, ko'pi bilan [maxDigits] ta. Qiymatni o'qish — [digitsOf].
class GroupedDigitsFormatter extends TextInputFormatter {
  const GroupedDigitsFormatter({this.maxDigits = 9});

  final int maxDigits;

  /// "400 000" → 400000 (raqam bo'lmasa 0).
  static int digitsOf(String text) => int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

  /// 400000 → "400 000" (0 — '').
  static String format(int value) => value <= 0 ? '' : _group('$value');

  static String _group(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write(' ');
      b.write(digits[i]);
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    // Boshidagi nollar olib tashlanadi ("0400" → "400").
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final text = _group(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Maydon nomi — maydon tepasida (o'raladi; maydonning bir qatorli ichki
/// yorlig'i tor ekran va katta matnda "…" bilan kesilardi).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
      child: Text(text, style: theme.textTheme.labelLarge?.copyWith(height: 1.3)),
    );
  }
}

/// Nomi tepada ([FieldLabel]) turgan matn maydoni (ichki yorliqsiz):
/// forma maydonlari tor ekran va katta matnda ham to'liq o'qiladi — namuna,
/// izoh va xato o'raladi, "…" bilan kesilmaydi.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helperText,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.prefix,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final Widget? prefix;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        onChanged: onChanged,
        textCapitalization: textCapitalization,
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 12,
          helperText: helperText,
          helperMaxLines: 6,
          errorText: errorText,
          errorMaxLines: 6,
          prefixIcon: prefix,
          border: const OutlineInputBorder(),
        ),
      ),
    ],
  );
}

/// Tanlash maydoni: nomi tepada, ostida chegarali quti — tanlangan qiymat
/// (yoki kulrang [placeholder]) o'raladi, "…" bilan kesilmaydi; bosilsa
/// pastdan ilova uslubidagi tanlash oynasi ([showSelectSheet]). [onChanged]
/// null — o'chiq (masalan, tahrirda kategoriya o'zgarmaydi).
class SelectBox<T> extends StatelessWidget {
  const SelectBox({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder = '',
    this.helperText,
    this.errorText,
    this.prefixIcon,
  });

  final String label;
  final T? value;
  final List<SelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;

  Future<void> _pick(BuildContext context) async {
    final picked = await showSelectSheet<T>(context, title: label, options: options, selected: value);
    if (picked != null) onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = onChanged != null && options.isNotEmpty;
    final current = options.where((o) => o.value == value).firstOrNull;
    final text = current?.label ?? placeholder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? () => _pick(context) : null,
            child: InputDecorator(
              decoration: InputDecoration(
                enabled: enabled,
                helperText: helperText,
                helperMaxLines: 6,
                errorText: errorText,
                errorMaxLines: 6,
                prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
                suffixIcon: Icon(AppIcons.expand, size: 20, color: cs.onSurfaceVariant),
                border: const OutlineInputBorder(),
              ),
              child: Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: current == null || !enabled ? cs.onSurfaceVariant : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ko'p qatorli maydon (tavsif, vazifalar): nomi tepada, namuna (yo'riqnoma),
/// izoh va xato to'liq — kesilmaydi.
class LongTextField extends StatelessWidget {
  const LongTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.minLines = 3,
    this.maxLines = 8,
    this.maxLength,
    this.onChanged,
  });

  final TextEditingController controller;

  /// null — nomsiz (nom alohida yozilgan).
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (label != null) FieldLabel(label!),
      TextFormField(
        controller: controller,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          // Namuna to'liq ko'rinadi (katta matnda ham kesilmaydi).
          hintMaxLines: 40,
          helperText: helperText,
          helperMaxLines: 8,
          errorText: errorText,
          errorMaxLines: 8,
          border: const OutlineInputBorder(),
        ),
      ),
    ],
  );
}

/// Bola o'lchami o'zgarsa silliq o'sadi; "Harakatni kamaytirish"da — darhol
/// (`AnimatedSize` nol davomiylikda ishlatilmaydi).
class SmoothSize extends StatelessWidget {
  const SmoothSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}
