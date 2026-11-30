import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';

import 'package:tezkor_himoya_app/features/support/ui/widgets/support_bottom_bar.dart';

/// Yakunlangan suhbat ostida: "Qayta ochish" (ruxsat bo'lsa) va "Yangi suhbat"
/// (yonma-yon; katta shriftda ustma-ust).
class SupportClosedBar extends StatelessWidget {
  const SupportClosedBar({super.key, required this.onNew, this.onReopen});

  final VoidCallback onNew;

  /// null — qayta ochib bo'lmaydi.
  final VoidCallback? onReopen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reopen = onReopen == null
        ? null
        : AppButton(label: l.supportReopen, kind: AppButtonKind.tonal, onPressed: onReopen);
    final create = AppButton(label: l.supportNewChat, onPressed: onNew);
    // Katta shriftda ikki tugma yonma-yon sig'maydi — ustma-ust.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 18;
    return SupportBottomBar(
      child: reopen == null
          ? AppButton(label: l.supportNewChat, icon: AppIcons.add, onPressed: onNew)
          : stacked
              ? Column(mainAxisSize: MainAxisSize.min, children: [reopen, const SizedBox(height: 8), create])
              : Row(children: [Expanded(child: reopen), const SizedBox(width: 10), Expanded(child: create)]),
    );
  }
}
