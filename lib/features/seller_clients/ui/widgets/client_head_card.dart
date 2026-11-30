import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// Mijoz kartasining boshi (oq karta): avatar, ism, kelib chiqishi ("O'z
/// bazangizdan" yoki "Mijoz: … dan"), ma'lumot qatorlari — telefon
/// (yashirilgan ko'rinishda yoki qulf va sababi), hudud, kompaniya — va
/// sanoqlar bitta oddiy qatorda ("3 ta ish · 2 ta buyurtma · 1 ta chat").
/// Plitka yo'q, hech narsa "…" bilan kesilmaydi.
class ClientHeadCard extends StatelessWidget {
  const ClientHeadCard({super.key, required this.detail});

  final ClientDetail detail;

  static const avatar = 56.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = detail;
    final name = d.name.isEmpty ? l.sellerClientsNoName : d.name;
    final since = formatDate(d.createdAt);
    final origin = d.manual ? l.sellerClientsOwnBase : (since.isEmpty ? '' : l.sellerClientsSince(since));
    final phone = ClientLabels.phoneLine(l, phone: d.phone, gate: d.gate, platform: !d.manual);
    final locked = ClientLabels.phoneLocked(phone: d.phone, gate: d.gate, platform: !d.manual);
    final region = d.region.isEmpty ? '' : ClientLabels.region(l, d.region);
    // Nol sanoqlar yozilmaydi (qo'lda qo'shilgan mijozda odatda hammasi nol — qator yo'q).
    final counts = ClientLabels.join(
      [
        if (d.cases.isNotEmpty) l.sellerClientsCases(d.cases.length),
        if (d.orders.isNotEmpty) l.sellerClientsOrders(d.orders.length),
        if (d.chats.isNotEmpty) l.sellerClientsChats(d.chats.length),
      ].map(ClientLabels.tight),
    );
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3);
    final facts = <Widget>[
      if (phone.isNotEmpty)
        _Fact(icon: locked ? AppIcons.lock : AppIcons.phoneField, text: phone, muted: locked, digits: !locked),
      if (region.isNotEmpty) _Fact(icon: AppIcons.place, text: region),
      if (d.company.isNotEmpty) _Fact(icon: AppIcons.organization, text: d.company),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (d.name.isEmpty)
                Container(
                  width: avatar,
                  height: avatar,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
                  child: Icon(AppIcons.person, size: 26, color: cs.primary),
                )
              else
                PersonAvatar(name: d.name, size: avatar),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: LineFitText(
                        name,
                        maxLines: 3,
                        style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (origin.isNotEmpty) ...[const SizedBox(height: 2), Text(origin, style: muted)],
                  ],
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, thickness: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 6),
            ...facts,
          ],
          if (counts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, thickness: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 10),
            Text(counts, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35)),
          ],
        ],
      ),
    );
  }
}

/// Ma'lumot qatori: fonsiz belgi va matn (o'raladi).
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.muted = false, this.digits = false});

  final IconData icon;
  final String text;
  final bool muted;

  /// Raqamlar teng enli (telefon).
  final bool digits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          IconTile(icon: icon, size: 28, color: muted ? cs.onSurfaceVariant : null),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: muted ? cs.onSurfaceVariant : cs.onSurface,
                fontWeight: muted ? FontWeight.w400 : FontWeight.w500,
                fontFeatures: digits ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
