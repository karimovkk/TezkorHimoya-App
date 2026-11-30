import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_stats_row.dart';
import 'package:tezkor_himoya_app/core/widgets/account_deletion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/loading_view.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_panel.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/seller_profile_showcase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/availability_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/onboarding_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/practice_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_avatar.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/verification_request_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_menu_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';

/// Advokat/yurist "Profil" tabi (2026-11-21, v3 "A" — egasi tasdiqlagan
/// prototip `build/previews/seller_v3/profile*.png`): mijoz profilining
/// aynan o'zi.
///
/// - Tepada ko'k panel (`ProfilePanel`): avatar va kamera (rasm darhol
///   saqlanadi — `PUT /clients/me`), ism va muhr (tasdiqlangan bo'lsa),
///   "Advokat · Hudud", o'z telefoni, ID (nusxa), "Profilni tahrirlash" va
///   "Yordam"; sarlavhada "Xabarlar" va bildirishnomalar.
/// - "Kasbiy profil": (tasdiqlanmagan bo'lsa — "Tasdiqdan o'tish" yoki
///   "Tasdiqlash so'rash"), Xizmatlarim, Tashkilot (advokat tashkiloti egasi,
///   2026-11-23), Ish vaqti (ostida qisqa jadval), Guvohnoma (holati; faqat
///   advokat), Tajriba, Yutuqlar (faqat advokat), "Mijozlar sizni qanday ko'radi".
/// - "Hisob va xavfsizlik", "Ilova" ("Xato va takliflar" bilan, 2026-11-23),
///   "Huquqiy va maxfiylik", "Chiqish" (pastki oyna, qizil) va versiya.
///
/// Statistika plitkalari, yashil belgi va "Kasbiy ma'lumotlar" bloki yo'q.
/// Tasdiqlanmagan hisobda router yopgan bo'limlar chizilmaydi.
class SellerProfileScreen extends ConsumerStatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  ConsumerState<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends ConsumerState<SellerProfileScreen> {
  final _scroll = ScrollController();
  final _panelKey = GlobalKey();

  /// Ko'k panel status bar ostidan chiqib ketdi — u yerda sahifa rangidagi qatlam.
  final _pastPanel = ValueNotifier(false);
  bool _photoBusy = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pastPanel.dispose();
    super.dispose();
  }

  void _onScroll() {
    final box = _panelKey.currentContext?.findRenderObject();
    final height = box is RenderBox && box.hasSize ? box.size.height : 0.0;
    final top = MediaQuery.paddingOf(context).top;
    _pastPanel.value = height > 0 && _scroll.offset > height - top;
  }

  Future<void> _refresh() async {
    final user = ref.read(sessionProvider).user;
    final limited = ref.read(sessionProvider).sellerLimited;
    ref.invalidate(sellerAccountProvider);
    ref.invalidate(availabilityProvider);
    if (user?.appRole == AppRole.advocate) ref.invalidate(practiceProvider);
    if (limited) ref.invalidate(onboardingProgressProvider);
    ref.invalidate(ownProfileProvider);
    await ref.read(sessionProvider.notifier).reloadSellerAccess();
  }

  /// Kamera: galereyadan rasm — darhol saqlanadi (ism o'zgarmaydi).
  Future<void> _changePhoto() async {
    final l = AppLocalizations.of(context);
    if (_photoBusy) return;
    setState(() => _photoBusy = true);
    try {
      final String? url;
      try {
        url = await pickSellerAvatar();
      } catch (_) {
        if (mounted) showSnack(context, l.profilePhotoFailed);
        return;
      }
      if (url == null || !mounted) return;
      await ref.read(sellerAccountProvider.notifier).save(avatarUrl: url);
      if (mounted) showSnack(context, l.profilePhotoUpdated);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  /// "Tasdiqlash so'rash" (`POST /lawyers/me/verifications`) — pastki oynada tasdiq bilan.
  Future<void> _requestVerification() async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.duoSealCheck,
            title: l.sellerProfileV3VerifyAskTitle,
            lead: l.sellerProfileV3VerifyRequestText,
            confirmLabel: l.sellerProfileV3VerifyAskConfirm,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await ref.read(verificationRequestProvider.notifier).send();
      if (mounted) showSnack(context, l.sellerCabinetVerifyRequested);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Chiqish — pastki oynada (qizil), yon menyudagidek.
  Future<void> _signOut() async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.logout,
            title: l.profileSignOutTitle,
            lead: l.profileSignOutText,
            danger: true,
            confirmLabel: l.profileSignOut,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (ok && mounted) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    final user = session.user;
    if (user == null) return const Scaffold(body: LoadingView());
    final advocate = user.appRole == AppRole.advocate;
    final limited = session.sellerLimited;
    bool open(String path) => !limited || sellerLimitedAllows(path, user.appRole);
    // Yangi qatorlar (2026-11-23) — routerning to'liq qoidasi bilan (tasdiq, rol
    // siyosati, rol): hisob ocha olmaydigan bo'lim chizilmaydi.
    bool reachable(String route) =>
        appRedirect(session: session, consentRequired: false, path: Uri.parse(route).path) == null;

    final cabinet = ref.watch(sessionCabinetProvider);
    final verified = cabinet?.approved ?? false;
    final account = ref.watch(sellerAccountProvider);
    final a = account.value;
    final name = [
      a?.name ?? '',
      cabinet?.profile.name ?? '',
      user.name,
    ].firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
    final region = [
      cabinet?.profile.region ?? '',
      user.region,
    ].firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
    final role = advocate ? l.sellerCabinetRoleAdvocate : l.sellerCabinetRoleLawyer;
    final subtitle = region.isEmpty ? role : '$role · ${regionLabel(l, region)}';
    final phone = (a?.phone ?? '').isNotEmpty ? a!.phone : user.phone;
    // Mijozlar ko'radigan profil (2026-11-23, egasi: reyting, yutuqlar — advokatning o'zida ham): faqat
    // tasdiqlangan hisobda (tasdiqlanmagan profil mijozlarga ko'rinmaydi).
    final public = limited ? null : ref.watch(publicProfileProvider).value?.profile;
    int? achievements;
    if (!limited && advocate) {
      final st = ref.watch(achievementsProvider).value;
      if (st != null) achievements = st.groups.where((g) => g.current != null).length;
    }

    // Ish vaqti va guvohnoma holati — qatorlar ostidagi qisqa izoh (yuklanmaguncha yo'q).
    final schedule = open(Routes.availability) ? ref.watch(availabilityProvider).value : null;
    final practice = advocate && open(Routes.license) ? ref.watch(practiceProvider).value : null;
    final progress = limited && open(Routes.onboarding) ? ref.watch(onboardingProgressProvider).value : null;

    ProfileMenuTile link(IconData icon, String title, String route, {String? subtitle}) =>
        ProfileMenuTile(icon: icon, title: title, subtitle: subtitle, onTap: () => openRoute(context, route));

    final pro = <Widget>[
      if (limited && open(Routes.onboarding))
        link(
          AppIcons.verified,
          l.sellerKitMenuVerify,
          Routes.onboarding,
          subtitle: progress == null || progress.totalCount == 0
              ? null
              : l.sellerProfileV3VerifyProgress(progress.completedCount, progress.totalCount),
        )
      // Kabinet hali yuklanmagan bo'lsa — yo'q (tasdiqlangan advokatga bir zum ham chiqmasin).
      else if (cabinet != null && !cabinet.approved)
        ProfileMenuTile(
          icon: AppIcons.verified,
          title: l.sellerCabinetVerifyCta,
          subtitle: l.sellerProfileV3VerifyRequestText,
          onTap: _requestVerification,
        ),
      // "Xizmatlarim" — pastki menyuda, "Uchrashuv yozuvlari" — bosh sahifada va yon menyuda, "Skanerlarim" —
      // Fayllarimda, sarlavhadagi kamerada va yon menyuda: profilda takrorlanmaydi (2026-11-23, egasi: "bitta
      // bo'limni 2-3 xil qilib yubormang").
      // Advokat tashkiloti egasi (2026-11-23): rol siyosati ochsa.
      if (reachable(Routes.organizations)) link(AppIcons.organization, l.organizationTitle, Routes.organizations),
      if (open(Routes.availability))
        link(
          AppIcons.calendar,
          l.sellerCabinetQuickSchedule,
          Routes.availability,
          subtitle: schedule == null ? null : scheduleSummary(l, schedule.weekly),
        ),
      if (advocate && open(Routes.license))
        link(
          AppIcons.certificate,
          l.sellerCabinetQuickLicense,
          Routes.license,
          subtitle: practice == null ? null : practiceStatusLabel(l, practice.verification),
        ),
      if (open(Routes.experience)) link(AppIcons.experience, l.sellerCabinetQuickExperience, Routes.experience),
      if (advocate && open(Routes.achievements))
        link(AppIcons.trophy, l.sellerCabinetQuickAchievements, Routes.achievements),
      // Ko'rgazma bloki chizilgan bo'lsa uning "Ko'rish ›" i shu sahifani ochadi — qator takrorlanmaydi (2026-11-27).
      if (public == null) link(AppIcons.visibility, l.sellerProfileV3PublicView, Routes.sellerPublicProfile),
    ];

    // 2026-11-27 (B6): "Hisob va xavfsizlik" va "Ilova" guruhlari «Sozlamalar» bilan takrorlanardi — ular ko'k
    // panelning «Sozlamalar» tugmasida (xavfsizlik, kodlar, sessiyalar, til, xabarnomalar — hammasi o'sha yerda).
    // Profilda faqat yordam qoladi ("Xato va takliflar" — tasdiqlanmagan hisobda ham, web kabi).
    final help = <Widget>[
      link(AppIcons.support, l.supportTitle, Routes.support),
      link(AppIcons.lightbulb, l.supportFbTitle, Routes.supportFeedback),
    ];

    final failed = account.hasError && !account.isLoading;
    final top = MediaQuery.paddingOf(context).top;

    // Bo'limlar ketma-ket paydo bo'ladi (40 ms oraliq, ko'pi bilan 6 qadam).
    Widget item(int i, Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
    );

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator.adaptive(
            onRefresh: _refresh,
            edgeOffset: top,
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              // iOS'da kontent shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                FadeSlideIn(
                  child: ProfilePanel(
                    key: _panelKey,
                    name: name,
                    verified: verified,
                    subtitle: subtitle,
                    phone: phone,
                    userId: user.lexgoId,
                    avatarUrl: a?.avatarUrl ?? '',
                    onCamera: _changePhoto,
                    cameraBusy: _photoBusy,
                    footer: failed ? _LoadFailed(onRetry: () => ref.invalidate(sellerAccountProvider)) : null,
                    stats: public == null
                        ? null
                        : ProfileStatsRow(
                            items: [
                              ProfileStat(
                                // Inglizchada o'nlik nuqta ("4.8"), qolgan tillarda vergul ("4,8").
                                value: public.rated
                                    ? (Localizations.localeOf(context).languageCode == 'en'
                                          ? public.rating.toStringAsFixed(1)
                                          : public.rating.toStringAsFixed(1).replaceAll('.', ','))
                                    : l.sellerProfileV3StatNew,
                                label: l.lawyersStatRating,
                                star: public.rated,
                              ),
                              ProfileStat(value: '${public.reviewsCount}', label: l.sellerProfileV3StatReviews),
                              ProfileStat(
                                value: l.sellerProfileV3StatYears(public.experienceYears.round()),
                                label: advocate ? l.lawyersStatAdvocacy : l.sellerProfileV3StatExperience,
                              ),
                            ],
                          ),
                    primaryLabel: l.profileEditTitle,
                    onPrimary: () => openRoute(context, Routes.sellerProfileEdit),
                    secondaryLabel: l.settingsHubTitle,
                    onSecondary: () => openRoute(context, Routes.settings),
                  ),
                ),
                if (public != null) ...[
                  const SizedBox(height: 18),
                  item(1, SellerProfileShowcase(profile: public, advocate: advocate, achievements: achievements)),
                ],
                const SizedBox(height: 18),
                item(1, _Group(children: pro)),
                const SizedBox(height: 18),
                item(2, _Group(children: help)),
                const SizedBox(height: 18),
                item(4, const _LegalGroup()),
                const SizedBox(height: 18),
                item(
                  5,
                  MenuGroup(
                    line: true,
                    children: [
                      ProfileMenuTile(
                        icon: AppIcons.logout,
                        title: l.profileSignOut,
                        destructive: true,
                        onTap: _signOut,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                item(6, const _VersionFooter()),
              ],
            ),
          ),
          // Status bar osti: ko'k panel surilib ketgach — sahifa rangidagi qatlam.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top,
            child: ValueListenableBuilder<bool>(
              valueListenable: _pastPanel,
              builder: (context, past, _) => past
                  ? AnnotatedRegion<SystemUiOverlayStyle>(
                      value: theme.brightness == Brightness.dark
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark,
                      child: ColoredBox(color: theme.scaffoldBackgroundColor),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel ichidagi qator: hisob yozuvini (rasm) o'qib bo'lmadi — "Qayta urinish".
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l.profileLoadError, style: theme.textTheme.bodySmall?.copyWith(color: on)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: on, minimumSize: const Size(48, 48)),
            onPressed: onRetry,
            child: Text(l.commonRetry),
          ),
        ],
      ),
    );
  }
}

/// "Huquqiy va maxfiylik": huquqiy hujjatlar va "Ma'lumotlarimni yuklab
/// olish" (hali yo'q — bosilmaydi, sababi izohda). Mijoz profilidagi bilan
/// bir xil (bo'limlar bir-birini import qilmaydi).
class _LegalGroup extends StatelessWidget {
  const _LegalGroup();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return _Group(
      children: [
        ProfileMenuTile(
          icon: AppIcons.policy,
          color: cs.onSurfaceVariant,
          title: l.profileMenuLegal,
          onTap: () => openRoute(context, Routes.settingsLegal),
        ),
        // 2026-11-27 (B6): hali yo'q imkoniyat — bitta qator, kulrang, bosilmaydi (avval ro'yxat ichida 4 qatorli
        // matn edi). Nusxani so'rash yo'li — «Yordam» guruhida.
        ProfileMenuTile(
          key: const ValueKey('profile-data-download'),
          icon: AppIcons.download,
          color: cs.onSurfaceVariant,
          title: l.profileDataDownloadTitle,
          subtitle: l.profileDataSoon,
        ),
        ProfileMenuTile(
          key: const ValueKey('profile-delete-account'),
          icon: AppIcons.delete,
          title: l.profileDataDeleteButton,
          // Izoh oynaning o'zida (nima o'chadi, nima saqlanadi) — ro'yxatda ortiqcha matn yo'q (2026-11-28).
          destructive: true,
          onTap: () => showAccountDeletionSheet(context),
        ),
      ],
    );
  }
}

/// Sahifa oxiridagi kichik logo va ilova versiyasi.
class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: 0.75,
      child: Column(
        children: [
          const AppLogo.full(height: 22),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context).profileAppVersion(Env.appVersion),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Menyu guruhi — sarlavhasiz oq karta, chiziqli belgili qatorlar (2026-11-28, egasi namunasi).
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => MenuGroup(line: true, children: children);
}
