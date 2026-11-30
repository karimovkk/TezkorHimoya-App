import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Ikonka. Duotone bo'lsa (`AppIcons.duo*`), ostiga och ikkinchi qatlam
/// ([layerOpacity]) qo'shiladi — ikki ohangli, boy ko'rinish.
/// Oddiy ikonka bo'lsa, oddiy `Icon` kabi.
class DuoIcon extends StatelessWidget {
  const DuoIcon(this.icon, {super.key, this.size, this.color, this.layerOpacity = 0.28});

  final IconData icon;
  final double? size;
  final Color? color;
  final double layerOpacity;

  @override
  Widget build(BuildContext context) {
    final layer = icon.fontFamily == 'PhosphorDuotone' ? AppIcons.duoLayers[icon.codePoint] : null;
    final main = Icon(icon, size: size, color: color);
    if (layer == null) return main;
    final c = color ?? IconTheme.of(context).color;
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(layer, size: size, color: c?.withValues(alpha: (c.a * layerOpacity).clamp(0, 1))),
        main,
      ],
    );
  }
}
