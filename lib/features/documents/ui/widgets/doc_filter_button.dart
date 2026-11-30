import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

/// B variant (C2, 2026-11-23; amalda A — `DocFilterBar`): kapsulalar o'rnida
/// bitta ixcham filtr tugmasi — "Yo'nalish: Iqtisodiy ⌄". Bosilsa ilovaning
/// tanlash oynasi ochiladi ([showSelectSheet]; Material ochiladigan ro'yxat
/// emas). Birinchi qiymat ("Hammasi") tanlanganda tugma oq, boshqasi
/// tanlanganda to'liq ko'k. Bosiladigan joy 48 pt. Nom sig'masa — faqat
/// qiymat, u ham sig'masa — shrift kichrayadi; "…" yo'q.
class DocFilterButton<T> extends StatelessWidget {
  const DocFilterButton({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.name,
    this.subtitles = const {},
    this.padding = EdgeInsets.zero,
  });

  /// Qiymat va yozuv, tartibda (birinchisi — "Hammasi").
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Oyna sarlavhasi: "Yo'nalishlar", "Tayyorlash usuli".
  final String title;

  /// Tugmadagi nom: "Yo'nalish".
  final String name;

  /// Oynadagi izohlar (masalan, shablonlar soni), qiymat bo'yicha.
  final Map<T, String> subtitles;
  final EdgeInsets padding;

  /// Belgi, chegara va ichki joylar (matndan tashqari).
  static const _chrome = 16 * 2 + 2 + 18 + 8 + 6 + 16;

  Future<void> _pick(BuildContext context) async {
    final picked = await showSelectSheet<T>(
      context,
      title: title,
      selected: value,
      options: [for (final (v, label) in items) SelectOption(value: v, label: label, subtitle: subtitles[v])],
    );
    if (picked != null && picked != value) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final label = items.firstWhere((e) => e.$1 == value, orElse: () => items.first).$2;
    final active = value != items.first.$1;
    final fill = dark ? AppColors.brandBlue : cs.primary;
    final fg = active ? cs.onPrimary : cs.onSurface;
    final base = theme.textTheme.labelLarge ?? const TextStyle(fontSize: 14);
    final full = l.docFiltersValue(name, label);
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, c) {
          final room = math.max(24.0, c.maxWidth - _chrome);
          final painter = TextPainter(
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          );
          double width(String s) =>
              (painter
                    ..text = TextSpan(
                      text: s,
                      style: base.copyWith(fontWeight: FontWeight.w700),
                    )
                    ..layout())
                  .width;
          // Nom bilan sig'sa — "Yo'nalish: Iqtisodiy", aks holda faqat qiymat.
          final withName = width(full) <= room;
          final scale = withName ? 1.0 : (room / math.max(1, width(label))).clamp(0.6, 1.0);
          painter.dispose();
          final style = FitText.scaled(base, scale);
          final at = full.lastIndexOf(label);
          final spans = withName && at >= 0
              ? [
                  TextSpan(
                    text: full.substring(0, at),
                    style: TextStyle(
                      color: active ? cs.onPrimary.withValues(alpha: 0.8) : cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(text: label),
                  TextSpan(text: full.substring(at + label.length)),
                ]
              : [TextSpan(text: label)];
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              button: true,
              label: full,
              excludeSemantics: true,
              onTap: () => _pick(context),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => _pick(context),
                  customBorder: const StadiumBorder(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: AnimatedContainer(
                      duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? fill : (dark ? cs.surfaceContainerLow : cs.surface),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: active ? fill : cs.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.filters, size: 18, color: active ? cs.onPrimary : cs.primary),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text.rich(
                              TextSpan(children: spans),
                              style: style.copyWith(color: fg, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(AppIcons.expand, size: 16, color: active ? cs.onPrimary : cs.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
