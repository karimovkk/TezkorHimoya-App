import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// Mijozlar ro'yxatidagi qator (2026-11-26, egasi: "standart, oddiy razmerda" — bitta oq karta ichida
/// ixcham qatorlar, avval har mijoz alohida baland karta edi): avatar, ism va o'ngda so'nggi faollik
/// ("21-noy"), ostida "N ta ish · N ta buyurtma · telefon", kerak bo'lsa — faol ishlar va ziddiyat.
/// Avvalgi tavsif: bosh harfli
/// avatar, ism, "N ta ish · N ta buyurtma" (qo'lda qo'shilgan — shu belgi
/// bilan), telefon (doim yashirilgan ko'rinishda; ochilmagan bo'lsa —
/// sababi va qulf), so'nggi faollik, pastda oddiy qatorlar — "N ta faol
/// ish" (ko'k) va "Ziddiyat ehtimoli" (qalqon belgisi, to'q — qizil emas).
/// Plitka va rangli chip yo'q; hech narsa "…" bilan kesilmaydi.
class ClientTile extends StatelessWidget {
  const ClientTile({super.key, required this.client, required this.onTap, this.divider = true});

  final SellerClient client;
  final VoidCallback onTap;

  /// Pastdagi ingichka chiziq (guruhdagi oxirgi qatorda — yo'q).
  final bool divider;

  static const avatar = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final c = client;
    final name = c.name.isEmpty ? l.sellerClientsNoName : c.name;
    final counts = ClientLabels.join([
      if (c.casesCount > 0) l.sellerClientsCases(c.casesCount),
      if (c.ordersCount > 0) l.sellerClientsOrders(c.ordersCount),
      if (c.manual) l.sellerClientsManualTag,
    ]);
    final platform = !c.manual && c.ordersCount > 0;
    final phone = ClientLabels.phoneLine(l, phone: c.phone, gate: c.gate, platform: platform);
    final locked = ClientLabels.phoneLocked(phone: c.phone, gate: c.gate, platform: platform);
    final date = formatDate(c.lastActiveAt);
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3);
    final semantics = [
      name,
      counts,
      if (phone.isNotEmpty) phone,
      if (date.isNotEmpty) l.sellerClientsLastActive(date),
      if (c.active) l.sellerClientsActive(c.activeCaseIds.length),
      if (c.hasConflict) l.sellerClientsConflictTag,
    ].join(', ');
    final short = ClientLabels.dayShort(c.lastActiveAt, Localizations.localeOf(context).toString());
    final meta = counts;
    return Semantics(
      button: true,
      label: semantics,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: c.name.isEmpty
                    ? Container(
                        width: avatar,
                        height: avatar,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
                        child: Icon(AppIcons.person, size: 22, color: cs.primary),
                      )
                    : PersonAvatar(name: c.name, size: avatar),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 11, 14, 11),
                  decoration: BoxDecoration(
                    border: divider
                        ? Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6))
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: LineFitText(
                              name,
                              style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (short.isNotEmpty) ...[const SizedBox(width: 8), Text(short, style: muted)],
                        ],
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(meta, style: muted.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                      ],
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        _PhoneLine(text: phone, locked: locked, style: muted),
                      ],
                      if (c.active || c.hasConflict) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            if (c.active)
                              _Mark(
                                icon: AppIcons.folder,
                                text: l.sellerClientsActive(c.activeCaseIds.length),
                                color: blue,
                              ),
                            if (c.hasConflict)
                              _Mark(
                                icon: AppIcons.shieldWarning,
                                text: l.sellerClientsConflictTag,
                                color: cs.onSurface,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Telefon qatori: raqam (teng enli raqamlar) yoki qulf va sabab.
class _PhoneLine extends StatelessWidget {
  const _PhoneLine({required this.text, required this.locked, required this.style});

  final String text;
  final bool locked;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (!locked) return Text(text, style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(AppIcons.lock, size: 14, color: style.color),
        ),
        const SizedBox(width: 4),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// Fonsiz belgi va qisqa yozuv (faol ishlar, ziddiyat) — chip emas.
class _Mark extends StatelessWidget {
  const _Mark({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall!.copyWith(color: color, fontWeight: FontWeight.w600, height: 1.3);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: 5),
        Flexible(child: Text(text, style: style)),
      ],
    );
  }
}
