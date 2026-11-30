import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/motion.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_labels.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_text.dart';

/// Bitta (yig'ilgan) bildirishnoma qatori (kun kartasi ichida): bo'lim
/// belgisi (rangli), sarlavha va matn (ma'lum hodisa uchun tarjima
/// qilingan shablon), vaqt, qaysi kanallar orqali kelgani va tashqi
/// kanallarga yetkazish holati. O'qilmagan — och ko'k fon, qalin sarlavha
/// va ko'k nuqta (o'qilganda yumshoq so'nadi).
class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.item, required this.onTap, this.divider = false});

  final NotificationItem item;
  final VoidCallback onTap;

  /// Tepada ingichka ajratuvchi chiziq (kartadagi birinchi qatordan
  /// keyingilari). Qator foni ostida — o'qilmagan fon uzilmaydi.
  final bool divider;

  /// Uchrashuvga taklif (`meeting_invite`) va javob berilmagan, davom
  /// etayotgan uchrashuv (`meeting_in_progress`, MOBILE §7.3): xona va
  /// qo'ng'iroq id'si bo'lsa — qatorda "Qo'shilish" (qator bosilgandagi o'sha
  /// amal: qo'shilish sahifasi, `notificationRoute`).
  static bool joinable(NotificationItem n) {
    if (n.event != 'meeting_invite' && n.event != 'meeting_in_progress') return false;
    final room = str(n.data['room_id']).trim();
    final call = str(n.data['call_id']).trim();
    return room.isNotEmpty && (call.isNotEmpty || str(dict(n.data['call'])['id']).trim().isNotEmpty);
  }

  Widget _dot(ColorScheme cs) => !item.read
      ? Padding(
          padding: const EdgeInsets.only(left: 6, top: 4),
          child: DecoratedBox(
            decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 8),
          ),
        )
      : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final unread = !item.read;
    final dur = motionOf(context, const Duration(milliseconds: 240));
    final text = notificationText(l, item);
    final title = text.title.trim().isEmpty ? notificationCategoryLabel(l, item.category) : text.title;
    final body = text.body.trim();
    final via = item.channels.where(viaChannels.contains).map((c) => notificationChannelLabel(l, c)).toList();
    final deliveries = item.deliveries.where((x) => x.status.isNotEmpty && inboxDeliveryChannels.contains(x.channel));
    final meta = [
      if (via.isNotEmpty) l.notificationsVia(via.join(', ')),
      for (final x in deliveries) '${notificationChannelLabel(l, x.channel)}: ${notificationDeliveryLabel(l, x)}',
    ].join(' · ');
    final time = formatTime(item.createdAt);

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: dur,
        curve: Curves.ease,
        color: unread ? cs.primary.withValues(alpha: dark ? 0.1 : 0.045) : cs.primary.withValues(alpha: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (divider) Divider(height: 1, thickness: 1, indent: 68, color: cs.outlineVariant.withValues(alpha: 0.6)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    icon: notificationCategoryIcon(item.category),
                    size: 42,
                    color: notificationCategoryColor(cs, item.category),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Sarlavha "…" bilan kesilmaydi (tor ekran, katta matn) — o'raladi.
                            Expanded(
                              child: Text(
                                title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            if (time.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Text(
                                  time,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: unread ? cs.primary : cs.onSurfaceVariant,
                                    fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                            // O'qilmagan nuqtasi: o'qilganda kichrayib yo'qoladi.
                            // "Harakatni kamaytirish"da AnimatedSize yo'q (nol davomiylikda u o'z joylashuvi ichida qayta chiziladi).
                            if (dur == Duration.zero)
                              _dot(cs)
                            else
                              AnimatedSize(duration: dur, curve: Curves.ease, child: _dot(cs)),
                          ],
                        ),
                        if (body.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          // Katta matnda (×1,3 dan ortiq) qatorlar ko'proq — "kim qo'ng'iroq
                          // qildi" kabi asosiy ma'lumot qisqarib qolmasin.
                          Text(
                            body,
                            maxLines: MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 6 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                          ),
                        ],
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Icon(
                                  AppIcons.paperPlane,
                                  size: 12,
                                  color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  meta,
                                  style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (joinable(item)) ...[
                          const SizedBox(height: 8),
                          // Bosiladigan joy 48 pt (tema: `padded`), ko'rinishi ixcham.
                          FilledButton.icon(
                            style: AppButton.tonalStyle(
                              context,
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                            ).copyWith(tapTargetSize: MaterialTapTargetSize.padded),
                            onPressed: onTap,
                            icon: Icon(
                              str(item.data['call_type']).trim().toLowerCase() == 'audio'
                                  ? AppIcons.callFill
                                  : AppIcons.videoFill,
                              size: 18,
                            ),
                            label: Text(l.meetingsJoin),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
