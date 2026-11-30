import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

/// Buyurtma sahifasi boshidagi odam kartasi (2026-11-28, egasi namunasi — haydovchi kartasi): chapda avatar, ism va
/// ostida rol ("Mutaxassis" / "Mijoz"), o'ngda xizmat nomi (kulrang) va ish raqami ("ISH #MP-4821" — bosilsa
/// nusxalanadi). Tor joyda o'ng ustun ism ostiga tushadi — so'z bo'linmaydi, "…" yo'q.
class OrderPersonCard extends StatelessWidget {
  const OrderPersonCard({
    super.key,
    required this.name,
    required this.role,
    required this.service,
    required this.codeLabel,
    required this.code,
    this.onCopy,
  });

  /// Ism ('' — hali tayinlanmagan: avatar o'rnida qum soat, [role] matni ko'rsatiladi).
  final String name;

  /// Ism ostidagi yozuv ("Mutaxassis", "Mijoz") yoki tayinlanmagan holat.
  final String role;
  final String service;

  /// "ISH".
  final String codeLabel;
  final String code;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final person = Row(
      children: [
        PersonAvatar(name: name, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (name.trim().isNotEmpty)
                FitText(name, minScale: 0.75, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
              FitText(role, minScale: 0.7, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
    // "ISH" — kichik kulrang yorliq, ostida raqam (uzun raqam bo'linmaydi — sig'masa shrift kichrayadi).
    Widget codeText(TextAlign align) => Column(
      crossAxisAlignment: align == TextAlign.end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(codeLabel, style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
        FitText(
          '#$code',
          minScale: 0.55,
          textAlign: align,
          style: theme.textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface),
        ),
      ],
    );
    Widget details(CrossAxisAlignment align, TextAlign textAlign) => Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (service.isNotEmpty)
          Text(
            service,
            textAlign: textAlign,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.3),
          ),
        if (code.isNotEmpty) ...[
          const SizedBox(height: 4),
          onCopy == null
              ? codeText(textAlign)
              : InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onCopy,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: textAlign == TextAlign.end ? Alignment.centerRight : Alignment.centerLeft,
                      widthFactor: 1,
                      child: codeText(textAlign),
                    ),
                  ),
                ),
        ],
      ],
    );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: LayoutBuilder(
        builder: (context, c) {
          // Katta matn yoki tor joy — o'ng ustun ism ostida.
          final stacked = c.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [person, const SizedBox(height: 10), details(CrossAxisAlignment.start, TextAlign.start)],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 11, child: person),
              const SizedBox(width: 12),
              Expanded(flex: 9, child: details(CrossAxisAlignment.end, TextAlign.end)),
            ],
          );
        },
      ),
    );
  }
}

/// Belgi kapsulasi ohangi.
enum OrderBadgeTone { blue, green }

/// Odam kartasi ostidagi kapsula ("Himoyalangan chat"): fonsiz belgi va yozuv, och fon.
class OrderBadge {
  const OrderBadge({required this.icon, required this.label, this.tone = OrderBadgeTone.blue});

  final IconData icon;
  final String label;
  final OrderBadgeTone tone;
}

/// Kapsulalar qatori (sig'masa keyingi qatorga o'tadi — har biri butun).
class OrderBadges extends StatelessWidget {
  const OrderBadges({super.key, required this.badges});

  final List<OrderBadge> badges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final b in badges)
          Builder(
            builder: (context) {
              final (bg, fg) = switch (b.tone) {
                OrderBadgeTone.blue => AppTone.info.colors(cs),
                OrderBadgeTone.green => AppTone.success.colors(cs),
              };
              return DecoratedBox(
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(b.icon, size: 16, color: fg),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          b.label,
                          style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
