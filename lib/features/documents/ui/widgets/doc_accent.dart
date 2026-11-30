import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Och ko'k fondagi (yoki kichik) ko'k matn rangi: yorug' temada `primary`,
/// qorong'i temada `AppTone.info` ning och ko'ki — kontrast AA (≥ 4.5:1).
Color docAccent(BuildContext context) {
  final cs = Theme.of(context).colorScheme;
  return cs.brightness == Brightness.dark ? AppTone.info.colors(cs).$2 : cs.primary;
}
