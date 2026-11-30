import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/activity_entry.dart';

/// Hodisa nomi ilova tilida: ma'lum turlar — tarjima, bo'lmasa nomning
/// o'zi (`new_ip_login` → "New ip login"; web `label`).
String activityLabel(AppLocalizations l, String action) {
  final known = switch (action) {
    'login' => l.profileLogLogin,
    'logout' => l.profileLogLogout,
    'suspicious_login' => l.profileLogSuspiciousLogin,
    'password_changed' => l.profileLogPasswordChanged,
    'two_factor_enabled' => l.profileLogTwoFactorEnabled,
    'two_factor_disabled' => l.profileLogTwoFactorDisabled,
    'new_device_login' => l.profileLogNewDeviceLogin,
    'new_ip_login' => l.profileLogNewIpLogin,
    'failed_login' || 'login_failed' => l.profileLogFailedLogin,
    'otp_failed' => l.profileLogOtpFailed,
    'session_revoked' => l.profileLogSessionRevoked,
    'password_reset' => l.profileLogPasswordReset,
    'telegram_linked' => l.profileLogTelegramLinked,
    'otp_delivery_changed' => l.profileLogOtpDeliveryChanged,
    _ => null,
  };
  if (known != null) return known;
  final raw = action.replaceAll(RegExp(r'[_.]+'), ' ').trim();
  if (raw.isEmpty) return '—';
  return raw[0].toUpperCase() + raw.substring(1);
}

/// Ekrandagi sarlavha: o'zbekcha interfeysda backendning o'z sarlavhasi
/// (`title_uz`, tanlangan yozuvda), bo'lmasa [activityLabel].
String activityTitle(AppLocalizations l, ActivityEntry a) {
  final uz = localeOfName(l.localeName).languageCode == 'uz';
  if (uz && a.titleUz.isNotEmpty) return serverTextIn(l, a.titleUz);
  return activityLabel(l, a.action);
}

/// Izoh: o'zbekcha interfeysda `description_uz` (bo'lmasa `detail`), boshqa
/// tillarda — `detail` (backend matni o'zbekcha keladi, o'girilmaydi).
String activityDetail(AppLocalizations l, ActivityEntry a) {
  final uz = localeOfName(l.localeName).languageCode == 'uz';
  final text = uz && a.descriptionUz.isNotEmpty ? a.descriptionUz : a.detail;
  return uz ? serverTextIn(l, text) : text;
}

/// Jurnal qatori: fonsiz belgi, nom, izoh va ostida sana, IP, qurilma
/// (bo'laklar alohida — sig'masa keyingi qatorga o'tadi, "·" yolg'iz qolmaydi).
/// IP va qurilma — foydalanuvchining o'z yozuvi.
class ActivityEntryTile extends StatelessWidget {
  const ActivityEntryTile({super.key, required this.entry, this.icon = AppIcons.shieldCheck});

  final ActivityEntry entry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final detail = activityDetail(l, entry);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final when = formatDateTime(entry.createdAt).replaceAll(' ', '\u00A0');
    final meta = [
      if (when.isNotEmpty) when,
      if (entry.ip.isNotEmpty) 'IP\u00A0${entry.ip}',
      if (entry.device.isNotEmpty) entry.device,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: icon, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activityTitle(l, entry), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurface, height: 1.35)),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(spacing: 12, runSpacing: 2, children: [for (final m in meta) Text(m, style: muted)]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
