import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../realtime/badges.dart';
import '../router/routes.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// AppBar uchun qo'ng'iroqcha: o'qilmagan bildirishnomalar soni bilan.
/// Bosilganda bildirishnomalar ekrani ochiladi. Son yorlig'i katta tizim matnida
/// ×1,3 dan oshmaydi — belgini to'sib qo'ymaydi va ekran chetidan chiqmaydi.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.filled = false, this.color, this.size});

  /// To'ldirilgan qo'ng'iroqcha (bosh sahifa sarlavhasi).
  final bool filled;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(badgesProvider.select((b) => b.notifications));
    return IconButton(
      tooltip: AppLocalizations.of(context).notificationsTitle,
      onPressed: () => context.push(Routes.notifications),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(
          count > 99 ? '99+' : '$count',
          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        ),
        child: Icon(filled ? AppIcons.notificationsFill : AppIcons.notifications, color: color, size: size),
      ),
    );
  }
}
