import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';

/// Karta ichidagi ramkasiz maydon bezagi (forma to'plami qatorlari kabi):
/// chegara va fon yo'q, yo'riqnoma kulrang va o'raladi ("…" yo'q).
InputDecoration clientBareField(ThemeData theme, {String? hint}) => InputDecoration(
  isCollapsed: true,
  filled: false,
  contentPadding: EdgeInsets.zero,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  hintText: hint,
  hintStyle: FormRowLabel.valueStyle(theme, empty: true),
  hintMaxLines: 6,
  counterText: '',
  semanticCounterText: '',
);

/// Bir nechta qiymatli qator (qarshi tomonlar, vakillar) — forma to'plami
/// qatorlari ko'rinishida: chapda glif ([icon]), tepada kichik yorliq, ostida
/// qo'shilganlar — kulrang kapsulalar ("×" bilan; bosilsa olib tashlanadi),
/// ostida ramkasiz maydon va matn yozilganda ko'k "+ Qo'shish".
///
/// Qiymat "Qo'shish", klaviaturadagi "Tayyor" yoki vergul, nuqtali vergul,
/// yangi qator bilan qo'shiladi (yozib turgan bo'lagi maydonda qoladi).
/// Takrorlanganlari bir marta. Hech narsa "…" bilan kesilmaydi, bosiladigan
/// joylar ≥ 48 pt.
class ClientValuesRow extends StatefulWidget {
  const ClientValuesRow({
    super.key,
    required this.label,
    required this.values,
    required this.draft,
    required this.onChanged,
    this.hint,
    this.error,
    this.enabled = true,
    this.fieldKey,
    this.onDraftChanged,
    this.icon = AppIcons.group,
  });

  final String label;

  /// Qator glifi.
  final IconData icon;
  final List<String> values;

  /// Yozilayotgan (hali qo'shilmagan) qiymat — saqlashda u ham olinadi.
  final TextEditingController draft;
  final ValueChanged<List<String>> onChanged;
  final String? hint;
  final String? error;
  final bool enabled;
  final Key? fieldKey;

  /// Maydon matni o'zgardi (masalan, eski natijani tozalash uchun).
  final VoidCallback? onDraftChanged;

  static final _separators = RegExp(r'[,;\n]');

  @override
  State<ClientValuesRow> createState() => _ClientValuesRowState();
}

class _ClientValuesRowState extends State<ClientValuesRow> {
  final _focus = FocusNode(debugLabel: 'ClientValuesRow');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  /// Ajratgich yozilsa — tugallangan bo'laklar qo'shiladi, oxirgisi maydonda qoladi.
  void _typed(String text) {
    widget.onDraftChanged?.call();
    if (!text.contains(ClientValuesRow._separators)) {
      setState(() {});
      return;
    }
    final parts = text.split(ClientValuesRow._separators);
    final rest = parts.removeLast();
    widget.draft.value = TextEditingValue(
      text: rest.trimLeft(),
      selection: TextSelection.collapsed(offset: rest.trimLeft().length),
    );
    _add(parts);
  }

  /// Maydondagi matnni qo'shadi va maydonni tozalaydi (fokus qoladi).
  void _commit() {
    final text = widget.draft.text;
    widget.draft.clear();
    _add(text.split(ClientValuesRow._separators));
    _focus.requestFocus();
  }

  void _add(Iterable<String> parts) {
    final next = ClientInput.mergeValues(widget.values, parts);
    if (next.length != widget.values.length) widget.onChanged(next);
    setState(() {});
  }

  void _remove(String value) {
    widget.onDraftChanged?.call();
    widget.onChanged([
      for (final v in widget.values)
        if (v != value) v,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final err = widget.error;
    final bad = err != null && err.isNotEmpty;
    final typing = widget.draft.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TintedGlyph(
                  icon: widget.icon,
                  size: 24,
                  color: widget.enabled ? null : cs.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: FormRowLabel.glyphGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FormRowLabel(widget.label, error: bad, focused: _focus.hasFocus),
                    if (widget.values.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final v in widget.values)
                            _ValuePill(
                              value: v,
                              semanticLabel: l.sellerClientsValueRemove(v),
                              onRemove: widget.enabled ? () => _remove(v) : null,
                            ),
                        ],
                      ),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.enabled ? _focus.requestFocus : null,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextField(
                                  key: widget.fieldKey,
                                  controller: widget.draft,
                                  focusNode: _focus,
                                  enabled: widget.enabled,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  onChanged: _typed,
                                  onSubmitted: (_) => _commit(),
                                  // "Tayyor" qiymatni qo'shadi, klaviatura yopilmaydi (keyingisini yozish uchun).
                                  onEditingComplete: () {},
                                  onTapOutside: (_) => _focus.unfocus(),
                                  cursorColor: cs.primary,
                                  style: FormRowLabel.valueStyle(theme, enabled: widget.enabled),
                                  // Yozilayotganda yo'riqnoma kerak emas ("Qo'shish" yonida torayib qolmasin).
                                  decoration: clientBareField(theme, hint: typing ? null : widget.hint),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (typing && widget.enabled) ...[
                          const SizedBox(width: 8),
                          _AddPill(label: l.commonAdd, onTap: _commit),
                        ],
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
    );
  }
}

/// Qo'shilgan qiymat: kulrang kapsula, oxirida "×"; bosilsa olib tashlanadi.
/// Kapsula ixcham, bosiladigan joy 48 pt.
class _ValuePill extends StatelessWidget {
  const _ValuePill({required this.value, required this.semanticLabel, required this.onRemove});

  final String value;
  final String semanticLabel;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Butun 48 pt bosiladi (kapsula o'zi ixchamroq — boshqalari bilan bir xil).
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('client-value-$value'),
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(value, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500)),
                      ),
                      const SizedBox(width: 6),
                      Icon(AppIcons.close, size: 16, color: cs.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ko'k "+ Qo'shish" kapsulasi (bosiladigan joy 48 pt).
class _AddPill extends StatelessWidget {
  const _AddPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? cs.onPrimaryContainer : cs.primary;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('client-value-add'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 8, 14, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.add, size: 16, color: blue),
                      const SizedBox(width: 5),
                      Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(color: blue, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
