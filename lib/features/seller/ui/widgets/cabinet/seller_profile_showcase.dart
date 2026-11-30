import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';

/// Profil tabida, ko'k panel ostida — "Mijozlar sizni shunday ko'radi". 2026-11-28 (egasi: raqamli kataklar
/// "475555 / 7% / 0 / 0" tushunarsiz — ixcham va tushunarli qil): bitta oq karta, belgili qisqa gaplar —
/// tasdiq muhri (bo'lsa), "N ta buyurtma bajarilgan", advokatda "N ta yutuq tasdiqlangan" (bosilsa — Yutuqlar).
/// Faqat tizim hisoblagan va tasdiqlangan ma'lumot: qo'lda yoziladigan "yuritgan ishlari" va undan chiqadigan
/// "muvaffaqiyat %" yo'q (profil tahririda ham yo'q). Reyting, sharhlar va tajriba ko'k panelda — bu yerda
/// takrorlanmaydi. "Ko'rish ›" — ommaviy profil ko'rinishi.
class SellerProfileShowcase extends ConsumerWidget {
  const SellerProfileShowcase({super.key, required this.profile, required this.advocate, this.achievements});

  final PublicProfile profile;
  final bool advocate;

  /// Yutuqlar soni (advokat; null — hali o'qilmagan).
  final int? achievements;

  static const _glyphs = 'assets/images/glyphs';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = profile;
    final wins = achievements ?? 0;
    final lines = <_Line>[
      if (p.verified)
        _Line(
          key: const ValueKey('showcase-verified'),
          glyph: '$_glyphs/shield_check.png',
          text: advocate ? l.sellerProfileV3VerifiedAdvocate : l.sellerProfileV3VerifiedLawyer,
          strong: true,
        ),
      _Line(
        key: const ValueKey('showcase-orders'),
        glyph: '$_glyphs/done_badge.png',
        text: p.completedOrders > 0
            ? l.sellerProfileV3ShowcaseOrders(p.completedOrders.round())
            : l.sellerProfileV3ShowcaseNoOrders,
      ),
      if (advocate && wins > 0)
        _Line(
          key: const ValueKey('showcase-achievements'),
          glyph: '$_glyphs/trophy.png',
          text: l.sellerProfileV3ShowcaseAchievements(wins),
          onTap: () => openRoute(context, Routes.achievements),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FitText(
                l.sellerProfileV3ShowcaseTitle,
                style: theme.textTheme.titleMedium!.copyWith(fontFamily: AppText.display, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              key: const ValueKey('showcase-view'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => openRoute(context, Routes.sellerPublicProfile),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text(l.sellerProfileV3ShowcaseView), const Icon(AppIcons.chevronRight, size: 18)],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        AppCard(
          key: const ValueKey('seller-profile-showcase'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, line) in lines.indexed) ...[
                if (i > 0) Divider(height: 1, thickness: 0.6, indent: 54, color: cs.outlineVariant),
                line,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Karta qatori: fonsiz bir rangli glif va qisqa gap; [onTap] bo'lsa — "›".
class _Line extends StatelessWidget {
  const _Line({super.key, required this.glyph, required this.text, this.strong = false, this.onTap});

  final String glyph;
  final String text;
  final bool strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
        child: Row(
          children: [
            TintedGlyph(image: glyph, size: 24),
            const SizedBox(width: 14),
            Expanded(
              // Uzun so'z (ruscha, katta matn) sig'masa — shrift kichrayadi, so'z bo'linmaydi.
              child: LineFitText(
                text,
                maxLines: 4,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
                  color: strong ? cs.primary : null,
                ),
              ),
            ),
            if (onTap != null) Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
    final tap = onTap;
    return tap == null
        ? Semantics(container: true, child: body)
        : Semantics(
            button: true,
            child: InkWell(onTap: tap, child: body),
          );
  }
}
