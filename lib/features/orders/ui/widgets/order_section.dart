import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Tafsilot bo'limi kartasi (natija, baholash, qaror, bekor qilish so'rovi):
/// chapda fonsiz bir rangli belgi, sarlavha va ixtiyoriy
/// izoh, ostida mazmun. Hamma bo'limlar bir xil ko'rinishda; holat rang bilan
/// emas, belgi bilan farqlanadi.
class OrderSection extends StatelessWidget {
  const OrderSection({super.key, required this.title, required this.child, this.icon, this.subtitle, this.trailing});

  final String title;
  final Widget child;
  final IconData? icon;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = subtitle;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[IconTile(icon: icon!, size: 40), const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Eng uzun so'z ham sig'adi (katta matnda shrift biroz kichrayadi, so'z bo'linmaydi).
                    FitText(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                    if (sub != null && sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
