import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_filters.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_live.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievements_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/achievement_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_locked_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_page.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_skeleton.dart';

export 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_filters.dart'
    show AchievementFilter, achievementMatches;

/// Advokatning "Kasbiy yutuqlar"i (`/marketplace/me/achievements`; 2026-11-24
/// — web `AchievementsPanel` bilan to'liq teng, dizayni ilova uslubida):
///
/// - tepada glifli bosh (kubok, nom, bir gap), sarlavha surilganda `AppBar` ga;
/// - holat kapsulalari BITTA qatorda, birinchisi «Hammasi» va kirishda u
///   tanlangan (faqat yozuvi bor holatlar; bitta holat bo'lsa — filtr yo'q);
///   filtr almashganda kartalar silliq almashadi (`FilterSwitcher`);
/// - kartalar ([AchievementCard]), bo'sh holat — glifli karta, "Ko'proq
///   yuklash" (50 tadan);
/// - jonli hodisalar (dastur tekshirdi, qaror chiqdi, tekshiruvchi chat
///   ochdi) — qisqa xabar va ro'yxat qayta o'qiladi;
/// - pastda bitta asosiy amal — "Yutuq qo'shish" (forma sozlamasi hali
///   kelmagan bo'lsa — kutib, keyin ochadi; xatoda — xabar).
///
/// Yurist yoki backend 403 (web `denied`) — qulf kartasi, qo'shish yo'q.
class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  AchievementFilter _filter = AchievementFilter.all;

  /// Forma sozlamasi kutilmoqda ("Yutuq qo'shish" bosilgan).
  bool _opening = false;

  /// Forma ochiq (ikkinchi bosish yangi forma ochmaydi).
  bool _formOpen = false;

  static bool _denied(Object? e) => e is ApiError && e.isForbidden;

  /// Forma sozlamasi: yuklangan bo'lsa — darhol, aks holda kutiladi (xatodan
  /// keyin — qayta so'raladi).
  Future<AchievementConfig?> _config() async {
    final ready = ref.read(achievementConfigProvider).value;
    if (ready != null) return ready;
    if (ref.read(achievementConfigProvider).hasError) ref.invalidate(achievementConfigProvider);
    setState(() => _opening = true);
    try {
      return await ref.read(achievementConfigProvider.future);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
      return null;
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _open({Achievement? source}) async {
    if (_opening || _formOpen) return;
    final l = AppLocalizations.of(context);
    final cfg = await _config();
    if (cfg == null || !mounted) return;
    _formOpen = true;
    try {
      final sent = await openAchievementForm(context, config: cfg, source: source);
      if (sent == true && mounted) {
        await showDoneSheet(context, title: l.sellerCabinetAchDoneTitle, text: l.sellerCabinetReviewDoneText);
      }
    } finally {
      _formOpen = false;
    }
  }

  Future<void> _more() async {
    try {
      await ref.read(achievementsProvider.notifier).loadMore();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _refresh() {
    if (ref.read(achievementConfigProvider).hasError) ref.invalidate(achievementConfigProvider);
    return ref.refresh(achievementsProvider.future);
  }

  String _liveText(AppLocalizations l, String kind) => switch (kind) {
    'ai_analysis_completed' => l.sellerMeritsAchLiveAi,
    'review_chat_opened' => l.sellerMeritsAchLiveChat,
    _ => l.sellerMeritsAchLiveReviewed,
  };

  String _filterLabel(AppLocalizations l, AchievementFilter f) => switch (f) {
    AchievementFilter.approved => l.sellerCabinetSumApproved,
    AchievementFilter.pending => l.sellerCabinetSumPending,
    AchievementFilter.returned => l.sellerProfileV3FilterReturned,
    AchievementFilter.all => l.commonAll,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final advocate = ref.watch(sessionProvider.select((s) => s.user?.appRole == AppRole.advocate));
    final hero = FormHero(image: MeritGlyphs.trophy, title: l.sellerMeritsAchTitle, lead: l.sellerCabinetAchLead);
    if (!advocate) {
      return MeritPage(
        title: l.sellerCabinetQuickAchievements,
        hero: hero,
        children: [MeritLockedCard(text: l.sellerCabinetAchAdvocateOnly)],
      );
    }
    ref.listen(achievementLiveProvider, (_, next) {
      final e = next.value;
      if (e != null) showSnack(context, _liveText(l, e.kind));
    });
    // Ekran ochiq ekan, sozlama va kategoriyalar tirik turadi (forma va kartalar uchun).
    final cfg = ref.watch(achievementConfigProvider);
    final cats = ref.watch(serviceCategoriesProvider).value ?? const <ServiceCategory>[];
    final async = ref.watch(achievementsProvider);
    final denied = _denied(async.error) || _denied(cfg.error);
    final bottom = denied
        ? null
        : FormSaveBar(
            label: l.sellerCabinetAchAdd,
            icon: AppIcons.add,
            state: _opening ? FormSaveState.busy : FormSaveState.idle,
            onPressed: () => _open(),
          );

    if (denied) {
      return MeritPage(
        title: l.sellerCabinetQuickAchievements,
        hero: hero,
        children: [MeritLockedCard(text: l.sellerCabinetAchAdvocateOnly)],
      );
    }
    final state = async.value;
    if (state == null) {
      if (async.hasError) {
        return MeritPage(
          title: l.sellerCabinetQuickAchievements,
          hero: hero,
          bottom: bottom,
          onRefresh: _refresh,
          children: [ErrorView(error: async.error, onRetry: () => ref.invalidate(achievementsProvider))],
        );
      }
      return Scaffold(
        appBar: AppBar(actions: const [HelpAction()]),
        bottomNavigationBar: bottom,
        body: const MeritSkeleton(),
      );
    }
    return _list(l, state, hero, bottom, cfg.value, cats);
  }

  Widget _list(
    AppLocalizations l,
    AchievementsState s,
    Widget hero,
    Widget? bottom,
    AchievementConfig? cfg,
    List<ServiceCategory> cats,
  ) {
    final present = achievementFiltersPresent(s.groups);
    // Yozuvi yo'q holat tanlab qolmaydi (masalan, yagona qaytarilgani tuzatildi).
    final filter = present.contains(_filter) ? _filter : AchievementFilter.all;
    final shown = s.groups.where((g) => achievementMatches(g, filter)).toList();
    // Hammasi yuklanmagan bo'lsa holat sonlari chala — faqat jami.
    int? count(AchievementFilter f) => s.hasMore ? null : s.groups.where((g) => achievementMatches(g, f)).length;
    final total = s.total > s.groups.length ? s.total : s.groups.length;

    final Widget content;
    if (s.groups.isEmpty) {
      content = MeritEmptyCard(
        icon: AppIcons.duoTrophy,
        title: l.sellerCabinetAchEmptyTitle,
        text: l.sellerCabinetAchEmptyText,
        // Qaysi bosqichdagi natija qo'shiladi — to'rt bosqich glifi (bosh qismdagi kubok takrorlanmaydi).
        glyphs: [
          for (final s in const ['pre_investigation', 'inquiry', 'preliminary_investigation', 'court'])
            MeritGlyphs.stage(s),
        ],
      );
    } else if (shown.isEmpty) {
      content = MeritEmptyCard(icon: AppIcons.duoSearch, title: l.sellerCabinetAchEmptyFiltered);
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, g) in shown.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            AchievementCard(
              key: ValueKey(g.rootId),
              group: g,
              config: cfg,
              categories: cats,
              onRevise: achievementCanRevise(g) ? () => _open(source: achievementReviseSource(g)) : null,
            ),
          ],
        ],
      );
    }
    return MeritPage(
      title: l.sellerCabinetQuickAchievements,
      hero: hero,
      bottom: bottom,
      onRefresh: _refresh,
      filter: present.length > 1
          ? CapsuleFilterBar<AchievementFilter>(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              semanticLabel: l.sellerMeritsAchFilterLabel,
              items: [
                CapsuleFilter(value: AchievementFilter.all, label: l.commonAll, count: total),
                for (final f in present) CapsuleFilter(value: f, label: _filterLabel(l, f), count: count(f)),
              ],
              value: filter,
              onChanged: (f) => setState(() => _filter = f),
            )
          : null,
      children: [
        FilterSwitcher(filterKey: filter, child: content),
        if (s.hasMore) ...[
          const SizedBox(height: 16),
          InlineAction(
            label: l.commonLoadMore,
            icon: AppIcons.arrowDown,
            chevron: false,
            expand: true,
            busy: s.loadingMore,
            onPressed: _more,
          ),
        ],
      ],
    );
  }
}
