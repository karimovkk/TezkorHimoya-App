import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_prefs_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_labels.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_pref_tile.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notifications_page_title.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/telegram_link_panel.dart';

/// Bildirishnoma sozlamalari: kanallar (qayerga) va mavzular (nima haqida) —
/// iOS sozlamalaridagi kabi guruhlangan kartalar, har qatorda kalit. Har
/// almashtirish darhol saqlanadi; xato bo'lsa qaytariladi.
///
/// Telegram (2026-11-23, web `TelegramLinkCard`): ulanmagan bo'lsa kalit
/// o'rnida «Ulash» — bir martalik havola, Telegram ochiladi, qolgan vaqt va
/// qaytganda tekshiruv ([TelegramLinkPanel]). Ilova yopiq paytda javob
/// muddati haqida xabar oladigan yagona tashqi kanal shu.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    Future<void> toggle(NotificationPrefKey key) async {
      try {
        await ref.read(notificationPrefsProvider.notifier).toggle(key);
      } catch (_) {
        if (context.mounted) showSnack(context, l.notificationsPrefSaveFailed);
      }
    }

    Widget group(NotificationPrefs prefs, {required bool channels}) {
      final keys = NotificationPrefKey.values.where((k) => k.isChannel == channels);
      final muted = cs.onSurfaceVariant;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (channels ? l.notificationsPrefsChannels : l.notificationsPrefsTopics).toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(color: muted, letterSpacing: 0.6),
                ),
                const SizedBox(height: 4),
                Text(
                  channels ? l.notificationsPrefsChannelsLead : l.notificationsPrefsTopicsLead,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          MenuGroup(
            children: [
              for (final k in keys)
                if (k == NotificationPrefKey.telegram)
                  TelegramChannelRow(
                    icon: notificationPrefIcon(k),
                    iconColor: notificationPrefColor(cs, k),
                    title: notificationPrefLabel(l, k),
                    value: prefs[k],
                    onToggle: () => toggle(k),
                  )
                else
                  NotificationPrefTile(
                    icon: notificationPrefIcon(k),
                    iconColor: notificationPrefColor(cs, k),
                    title: notificationPrefLabel(l, k),
                    value: prefs[k],
                    onToggle: () => toggle(k),
                  ),
            ],
          ),
          // Telegram'ni ulash jarayoni (havola, sanoq, xato) — kanallar ostida.
          if (channels && keys.contains(NotificationPrefKey.telegram)) ...[
            const SizedBox(height: 10),
            const TelegramLinkPanel(),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: NotificationsPageTitle(l.notificationsSettings)),
      body: AsyncView<NotificationPrefs>(
        value: ref.watch(notificationPrefsProvider),
        onRetry: () => ref.invalidate(notificationPrefsProvider),
        loading: const _Skeleton(),
        data: (prefs) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            FadeSlideIn(child: group(prefs, channels: true)),
            const SizedBox(height: 22),
            FadeSlideIn(delay: const Duration(milliseconds: 60), child: group(prefs, channels: false)),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(AppIcons.info, size: 16, color: cs.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.notificationsPrefSmsHint,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yuklanish: ikki guruh shaklida skelet.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
    children: [
      for (var g = 0; g < 2; g++) ...[
        if (g > 0) const SizedBox(height: 22),
        const Skeleton(width: 90, height: 12),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(height: 18),
                const Row(
                  children: [
                    Skeleton(width: 38, height: 38, radius: 11),
                    SizedBox(width: 14),
                    Expanded(child: Skeleton(width: 140)),
                    Skeleton(width: 44, height: 24, radius: 12),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}
