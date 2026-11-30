import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

/// Hujjat qatorlari (`LegalDocRow`) guruhi: bitta karta ichida, orasida
/// ingichka chiziq. Kulrang sahifada — oq karta (sozlamalardagi ro'yxat);
/// [outlined] — oq sahifada chegarali (rozilik oynasi).
class LegalRowGroup extends StatelessWidget {
  const LegalRowGroup({super.key, required this.children, this.outlined = false});

  final List<Widget> children;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, thickness: 1, indent: 16, color: cs.outlineVariant.withValues(alpha: 0.6)),
          children[i],
        ],
      ],
    );
    if (!outlined) return AppCard(padding: EdgeInsets.zero, child: rows);
    final radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Material(type: MaterialType.transparency, borderRadius: radius, clipBehavior: Clip.antiAlias, child: rows),
    );
  }
}
