import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';

/// Ish ro'yxatlari (Buyurtmalar, Tezkor so'rovlar, Hujjat so'rovlari, Mening
/// ishlarim) tepasidagi qidiruv qatori — mijozning "Xizmatlar" qidiruvi
/// tilida: yumaloq oq maydon (lupa, yo'riqnoma maydonga to'liq sig'adigan
/// variant — "…" yo'q, [hints] — ARB'da har qatorda bitta variant), yozilganda
/// "×", yonida kvadrat "Filtrlar" tugmasi ([onFilters]; tanlovlar soni bilan,
/// tanlov bo'lsa — ko'k). Qidiruv yuklangan ro'yxat ustida (web kabi).
class WorkSearchBar extends StatelessWidget {
  const WorkSearchBar({
    super.key,
    required this.controller,
    required this.hints,
    required this.onChanged,
    this.onFilters,
    this.filterCount = 0,
  });

  final TextEditingController controller;

  /// Yo'riqnoma variantlari (ARB matni, har qatorda bitta — uzunidan qisqasiga).
  final String hints;
  final ValueChanged<String> onChanged;

  /// "Filtrlar" (null — tugma yo'q).
  final VoidCallback? onFilters;

  /// Filtrlar oynasidagi tanlovlar soni (0 — yo'q).
  final int filterCount;

  static const height = 48.0;

  /// Lupa joyi (chap 14 + belgi 20 + 10).
  static const _prefix = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    final fill = dark ? cs.surfaceContainerHigh : cs.surface;
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: side);
    final filters = onFilters;
    return Row(
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: radius, boxShadow: _shadow(theme)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: LayoutBuilder(
                builder: (context, c) {
                  final hint = HintFit.of(
                    context,
                    variants: HintFit.variants(hints),
                    width: c.maxWidth - _prefix - 48,
                    style: theme.textTheme.bodyLarge?.merge(theme.inputDecorationTheme.hintStyle),
                  );
                  return ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) => TextField(
                      controller: controller,
                      textInputAction: TextInputAction.search,
                      onChanged: onChanged,
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      style: theme.textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: hint.text,
                        hintStyle: hint.style,
                        hintMaxLines: 1,
                        filled: true,
                        fillColor: fill,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        border: border(),
                        enabledBorder: border(BorderSide(color: dark ? cs.outlineVariant : Colors.transparent)),
                        focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
                        prefixIcon: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
                          child: Icon(AppIcons.search, size: 20, color: cs.onSurfaceVariant),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: _prefix, minHeight: 24),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l.aiWorkSearchClear,
                                icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
                                onPressed: () {
                                  controller.clear();
                                  onChanged('');
                                },
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (filters != null) ...[const SizedBox(width: 10), WorkFilterButton(count: filterCount, onTap: filters)],
      ],
    );
  }

  static List<BoxShadow>? _shadow(ThemeData theme) => theme.brightness == Brightness.dark
      ? null
      : [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ];
}

/// Kvadrat "Filtrlar" tugmasi (48 pt): tanlov bo'lsa — ko'k va son belgisi.
class WorkFilterButton extends StatelessWidget {
  const WorkFilterButton({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final active = count > 0;
    final radius = BorderRadius.circular(16);
    return Tooltip(
      message: l.aiWorkFilters,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: active ? l.aiWorkFiltersCount(count) : l.aiWorkFilters,
        excludeSemantics: true,
        child: Badge(
          isLabelVisible: active,
          label: Text('$count', textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
          offset: const Offset(2, -4),
          backgroundColor: dark ? cs.onPrimaryContainer : cs.onSurface,
          textColor: dark ? cs.primaryContainer : cs.surface,
          child: AnimatedContainer(
            duration: motionDurationOf(context, const Duration(milliseconds: 200)),
            width: WorkSearchBar.height,
            height: WorkSearchBar.height,
            decoration: BoxDecoration(
              color: active ? (dark ? cs.primaryContainer : cs.primary) : (dark ? cs.surfaceContainerHigh : cs.surface),
              borderRadius: radius,
              border: dark && !active ? Border.all(color: cs.outlineVariant) : null,
              boxShadow: active && !dark
                  ? [BoxShadow(color: cs.primary.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 4))]
                  : WorkSearchBar._shadow(theme),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Icon(
                  AppIcons.filters,
                  size: 22,
                  color: active ? (dark ? cs.onPrimaryContainer : cs.onPrimary) : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
