import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_page.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/balanced_text.dart';

/// Qadam sarlavhasi: ixtiyoriy belgi, sarlavha va izoh — o'rtada.
///
/// Bir oqimdagi hamma qadamda bir xil tuzilma va bir xil balandlikda
/// boshlanadi: qadam almashganda sarlavha "sakramaydi". Sarlavha va izoh
/// qatorlari teng bo'linadi, katta matnda ham so'z o'rtasidan bo'linmaydi
/// ([BalancedText]); sarlavha ekran o'quvchiga sarlavha sifatida o'qiladi.
class FlowHeader extends StatelessWidget {
  const FlowHeader({super.key, required this.title, this.subtitle, this.badge});

  final String title;
  final String? subtitle;

  /// Sarlavha ustidagi belgi (masalan, `IconBadge`).
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (badge != null) ...[Center(child: badge), SizedBox(height: AuthPage.gapBelow(badge!))],
        Semantics(
          header: true,
          child: BalancedText(
            title,
            textAlign: TextAlign.center,
            style: (theme.textTheme.headlineSmall ?? const TextStyle()).copyWith(fontWeight: FontWeight.w700),
            minScale: 0.7,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 8),
          BalancedText(
            subtitle!,
            textAlign: TextAlign.center,
            style: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(color: cs.onSurfaceVariant, height: 1.45),
          ),
        ],
        const SizedBox(height: 26),
      ],
    );
  }
}
