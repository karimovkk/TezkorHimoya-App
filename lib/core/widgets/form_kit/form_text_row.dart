import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/form_kit/form_field_row.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Matn yoziladigan forma qatori — [FormFieldRow] ko'rinishida: chapda glif,
/// tepada kichik yorliq ([label]; yozayotganda — ko'k), ostida qator ichidagi
/// maydon (chegarasiz, [hint] — kulrang yo'riqnoma). Qatorning istalgan joyi
/// bosilsa maydonga o'tadi. [error] — maydon ostida qizil matn, yorliq ham
/// qizil. Ko'p qatorli izoh uchun [maxLines] = null (yoki [minLines]).
///
/// ```dart
/// FormTextRow(
///   icon: AppIcons.edit,
///   label: l.calendarTitleLabel,
///   hint: l.calendarTitleHint,
///   controller: _title,
///   error: _titleError,
/// )
/// ```
class FormTextRow extends StatefulWidget {
  const FormTextRow({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.image,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.enabled = true,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.sentences,
    this.inputFormatters,
    this.trailing,
    this.hintMaxLines = 12,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final String? image;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  /// null — cheksiz (izoh).
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final bool enabled;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  /// Maydon o'ngida (masalan, tozalash yoki birlik).
  final Widget? trailing;

  /// Yo'riqnoma ko'pi bilan shuncha qator (uzun namunali izoh uchun ko'proq).
  final int hintMaxLines;

  @override
  State<FormTextRow> createState() => _FormTextRowState();
}

class _FormTextRowState extends State<FormTextRow> {
  FocusNode? _own;

  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(FormTextRow old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final problem = widget.error;
    final bad = problem != null && problem.isNotEmpty;
    final glyph = widget.icon != null || widget.image != null;
    final focused = _focus.hasFocus;
    final muted = cs.onSurfaceVariant;
    // Yo'riqnomaning eng uzun so'zi maydonga sig'masa (tor ekran, katta matn) — shrifti kichrayadi, so'z
    // o'rtasidan bo'linmaydi.
    TextStyle? hintStyleFor(double width) {
      final base = FormRowLabel.valueStyle(theme, empty: true);
      final hint = widget.hint;
      if (base == null || hint == null || hint.isEmpty || !width.isFinite || width <= 0) return base;
      final painter = TextPainter(
        text: TextSpan(text: hint, style: DefaultTextStyle.of(context).style.merge(base)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final word = painter.minIntrinsicWidth;
      painter.dispose();
      return word > width ? base.copyWith(fontSize: (base.fontSize ?? 16) * width / word * 0.98) : base;
    }

    Widget field(double width) => TextField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      keyboardType: widget.keyboardType ?? (widget.maxLines == 1 ? TextInputType.text : TextInputType.multiline),
      textInputAction: widget.textInputAction,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style: FormRowLabel.valueStyle(theme, enabled: widget.enabled),
      cursorColor: cs.primary,
      // Chegarasiz va fonsiz (temadagi maydon chegaralari bu yerda kerak emas);
      // uzun yo'riqnoma keyingi qatorga o'tadi — "…" bilan kesilmaydi.
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: hintStyleFor(width),
        hintMaxLines: widget.hintMaxLines,
        isCollapsed: true,
        filled: false,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        counterText: '',
        semanticCounterText: '',
      ),
    );
    final single = widget.maxLines == 1;
    // Yorliq, maydon va xato — ekran o'quvchida bitta tugun (bosish joyi — butun qator, ≥ 56 pt).
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _focus.requestFocus : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 11),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: single ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    if (glyph) ...[
                      Padding(
                        padding: EdgeInsets.only(top: single ? 0 : 6),
                        child: TintedGlyph(
                          icon: widget.icon,
                          image: widget.image,
                          size: 24,
                          color: widget.enabled ? null : muted.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(width: FormRowLabel.glyphGap),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FormRowLabel(widget.label, error: bad, focused: focused),
                          const SizedBox(height: 2),
                          LayoutBuilder(builder: (context, c) => field(c.maxWidth)),
                        ],
                      ),
                    ),
                    if (widget.trailing case final end?) ...[const SizedBox(width: 8), end],
                  ],
                ),
                Padding(
                  padding: EdgeInsetsDirectional.only(start: glyph ? FormRowLabel.textIndent : 0),
                  child: FormRowError(problem),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
