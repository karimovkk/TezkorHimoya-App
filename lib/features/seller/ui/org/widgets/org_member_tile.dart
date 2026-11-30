import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';

/// Egasi panelidagi a'zo kartasi (web `OwnerDashboard` jadval qatori — ilova
/// uslubida, jadvalsiz): avatar, ism, yashirilgan telefon, lavozim · turi ·
/// hudud, tasdiq (ko'k — tasdiqlangan, kulrang — qolgani), reyting va ish
/// yuki ("2 buyurtma · 1 ish · 0 Tezkor"). Bosilsa — a'zo sahifasi.
class OrgMemberTile extends StatelessWidget {
  const OrgMemberTile({super.key, required this.member, this.onTap});

  final OrgMemberRow member;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final m = member;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final role = m.title.isNotEmpty ? serverText(context, m.title) : orgStatusLabel(context, m.role);
    final type = orgSellerTypeLabel(context, m.sellerType);
    final facts = joinFacts([
      role,
      // Lavozim turining o'zi bo'lsa ("Advokat · Advokat") — ikki marta yozilmaydi.
      if (type.toLowerCase() != role.toLowerCase()) type,
      if (m.region.isNotEmpty) regionLabel(l, m.region),
    ]);
    final rating = m.rated ? '${(m.rating * 10).round() / 10}'.replaceAll('.', lang == 'en' ? '.' : ',') : '';
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonAvatar(name: m.name, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name.isNotEmpty ? m.name : l.organizationStatusMember,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (m.phone.isNotEmpty) Text(maskUzPhone(m.phone), style: muted),
                if (facts.isNotEmpty) ...[const SizedBox(height: 2), Text(facts, style: muted)],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    if (m.verificationStatus.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            m.verified ? AppIcons.shieldCheck : AppIcons.hourglass,
                            size: 15,
                            color: m.verified ? blue : cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: FitText(
                              orgVerificationLabel(context, m.verificationStatus),
                              minScale: 0.75,
                              style: theme.textTheme.labelMedium!.copyWith(
                                color: m.verified ? blue : cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (m.rated)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                          const SizedBox(width: 3),
                          Text(
                            keepTogether('$rating · ${m.reviewsCount}'),
                            style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      )
                    else
                      Text(
                        l.organizationUnrated,
                        style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  keepTogether(
                    l.organizationMemberLoad(
                      m.workload.activeOrders,
                      m.workload.activeCases,
                      m.workload.urgentRequests,
                    ),
                  ),
                  style: muted,
                ),
              ],
            ),
          ),
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Icon(AppIcons.chevronRight, size: 20, color: cs.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

/// Ega bo'lmagan foydalanuvchiga a'zo (faqat lavozim va holat).
class OrgPlainMemberTile extends StatelessWidget {
  const OrgPlainMemberTile({super.key, required this.member});

  final OrgMember member;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          const IconTile(icon: AppIcons.person, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.title.isNotEmpty ? serverText(context, member.title) : l.organizationStatusMember,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (member.status.isNotEmpty)
                  Text(
                    orgStatusLabel(context, member.status),
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
