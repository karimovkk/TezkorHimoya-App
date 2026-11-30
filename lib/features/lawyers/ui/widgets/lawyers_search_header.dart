import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';

/// Ro'yxat sarlavhasi ostidagi qism (`AppBar.bottom`): yumaloq qidiruv
/// maydoni (AI bor bo'lsa — AI belgisi) va yonida "Filtrlar" tugmasi (oynadagi
/// tanlovlar soni bilan).
///
/// Yo'nalishlar qatori (chiplar) 2026-11-18 da olib tashlangan: yo'nalish
/// kartalarda, kategoriya sahifasining boshida va filtrlar oynasida bir
/// marta tanlanadi — uch joyda takrorlanmaydi.
class LawyersSearchHeader extends StatelessWidget implements PreferredSizeWidget {
  const LawyersSearchHeader({
    super.key,
    required this.controller,
    required this.aiOn,
    required this.hasQuery,
    required this.filterCount,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilters,
  });

  final TextEditingController controller;
  final bool aiOn;
  final bool hasQuery;

  /// Filtrlar oynasidagi tanlovlar soni.
  final int filterCount;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilters;

  static const _field = 50.0;

  /// Qidiruv belgisi joyi (chap 14 + belgi 21 + 10).
  static const _prefix = 45.0;

  @override
  Size get preferredSize => const Size.fromHeight(4 + _field + 14);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: side);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(borderRadius: radius, boxShadow: raisedShadow(theme)),
              child: SizedBox(
                height: _field,
                child: LayoutBuilder(
                  builder: (context, c) {
                    // Yo'riqnoma: variantlardan bir qatorga to'liq sig'adigani — tor
                    // ekranda (320 pt, yangi lotin) "…" bilan kesilmaydi.
                    final hint = HintFit.of(
                      context,
                      variants: HintFit.variants(l.lawyersSearchShort),
                      width: c.maxWidth - _prefix - 8,
                      style: theme.textTheme.bodyLarge?.merge(theme.inputDecorationTheme.hintStyle),
                    );
                    return TextField(
                      controller: controller,
                      textInputAction: TextInputAction.search,
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      style: theme.textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: hint.text,
                        hintStyle: hint.style,
                        hintMaxLines: 1,
                        filled: true,
                        fillColor: raisedColor(theme),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: border(),
                        enabledBorder: border(),
                        focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 10),
                          child: AnimatedSwitcher(
                            duration: motionOf(context),
                            child: Icon(
                              aiOn ? AppIcons.aiFill : AppIcons.search,
                              key: ValueKey(aiOn),
                              size: 21,
                              color: aiOn ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: _prefix, minHeight: 24),
                        suffixIcon: hasQuery
                            ? IconButton(
                                tooltip: l.lawyersSearchClear,
                                icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
                                onPressed: onClear,
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _FilterButton(count: filterCount, onTap: onFilters, size: _field),
        ],
      ),
    );
  }
}

/// Kvadrat "Filtrlar" tugmasi: tanlov bo'lsa — ko'k va son belgisi bilan.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap, required this.size});

  final int count;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final active = count > 0;
    final radius = BorderRadius.circular(16);
    return Tooltip(
      message: l.lawyersFilters,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: active ? '${l.lawyersFilters}: $count' : l.lawyersFilters,
        excludeSemantics: true,
        child: Badge(
          isLabelVisible: active,
          label: Text('$count'),
          offset: const Offset(2, -4),
          backgroundColor: dark ? cs.onPrimaryContainer : cs.onSurface,
          textColor: dark ? cs.primaryContainer : cs.surface,
          child: AnimatedContainer(
            duration: motionOf(context),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: active ? (dark ? cs.primaryContainer : cs.primary) : raisedColor(theme),
              borderRadius: radius,
              boxShadow: active && !dark
                  ? [BoxShadow(color: cs.primary.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 4))]
                  : raisedShadow(theme),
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
