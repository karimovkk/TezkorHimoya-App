import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Huquqiy hujjat qatori (2026-11-20, "soddaroq"): belgisiz — nomi, ostida
/// bitta tinch qator (versiya va sana yoki "4 ta hujjat") va o'ngda "›".
/// Butun qator bosiladi (kamida 56 pt) — hujjat ko'ruvchida ochiladi.
///
/// - [number] — "Foydalanish shartlari" sahifasidagi tartib raqami ("01",
///   ko'k; ekran o'quvchiga aytilmaydi). Nom ustuni tor bo'lib qolsa (tor
///   ekran, katta matn) raqam nom ustiga chiqadi — nom to'liq enni oladi.
/// - [capsule] — alohida chegarali kapsula (Buyurtma va xizmat sahifalaridagi
///   kabi); aks holda guruh ichidagi qator (`LegalRowGroup`).
/// - Nom o'raladi, hech qachon "…" bilan kesilmaydi; eng uzun so'z
///   sig'masa shrift biroz kichrayadi.
class LegalDocRow extends StatelessWidget {
  const LegalDocRow({
    super.key,
    required this.title,
    required this.onTap,
    this.meta = '',
    this.number,
    this.capsule = false,
  });

  final String title;
  final String meta;
  final int? number;
  final bool capsule;
  final VoidCallback? onTap;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12);
  static const _numberGap = 14.0;
  static const _chevron = 18.0;
  static const _chevronGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final titleStyle = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: cs.onSurface,
    );
    final numberStyle = theme.textTheme.titleMedium!.copyWith(
      color: cs.primary,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final label = number?.toString().padLeft(2, '0');

    Widget texts({required bool withNumber}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (withNumber && label != null) ...[
          ExcludeSemantics(child: Text(label, style: numberStyle)),
          const SizedBox(height: 2),
        ],
        FitText(title, style: titleStyle),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 3),
          FitText(meta, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
      ],
    );

    final row = InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: _padding,
          child: LayoutBuilder(
            builder: (context, c) {
              final stacked = label != null && _numberAbove(context, label, numberStyle, titleStyle, c.maxWidth);
              return Row(
                children: [
                  if (label != null && !stacked) ...[
                    ExcludeSemantics(child: Text(label, style: numberStyle)),
                    const SizedBox(width: _numberGap),
                  ],
                  Expanded(child: texts(withNumber: stacked)),
                  const SizedBox(width: _chevronGap),
                  Icon(AppIcons.chevronRight, size: _chevron, color: cs.onSurfaceVariant),
                ],
              );
            },
          ),
        ),
      ),
    );
    final semantic = MergeSemantics(child: Semantics(button: true, child: row));
    if (!capsule) return semantic;
    return Material(
      color: dark ? cs.surfaceContainerLow : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: semantic,
    );
  }

  /// Raqam yonida nom uchun ~16 harfdan kam joy qolsa — raqam nom ustida.
  static bool _numberAbove(BuildContext context, String label, TextStyle number, TextStyle title, double width) {
    if (!width.isFinite) return false;
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: label, style: number),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final room = width - painter.width - _numberGap - _chevronGap - _chevron;
    painter.dispose();
    return room < 8 * scaler.scale(title.fontSize ?? 16);
  }
}
