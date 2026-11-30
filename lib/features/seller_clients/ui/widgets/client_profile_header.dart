import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// Mijoz profili boshi (2026-11-24, egasi: "o'rtada avatarkasi, pastida ismi, iconlar bo'lingan holatda
/// nomeri | manzili"): markazda katta avatar, ostida ism va kelib chiqishi, keyin belgili ma'lumotlar
/// ingichka chiziqlar bilan bo'lingan bitta qatorda (sig'masa keyingi qatorga o'tadi, hech narsa kesilmaydi).
/// 2026-11-28 (egasi: chatdagi profil kabi — Telegram): sahifaning o'zida (oq karta emas), avatar kattaroq,
/// ostida Telegram'dagi tugmalar ([actions] — `ProfileActionRow`).
class ClientProfileHeader extends StatelessWidget {
  const ClientProfileHeader({super.key, required this.detail, this.actions});

  final ClientDetail detail;

  /// Ostidagi tugmalar (chat, fayllar, hujjat so'rash, tekshirish).
  final Widget? actions;

  static const avatar = 88.0;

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
    final facts = <_Fact>[
      if (phone.isNotEmpty) _Fact(icon: locked ? AppIcons.lock : AppIcons.phoneField, text: phone, digits: !locked),
      if (region.isNotEmpty) _Fact(icon: AppIcons.place, text: region),
      if (d.company.isNotEmpty) _Fact(icon: AppIcons.organization, text: d.company),
    ];
    final divider = Container(width: 1, height: 16, color: cs.outlineVariant);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          if (d.name.isEmpty)
            Container(
              width: avatar,
              height: avatar,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
              child: Icon(AppIcons.person, size: 40, color: cs.primary),
            )
          else
            PersonAvatar(name: d.name, size: avatar),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: LineFitText(
              name,
              maxLines: 3,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge!.copyWith(
                fontFamily: AppText.display,
                fontWeight: FontWeight.w700,
                fontSize: 24,
                height: 1.2,
              ),
            ),
          ),
          if (origin.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              origin,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                // Hammasi bitta qatorga sig'sa — chiziqlar bilan bo'lingan; sig'masa — ustma-ust, chiziqsiz
                // (qator oxirida yolg'iz chiziq qolmaydi).
                final need = facts.fold<double>(0, (w, f) => w + f.width(context)) + (facts.length - 1) * 21;
                if (need <= c.maxWidth) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (i, f) in facts.indexed) ...[
                        if (i > 0) ...[const SizedBox(width: 10), divider, const SizedBox(width: 10)],
                        f,
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (final (i, f) in facts.indexed) ...[if (i > 0) const SizedBox(height: 6), f],
                  ],
                );
              },
            ),
          ],
          if (actions != null) ...[const SizedBox(height: 18), actions!],
        ],
      ),
    );
  }
}

/// Belgi va matn — profil boshidagi ma'lumot.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.digits = false});

  final IconData icon;
  final String text;
  final bool digits;

  static TextStyle _style(BuildContext context, bool digits) =>
      Theme.of(context).textTheme.bodyMedium!
          .copyWith(fontWeight: FontWeight.w500, fontFeatures: digits ? const [FontFeature.tabularFigures()] : null);

  /// Bitta qatordagi eni (belgi bilan).
  double width(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(_style(context, digits))),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return 16 + 6 + w + 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: cs.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, textAlign: TextAlign.center, style: _style(context, digits)),
        ),
      ],
    );
  }
}
