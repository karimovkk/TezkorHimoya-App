import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_match.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_avatar.dart';

/// Ro'yxatdagi mutaxassis kartasi: avatar (tasdiq muhri, onlayn nuqta), ism,
/// tur va hudud, reyting va tajriba, 2 ta yo'nalish, AI mosligi (bo'lsa),
/// pastda xizmatlar soni va "Batafsil". Bosilsa — profil; ro'yxat xizmat
/// bo'yicha bo'lsa ([serviceId]) va mutaxassis uni taklif qilsa — uning shu
/// xizmat sahifasi.
class SellerCard extends StatelessWidget {
  const SellerCard({super.key, required this.seller, this.match, this.serviceId = ''});

  final MarketSeller seller;

  /// AI qidiruv mosligi (bo'lsa).
  final MarketAiMatch? match;

  /// Ro'yxat shu xizmat bo'yicha ('' — yo'q).
  final String serviceId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = seller;
    final name = personName(s.name);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    final services = s.servicesCount > 0 ? s.servicesCount.round() : s.services.length;
    // Kartada faqat hudud (tuman — profilda). Uzun nom ("Qoraqalpog'iston
    // Respublikasi"; egasi qarori 4 — backendning to'liq nomlari) sig'masa
    // keyingi qatorga o'tadi, "…" bilan kesilmaydi; "·" tur nomiga yopishib
    // turadi (qator boshida qolmaydi).
    final sub = [sellerTypeLabel(l, s.sellerType), if (s.region.isNotEmpty) regionLabel(l, s.region)].join(' · ');
    final tags = _tags(l, Localizations.localeOf(context), s);
    final offers = serviceId.isNotEmpty && s.services.any((x) => x.id == serviceId);
    void open() => context.push(offers ? Routes.lawyerService(s.userId, serviceId) : Routes.lawyer(s.userId));

    return AppCard(
      onTap: open,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SellerAvatar(name: s.name, size: 54, verified: s.verified, online: s.onlineNow),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(sub, style: muted),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (s.rated)
                          _Fact(
                            icon: AppIcons.starFill,
                            iconColor: ratingColor(cs),
                            strong: formatRating(s.rating, lang),
                            text: '(${s.reviewsCount.round()})',
                          )
                        else
                          _Fact(icon: AppIcons.star, text: l.lawyersCardNewSeller),
                        if (s.experienceYears > 0)
                          _Fact(icon: AppIcons.work, text: l.lawyersCardExperience(s.experienceYears.round())),
                        if (!s.available) StatusChip(label: l.lawyersCardBusy, tone: AppTone.neutral),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (match != null) ...[const SizedBox(height: 12), _AiMatchBox(match: match!)],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            // Bitta qatorda: 2 ta teg (sig'masa qisqaradi) va "+N".
            Row(
              children: [
                for (final t in tags.take(2)) ...[Flexible(child: _Tag(text: t)), const SizedBox(width: 6)],
                if (tags.length > 2) _Tag(text: l.lawyersCardServicesMore(tags.length - 2), muted: true),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: services > 0
                    ? Text(
                        l.lawyersCardServicesCount(services),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: open,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  backgroundColor: cs.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.18 : 0.1),
                  foregroundColor: cs.primary,
                  textStyle: theme.textTheme.labelLarge,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.lawyersCardDetails),
                    const SizedBox(width: 2),
                    const Icon(AppIcons.chevronRight, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Yo'nalish teglari: kategoriyalar (bo'lmasa mutaxassisliklar) o'quvchi
  /// tilida; backend nomlari ilova yozuvida (`serverText`).
  static List<String> _tags(AppLocalizations l, Locale locale, MarketSeller s) =>
      cardTags(l, s, max: 20).map((x) => serverTextFor(locale, x)).toSet().toList();
}

/// Kichik ko'rsatkich: belgi va matn (ixtiyoriy qalin qism bilan).
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.strong, this.iconColor});

  final IconData icon;
  final String text;
  final String? strong;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: iconColor ?? cs.onSurfaceVariant),
        const SizedBox(width: 4),
        if (strong != null) ...[
          Text(
            strong!,
            style: style?.copyWith(color: cs.onSurface, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 3),
        ],
        Text(text, style: style),
      ],
    );
  }
}

/// Yo'nalish tegi (och ko'k fonda).
class _Tag extends StatelessWidget {
  const _Tag({required this.text, this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: muted ? cs.surfaceContainerHigh : cs.primary.withValues(alpha: dark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelMedium?.copyWith(
          color: muted ? cs.onSurfaceVariant : (dark ? cs.onPrimaryContainer : cs.primary),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// AI mosligi: foiz (yoki "AI tanlovi"), ingichka chiziq va sabablar (2 tagacha).
class _AiMatchBox extends StatelessWidget {
  const _AiMatchBox({required this.match});

  final MarketAiMatch match;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final pct = (match.score * 100).round();
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: dark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(AppIcons.aiFill, size: 16, color: cs.primary),
              const SizedBox(width: 6),
              Text(
                match.score > 0 ? l.lawyersAiMatch(pct) : l.lawyersAiPick,
                style: theme.textTheme.labelLarge?.copyWith(color: cs.primary),
              ),
              if (match.score > 0) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: match.score),
                    duration: motionOf(context, const Duration(milliseconds: 600)),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 5,
                        backgroundColor: cs.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          for (final r in match.reasons.take(2)) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.check, size: 13, color: cs.primary),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    serverText(context, r),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurface),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
