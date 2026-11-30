import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/practice_area_label.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/seller_avatar_image.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Profilni tahrirlash" → "Ko'rish": saqlanmagan o'zgarishlar bilan ommaviy
/// profil (web `MarketPreviewModal`). Ildiz navigatorida oddiy sahifa (yo'lsiz
/// — router yangilanganda qoralama yo'qolmaydi); orqaga — tahrirga.
Future<void> openPublicProfilePreview(BuildContext context, PublicProfileDraft draft) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: SellerPublicProfileScreen.previewRouteName),
        builder: (_) => SellerPublicProfileScreen(draft: draft),
      ),
    );

/// "Mijozlar sizni qanday ko'radi" (2026-11-21): advokatning ommaviy
/// profili — mijozning mutaxassis sahifasidagi tartibda (bosh karta: avatar,
/// ism va tasdiq belgisi, tur va hudud, baho, ko'rsatkichlar; "Mutaxassis
/// haqida": matn, yo'nalishlar, hudud, tillar, hay'at; "Xizmatlar" — nomi va
/// kategoriyasi; "Mijozlar fikri"). Pastda faqat "Profilni tahrirlash".
///
/// Manba — `GET /marketplace/lawyers/{userId}` (mijoz ko'radigan javob).
/// Profil hali ro'yxatda bo'lmasa (tasdiqlanmagan) — tepada izoh va o'z kasbiy
/// profilidan yasalgan ko'rinish.
///
/// [draft] berilsa — **qoralama ko'rinishi** ("Profilni tahrirlash" →
/// "Ko'rish", [openPublicProfilePreview]): tahrirdagi saqlanmagan qiymatlar
/// (ism, rasm, hudud, yo'nalishlar, tillar, matn, tuzilma) joriy profil
/// ustiga qo'yiladi — tasdiq belgisi, baho, xizmatlar va sharhlar o'zgarmaydi
/// ([PublicProfile.withDraft]). Joriy profil kutilmaydi: o'qilguncha (yoki
/// o'qib bo'lmasa) faqat qoralama. Tepada "Saqlanmagan o'zgarishlar bilan",
/// pastda "Tahrirga qaytish"; hech narsa saqlanmaydi va so'ralmaydi
/// (joriy profildan tashqari).
class SellerPublicProfileScreen extends ConsumerWidget {
  const SellerPublicProfileScreen({super.key, this.draft});

  /// Saqlanmagan tahrir (null — oddiy ko'rinish).
  final PublicProfileDraft? draft;

  /// Qoralama sahifasining yo'l nomi (testlar va navigatsiya kuzatuvchilari uchun).
  static const previewRouteName = 'seller-public-profile-preview';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final d = draft;
    if (d != null) return _DraftView(draft: d);
    final avatar = ref.watch(sellerAccountProvider.select((a) => a.value?.avatarUrl ?? ''));
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerProfileV3PublicView)),
      bottomNavigationBar: CabinetBottomBar(
        child: WideButton(
          label: l.profileEditTitle,
          kind: WideButtonKind.secondary,
          icon: AppIcons.edit,
          onPressed: () => openRoute(context, Routes.sellerProfileEdit),
        ),
      ),
      body: AsyncView<PublicProfileView>(
        value: ref.watch(publicProfileProvider),
        onRetry: () => ref.invalidate(publicProfileProvider),
        loading: const CardListSkeleton(count: 3),
        data: (v) => RefreshIndicator.adaptive(
          onRefresh: () => ref.refresh(publicProfileProvider.future),
          child: _Body(view: v, avatar: avatar),
        ),
      ),
    );
  }
}

/// Qoralama ko'rinishi: joriy profil (bo'lsa) ustiga tahrirdagi qiymatlar.
class _DraftView extends ConsumerWidget {
  const _DraftView({required this.draft});

  final PublicProfileDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final base = ref.watch(publicProfileProvider).value;
    final view = PublicProfileView(
      profile: base == null ? PublicProfile.fromDraft(draft) : base.profile.withDraft(draft),
      listed: base?.listed ?? false,
    );
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerProfileV3PublicView)),
      bottomNavigationBar: CabinetBottomBar(
        child: WideButton(
          key: const ValueKey('profile-preview-back'),
          label: l.sellerProfileV3PreviewBack,
          kind: WideButtonKind.secondary,
          icon: AppIcons.edit,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: _Body(view: view, avatar: draft.avatarUrl, draft: true),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.view, required this.avatar, this.draft = false});

  final PublicProfileView view;
  final String avatar;

  /// Saqlanmagan tahrir ko'rinishi — tepada shu haqda izoh.
  final bool draft;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = view.profile;
    // Tepadagi izohlar: qoralama — "Saqlanmagan o'zgarishlar bilan"; profil
    // ro'yxatda bo'lmasa — "hali ko'rinmaydi" (qoralamada ham).
    final notes = <Widget>[
      if (draft)
        StateBar(
          key: const ValueKey('profile-preview-draft'),
          icon: AppIcons.edit,
          title: l.sellerProfileV3PreviewDraftTitle,
          text: l.sellerProfileV3PreviewDraftText,
        ),
      if (!view.listed)
        StateBar(
          icon: AppIcons.visibilityOff,
          tone: StateBarTone.neutral,
          title: l.sellerProfileV3PublicHiddenTitle,
          text: l.sellerProfileV3PublicHiddenText,
        )
      else if (!draft)
        StateBar(icon: AppIcons.visibility, title: '', text: l.sellerProfileV3PublicLead),
    ];
    final sections = <Widget>[
      ...notes,
      _HeaderCard(profile: p, avatar: avatar),
      _AboutSection(profile: p),
      _ServicesSection(services: p.services),
      _ReviewsSection(reviews: p.reviews),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        for (final (i, s) in sections.indexed) ...[
          if (i > 0) SizedBox(height: i < notes.length ? 10 : (i == notes.length ? 14 : 22)),
          FadeSlideIn(
            delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
            child: s,
          ),
        ],
      ],
    );
  }
}

/// Bosh karta (mijoz sahifasidagidek): avatar, ism (o'raladi), tur va hudud,
/// baho qatori va "Tasdiqlangan" belgisi. Raqamli ko'rsatkich kataklari
/// (staj, ishlar, muvaffaqiyat, buyurtmalar) yo'q — egasi qarori (2026-11-21):
/// advokat ilovasida statistika plitkalari bo'lmaydi.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.profile, required this.avatar});

  final PublicProfile profile;
  final String avatar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = profile;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
    final place = [
      if (p.region.isNotEmpty) regionLabel(l, p.region),
      if (p.district.isNotEmpty) serverText(context, p.district),
    ].join(', ');
    final type = p.advocate ? l.sellerCabinetRoleAdvocate : l.sellerCabinetRoleLawyer;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          SizedBox.square(
            dimension: 92,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SellerAvatarImage(url: avatar, name: p.name, size: 92),
                if (p.verified)
                  PositionedDirectional(
                    end: -2,
                    bottom: -2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surface),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          AppIcons.verifiedFill,
                          size: 26,
                          color: cs.primary,
                          semanticLabel: l.commonVerified,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            p.name.isEmpty ? l.profileNotSet : p.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 4),
          Text([type, if (place.isNotEmpty) place].join(' · '), textAlign: TextAlign.center, style: muted),
          const SizedBox(height: 10),
          if (p.rated)
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                _Stars(rating: p.rating, size: 17),
                Text(_rating(p.rating, lang), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text('· ${l.lawyersCardReviews(p.reviewsCount.round())}', style: muted),
              ],
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.star, size: 17, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Flexible(child: Text(l.lawyersCardNewSeller, style: muted)),
              ],
            ),
          if (p.verified) ...[const SizedBox(height: 12), _VerifiedPill(label: l.commonVerified)],
        ],
      ),
    );
  }

  static String _rating(num v, String lang) {
    final s = v.toStringAsFixed(1);
    return lang == 'en' ? s : s.replaceAll('.', ',');
  }
}

/// "Tasdiqlangan" — och ko'k kapsula (ko'k muhr va yozuv).
class _VerifiedPill extends StatelessWidget {
  const _VerifiedPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? cs.onPrimaryContainer : cs.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
      decoration: BoxDecoration(
        color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.sealCheckFill, size: 15, color: blue),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: blue, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mutaxassis haqida": matn (to'liq), yo'nalishlar va ma'lumot qatorlari.
class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? cs.onPrimaryContainer : cs.primary;
    final p = profile;
    final place = [
      if (p.region.isNotEmpty) regionLabel(l, p.region),
      if (p.district.isNotEmpty) serverText(context, p.district),
    ].join(', ');
    final languages = p.languages.map((k) => languageLabel(l, k)).join(' · ');
    final org = [p.organizationName, p.barAssociation].where((s) => s.isNotEmpty).join(' · ');
    Widget fact(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.lawyersAboutTitle),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                p.bio.isEmpty ? l.lawyersDetailNoBio : p.bio,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: p.bio.isEmpty ? cs.onSurfaceVariant : null,
                ),
              ),
              if (p.specializations.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final a in p.specializations)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: FitText(
                          practiceAreaLabel(l, a),
                          minScale: 0.7,
                          style: theme.textTheme.labelMedium!.copyWith(color: blue, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ],
              if (place.isNotEmpty || languages.isNotEmpty || org.isNotEmpty) ...[
                const SizedBox(height: 6),
                Divider(height: 16, color: cs.outlineVariant.withValues(alpha: 0.6)),
                if (place.isNotEmpty) fact(AppIcons.place, place),
                if (languages.isNotEmpty) fact(AppIcons.translate, languages),
                if (org.isNotEmpty) fact(AppIcons.bank, org),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "Xizmatlar": nomi va kategoriyasi.
class _ServicesSection extends StatelessWidget {
  const _ServicesSection({required this.services});

  final List<PublicService> services;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.lawyersServicesTitle),
        AppCard(
          padding: services.isEmpty ? const EdgeInsets.all(16) : EdgeInsets.zero,
          child: services.isEmpty
              ? Text(l.lawyersServicesEmpty, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, s) in services.indexed) ...[
                      if (i > 0) Divider(height: 1, indent: 64, color: cs.outlineVariant.withValues(alpha: 0.6)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const IconTile(icon: AppIcons.document, size: 36),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    serverText(context, s.title),
                                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  if (s.categoryTitle.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      serverText(context, s.categoryTitle),
                                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// "Mijozlar fikri": oxirgi 3 ta sharh (yulduzlar, muallif, sana, matn).
class _ReviewsSection extends StatelessWidget {
  const _ReviewsSection({required this.reviews});

  final List<PublicReview> reviews;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final shown = reviews.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.lawyersReviewsTitle),
        AppCard(
          child: shown.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.lawyersReviewsEmpty, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(l.lawyersReviewsEmptyText, style: muted),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, r) in shown.indexed) ...[
                      if (i > 0) Divider(height: 24, color: cs.outlineVariant.withValues(alpha: 0.6)),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (r.rating > 0) _Stars(rating: r.rating, size: 14),
                          Text(
                            r.author.isEmpty ? l.lawyersReviewAnonymous : r.author,
                            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (r.createdAt != null) Text(formatDate(r.createdAt), style: muted),
                        ],
                      ),
                      if (r.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.comment, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                      ],
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// Yulduzlar (oltin — ilovadagi yagona baho rangi): to'liq, yarim va bo'sh.
class _Stars extends StatelessWidget {
  const _Stars({required this.rating, required this.size});

  final num rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gold = AppColors.rating(cs);
    final r = rating.clamp(0, 5);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              r >= i ? AppIcons.starFill : (r >= i - 0.5 ? AppIcons.starHalf : AppIcons.star),
              size: size,
              color: r >= i - 0.5 ? gold : cs.outline,
            ),
        ],
      ),
    );
  }
}
