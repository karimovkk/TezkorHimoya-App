import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';

/// Video qo'ng'iroq tepasi (tasdiqlangan prototip `call_v1`): chapda
/// "Kichraytirish", o'rtada ism va vaqt (ostida yengil soya — har qanday
/// kadrda o'qiladi), o'ngda "Chat", uning ostida [belowChat] (yozib olish
/// tugmasi — ism joyi toraymaydi), "Kichraytirish" ostida [belowMinimize]
/// ("Yana"). "Chat" burchagida — o'qilmaganlar soni ([chatBadge]). Ism "…"
/// bilan kesilmaydi (ikki qatorgacha o'tadi). Tugmalar — 48 pt.
class CallTopBar extends StatelessWidget {
  const CallTopBar({
    super.key,
    required this.name,
    required this.status,
    this.onMinimize,
    this.onChat,
    this.belowChat,
    this.belowStatus,
    this.belowMinimize,
    this.chatBadge = 0,
  });

  final String name;

  /// Ism ostidagi qator (vaqt yoki holat).
  final Widget status;
  final VoidCallback? onMinimize;

  /// null — chat yo'q (xira).
  final VoidCallback? onChat;

  /// "Chat" ostidagi qo'shimcha tugma (48 pt) — yozib olish.
  final Widget? belowChat;

  /// Vaqt ostida (o'rtada) — "yozib olinmoqda" kapsulasi (prototip `call_v1`).
  final Widget? belowStatus;

  /// "Kichraytirish" ostidagi tugma (48 pt) — "Yana".
  final Widget? belowMinimize;

  /// "Chat" dagi o'qilmagan xabarlar soni (0 — nishon yo'q).
  final int chatBadge;

  /// Matn soyasi — oq yozuv yorug' kadrda ham o'qiladi.
  static final shadows = [Shadow(color: AppColors.callShade.withValues(alpha: 0.45), blurRadius: 12)];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (belowMinimize == null)
          _RoundIcon(icon: AppIcons.callMinimize, label: l.callsMinimize, onTap: onMinimize)
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RoundIcon(icon: AppIcons.callMinimize, label: l.callsMinimize, onTap: onMinimize),
              const SizedBox(height: 4),
              belowMinimize!,
            ],
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 2),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                  style: TextStyle(
                    fontFamily: AppText.display,
                    fontSize: 19,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: AppColors.callOnDark,
                    shadows: shadows,
                  ),
                ),
                const SizedBox(height: 2),
                DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppText.body,
                    fontSize: 15,
                    height: 1.3,
                    letterSpacing: -0.2,
                    color: AppColors.callOnDark.withValues(alpha: 0.86),
                    shadows: shadows,
                  ),
                  child: status,
                ),
                if (belowStatus != null) ...[const SizedBox(height: 8), belowStatus!],
              ],
            ),
          ),
        ),
        if (belowChat == null)
          _RoundIcon(icon: AppIcons.chatFill, label: l.callsChat, onTap: onChat, badge: chatBadge)
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RoundIcon(icon: AppIcons.chatFill, label: l.callsChat, onTap: onChat, badge: chatBadge),
              const SizedBox(height: 4),
              belowChat!,
            ],
          ),
      ],
    );
  }
}

/// Qorong'i shaffof doira (44) — bosiladigan joy 48 pt.
class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.label, required this.onTap, this.badge = 0});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Burchakdagi son (o'qilmagan xabarlar).
  final int badge;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.4 : 1,
    child: Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        value: badge > 0 ? CallCountBadge.label(badge) : null,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          splashFactory: NoSplash.splashFactory,
          highlightShape: BoxShape.circle,
          highlightColor: AppColors.callOnDark.withValues(alpha: 0.16),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.callShade.withValues(alpha: 0.32)),
                child: ExcludeSemantics(
                  child: CallBadgedIcon(icon: icon, count: badge, size: 22, color: AppColors.callOnDark),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
