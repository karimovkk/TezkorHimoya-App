import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

/// Tanlash maydoni — oddiy Material `DropdownButtonFormField` o'rniga
/// (foydalanuvchi so'rovi, 2026-11-14).
///
/// Ko'rinishi boshqa forma maydonlari bilan bir xil: yorliq, tanlangan
/// qiymat va o'ngda "⌄". Bosilsa, pastdan ilova uslubidagi tanlash oynasi
/// chiqadi ([showSelectSheet]). Oyna ochiq turganda maydon ramkasi ko'k.
///
/// - `FormField`: `Form.validate()` va [validator] bilan ishlaydi. [value]
///   tashqaridan o'zgarsa, maydon unga ergashadi.
/// - Variantlar bo'sh bo'lsa (masalan, hali yuklanmoqda) maydon o'chiq —
///   eski dropdown'dagidek.
/// - Ekran o'quvchi yorliq, qiymat, izoh va xatoni bitta tugun sifatida
///   o'qiydi. Klaviatura bilan fokus olinadi va Enter/Space bilan ochiladi.
class AppSelectField<T> extends FormField<T> {
  AppSelectField({
    super.key,
    required T? value,
    required this.options,
    required this.onChanged,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.sheetTitle,
    this.prefixIcon,
    this.searchable,
    this.fitValue = false,
    super.validator,
    super.autovalidateMode,
  }) : super(
         initialValue: value,
         enabled: onChanged != null && options.isNotEmpty,
         builder: (field) => (field as _AppSelectFieldState<T>)._build(),
       );

  final List<SelectOption<T>> options;

  /// null — maydon o'chirilgan.
  final ValueChanged<T?>? onChanged;
  final String? label;

  /// Hech narsa tanlanmaganda maydon ichidagi matn.
  final String? hint;
  final String? helperText;

  /// Server (422) xatosi — [validator] xatosidan ustun.
  final String? errorText;

  /// Oyna sarlavhasi (bo'lmasa [label]).
  final String? sheetTitle;
  final IconData? prefixIcon;

  /// null — variantlar 8 tadan ko'p bo'lsa qidiruv chiqadi.
  final bool? searchable;

  /// true — tanlangan qiymat "…" bilan kesilmaydi: o'raladi, eng uzun so'z
  /// sig'maguncha shrift kichrayadi ([FitText]; masalan, "Qoraqalpog'iston
  /// Respublikasi" tor ekranda yoki katta matnda). Faqat oddiy sahifalarda:
  /// `FitText` ichki o'lchamlarni bermaydi (`AlertDialog` ichida ishlatilmaydi).
  final bool fitValue;

  @override
  FormFieldState<T> createState() => _AppSelectFieldState<T>();
}

class _AppSelectFieldState<T> extends FormFieldState<T> {
  final _focus = FocusNode(debugLabel: 'AppSelectField');
  bool _open = false;
  bool _focused = false;

  AppSelectField<T> get _w => widget as AppSelectField<T>;

  bool get _enabled => _w.onChanged != null && _w.options.isNotEmpty;

  @override
  void didUpdateWidget(AppSelectField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue && widget.initialValue != value) {
      setValue(widget.initialValue);
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_open || !_enabled) return;
    FocusScope.of(context).unfocus();
    setState(() => _open = true);
    final picked = await showSelectSheet<T>(
      context,
      title: _w.sheetTitle ?? _w.label ?? _w.hint ?? '',
      options: _w.options,
      selected: value,
      searchable: _w.searchable,
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (picked == null || picked == value) return;
    didChange(picked);
    _w.onChanged?.call(picked);
  }

  Widget _build() {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = _enabled;
    SelectOption<T>? current;
    for (final o in _w.options) {
      if (o.value == value) current = o;
    }
    final active = _open || _focused;
    // Yorliq va izoh birga bo'lsa, izoh doim ko'rinsin (yorliq tepada turadi).
    final keepLabelUp = _w.label != null && _w.hint != null;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        onTap: enabled ? _pick : null,
        child: FocusableActionDetector(
          focusNode: _focus,
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onFocusChange: (f) => setState(() => _focused = f),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _pick())},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? _pick : null,
            child: InputDecorator(
              isEmpty: current == null,
              isFocused: active,
              decoration: InputDecoration(
                labelText: _w.label,
                hintText: _w.hint,
                floatingLabelBehavior: keepLabelUp ? FloatingLabelBehavior.always : null,
                helperText: _w.helperText,
                helperMaxLines: 3,
                errorText: _w.errorText ?? errorText,
                errorMaxLines: 3,
                enabled: enabled,
                prefixIcon: _w.prefixIcon == null ? null : Icon(_w.prefixIcon, size: 20),
                suffixIcon: AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(AppIcons.expand, size: 20, color: active ? cs.primary : cs.onSurfaceVariant),
                ),
              ),
              child: _value(current?.label ?? '', theme, enabled),
            ),
          ),
        ),
      ),
    );
  }

  /// Tanlangan qiymat matni.
  Widget _value(String label, ThemeData theme, bool enabled) {
    final cs = theme.colorScheme;
    final style = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
      color: enabled ? cs.onSurface : cs.onSurfaceVariant,
    );
    if (_w.fitValue && label.isNotEmpty) return FitText(label, style: style, minScale: 0.7);
    return Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
  }
}
