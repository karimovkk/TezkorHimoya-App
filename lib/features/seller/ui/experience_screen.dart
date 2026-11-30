import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_live.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/experience_list.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/experience_kind_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_page.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_section_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_skeleton.dart';

/// "Ish tajribasi" (`/marketplace/me/experience`; 2026-11-24 — web
/// `ExperiencePanel` ikkala turi bilan teng, dizayni ilova uslubida):
///
/// - tepada glifli bosh (portfel, nom, ikki qisqa gap);
/// - advokatda ikki bo'lim — "Advokatlik faoliyati" (soha bo'yicha;
///   reytingga ta'sir qiladi) va "Advokatlikdan oldingi faoliyat" (davlat
///   idorasi yoki kompaniya; advokatlik tajribasiga qo'shilmaydi). Kapsulalar
///   bitta qatorda: «Hammasi» birinchi va kirishda u tanlangan — ikkala
///   bo'lim ham ko'rinadi; bo'lim tanlansa faqat u (silliq almashadi);
///   bo'sh bo'lim — glifli kichik karta;
/// - yuristda — faqat soha bo'yicha tajriba (kapsulasiz);
/// - kartalar ([ExperienceList]): tarix oynasi, tahrirlash (yangi versiya),
///   tekshiruvdagisini bekor qilish (pastdan tasdiq), tuzatib qayta yuborish;
/// - jonli qaror va tekshiruv chati — qisqa xabar, ro'yxat qayta o'qiladi;
/// - pastda bitta asosiy amal: «Hammasi»da — qaysi turini so'raydigan oyna,
///   bo'lim tanlanganda — o'sha turning formasi.
class ExperienceScreen extends ConsumerStatefulWidget {
  const ExperienceScreen({super.key});

  @override
  ConsumerState<ExperienceScreen> createState() => _ExperienceScreenState();
}

class _ExperienceScreenState extends ConsumerState<ExperienceScreen> {
  String _view = experienceAllKinds;
  bool _busy = false;

  /// Forma ochiq (ikkinchi bosish yangi forma ochmaydi).
  bool _formOpen = false;

  Future<void> _open(String kind, {ExperienceItem? source}) async {
    if (_formOpen) return;
    final l = AppLocalizations.of(context);
    _formOpen = true;
    try {
      final sent = await openExperienceForm(context, kind: kind, source: source);
      if (sent == true && mounted) {
        await showDoneSheet(context, title: l.sellerCabinetExpSent, text: l.sellerCabinetReviewDoneText);
      }
    } finally {
      _formOpen = false;
    }
  }

  Future<void> _add(bool advocate) async {
    if (!advocate) return _open(ExperienceItem.categoryKind);
    if (_view != experienceAllKinds) return _open(_view);
    final kind = await showExperienceKindSheet(context);
    if (kind != null && mounted) await _open(kind);
  }

  Future<void> _cancel(String id) async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.duoWarning,
            title: l.sellerProfileV3ExpCancelTitle,
            lead: l.sellerProfileV3ExpCancelText,
            danger: true,
            confirmLabel: l.sellerCabinetExpCancelPending,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(experienceProvider.notifier).cancel(id);
      if (mounted) showSnack(context, l.sellerCabinetExpCancelled);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final advocate = ref.watch(sessionProvider.select((s) => s.user?.appRole == AppRole.advocate));
    ref.listen(experienceLiveProvider, (_, next) {
      final e = next.value;
      if (e == null) return;
      showSnack(context, e.kind == 'review_chat_opened' ? l.sellerMeritsExpLiveChat : l.sellerMeritsExpLiveReviewed);
    });
    // Kartalardagi soha va yo'nalish nomlari uchun ro'yxatlar tirik turadi.
    ref.watch(serviceCategoriesProvider);
    ref.watch(categoryTreeProvider);
    final view = advocate ? _view : ExperienceItem.categoryKind;
    final bottom = FormSaveBar(
      label: view == ExperienceItem.preAdvocateKind ? l.sellerCabinetPreAdd : l.sellerCabinetExpAdd,
      icon: AppIcons.add,
      onPressed: () => _add(advocate),
    );
    final hero = FormHero(image: MeritGlyphs.briefcase, title: l.sellerMeritsExpTitle, lead: l.sellerMeritsExpLead);
    final async = ref.watch(experienceProvider);
    final all = async.value;
    if (all == null) {
      if (async.hasError) {
        return MeritPage(
          title: l.sellerCabinetQuickExperience,
          hero: hero,
          bottom: bottom,
          onRefresh: () => ref.refresh(experienceProvider.future),
          children: [ErrorView(error: async.error, onRetry: () => ref.invalidate(experienceProvider))],
        );
      }
      return Scaffold(
        appBar: AppBar(actions: const [HelpAction()]),
        bottomNavigationBar: bottom,
        body: const MeritSkeleton(),
      );
    }

    final category = all.where((g) => g.kind == ExperienceItem.categoryKind).toList();
    final pre = advocate ? all.where((g) => g.kind == ExperienceItem.preAdvocateKind).toList() : <ExperienceGroup>[];

    Widget cards(List<ExperienceGroup> groups) => ExperienceList(
      groups: groups,
      busy: _busy,
      onEdit: (item) => _open(item.kind, source: item),
      onCancel: _cancel,
    );

    final Widget content;
    if (!advocate) {
      content = category.isEmpty
          ? MeritEmptyCard(
              icon: AppIcons.duoBriefcase,
              title: l.sellerCabinetExpEmptyTitle,
              text: l.sellerCabinetExpEmptyText,
            )
          : cards(category);
    } else {
      Widget section(String kind) {
        final isPre = kind == ExperienceItem.preAdvocateKind;
        final groups = isPre ? pre : category;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MeritSectionHeader(
              image: isPre ? MeritGlyphs.history : MeritGlyphs.medal,
              title: isPre ? l.sellerMeritsExpPreSection : l.sellerMeritsExpCategorySection,
              count: groups.isEmpty ? null : groups.length,
              caption: isPre ? l.sellerMeritsExpPreNote : l.sellerMeritsExpCategoryNote,
            ),
            const SizedBox(height: 12),
            if (groups.isEmpty)
              MeritEmptyCard(
                icon: isPre ? AppIcons.duoBuildings : AppIcons.duoBriefcase,
                title: isPre ? l.sellerCabinetPreEmptyTitle : l.sellerCabinetExpEmptyTitle,
                // Bo'lim izohi tepada — kartada faqat qisqa yo'l-yo'riq.
                text: l.sellerMeritsEmptyHint,
                compact: true,
              )
            else
              cards(groups),
          ],
        );
      }

      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (view != ExperienceItem.preAdvocateKind) section(ExperienceItem.categoryKind),
          if (view == experienceAllKinds) const SizedBox(height: 26),
          if (view != ExperienceItem.categoryKind) section(ExperienceItem.preAdvocateKind),
        ],
      );
    }

    return MeritPage(
      title: l.sellerCabinetQuickExperience,
      hero: hero,
      bottom: bottom,
      onRefresh: () => ref.refresh(experienceProvider.future),
      // Kapsulalar faqat advokatda va yozuv bo'lganda (bo'sh sahifada — ikkala bo'lim kartasi).
      filter: advocate && all.isNotEmpty
          ? CapsuleFilterBar<String>(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              semanticLabel: l.sellerMeritsExpFilterLabel,
              items: [
                CapsuleFilter(value: experienceAllKinds, label: l.commonAll, count: category.length + pre.length),
                CapsuleFilter(
                  value: ExperienceItem.categoryKind,
                  label: l.sellerCabinetExpTabCategory,
                  count: category.length,
                ),
                CapsuleFilter(
                  value: ExperienceItem.preAdvocateKind,
                  label: l.sellerCabinetExpTabPre,
                  count: pre.length,
                ),
              ],
              value: view,
              onChanged: (v) => setState(() => _view = v),
            )
          : null,
      children: [FilterSwitcher(filterKey: view, child: content)],
    );
  }
}
