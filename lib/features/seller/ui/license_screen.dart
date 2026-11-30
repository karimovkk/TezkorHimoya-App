import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/advocate_practice.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/practice_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Guvohnoma" (faqat advokat; 2026-11-21, mijozning buyurtma sahifasi
/// naqshida): tepada karta — "Advokat guvohnomasi", holat qatori (ko'k /
/// kulrang / qizil; tasdiqlanganda o'ngda staj "X yil Y oy"), operator izohi
/// (iqtibos) va qisqa tushuntirish; ostida ochiladigan kapsulalar —
/// guvohnoma ma'lumotlari, to'xtatilish davrlari, huquqiy asos. Bitta amal
/// pastda: yuklash / qayta yuborish / yangi guvohnoma (tekshiruvda — yo'q).
///
/// Ma'lumot — `GET /marketplace/me/advocate-practice` (stajni faqat backend
/// hisoblaydi); forma — alohida sahifa ([openLicenseForm]: fayl → dastur
/// o'qiydi → tekshirish → yuborish; qayta yuborishda `source_id`).
class LicenseScreen extends ConsumerWidget {
  const LicenseScreen({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref, AdvocatePractice p) async {
    final l = AppLocalizations.of(context);
    final sent = await openLicenseForm(context, sourceId: p.resubmitSourceId);
    if (sent == true && context.mounted) {
      ref.invalidate(practiceProvider);
      await showDoneSheet(context, title: l.sellerCabinetLicDoneTitle, text: l.sellerCabinetReviewDoneText);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final advocate = ref.watch(sessionProvider.select((s) => s.user?.appRole == AppRole.advocate));
    final async = advocate ? ref.watch(practiceProvider) : null;
    final p = async?.value;
    Widget? bar;
    if (p != null && !p.pending) {
      final (label, kind) = switch (p.verification) {
        PracticeStatus.approved => (l.sellerCabinetPracticeReupload, WideButtonKind.secondary),
        PracticeStatus.notSubmitted => (l.sellerCabinetPracticeUpload, WideButtonKind.primary),
        _ => (l.sellerCabinetPracticeResubmit, WideButtonKind.primary),
      };
      bar = CabinetBottomBar(
        child: WideButton(label: label, kind: kind, icon: AppIcons.upload, onPressed: () => _start(context, ref, p)),
      );
    }
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerCabinetQuickLicense)),
      bottomNavigationBar: bar,
      body: async == null
          ? EmptyView(icon: AppIcons.duoLock, message: l.sellerCabinetAdvocateOnly)
          : AsyncView<AdvocatePractice>(
              value: async,
              onRetry: () => ref.invalidate(practiceProvider),
              loading: const CardListSkeleton(count: 2),
              data: (p) => RefreshIndicator.adaptive(
                onRefresh: () => ref.refresh(practiceProvider.future),
                child: _PracticeBody(practice: p),
              ),
            ),
    );
  }
}

class _PracticeBody extends StatelessWidget {
  const _PracticeBody({required this.practice});

  final AdvocatePractice practice;

  static DateTime? _day(String ymd) => ymd.isEmpty ? null : DateTime.tryParse(ymd);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = practice;
    final period = practiceYearsLabel(l, years: p.activeYears, days: p.activeDays);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final turned = p.verification == PracticeStatus.rejected || p.verification == PracticeStatus.changesRequested;
    final (icon, text, tone) = switch (p.verification) {
      PracticeStatus.approved => (AppIcons.sealCheckFill, l.sellerProfileV3LicApprovedText, StateBarTone.info),
      PracticeStatus.pendingReview => (AppIcons.hourglass, l.sellerProfileV3ReviewPendingText, StateBarTone.info),
      PracticeStatus.changesRequested => (AppIcons.editNote, l.sellerProfileV3LicChangesText, StateBarTone.info),
      PracticeStatus.rejected => (AppIcons.cancel, l.sellerProfileV3LicRejectedText, StateBarTone.danger),
      PracticeStatus.notSubmitted => (AppIcons.upload, l.sellerProfileV3LicNotSubmittedText, StateBarTone.neutral),
      _ => (AppIcons.info, '', StateBarTone.neutral),
    };

    final facts = <(String, String)>[
      // Staj "11 yil 11 oy" ko'rinishida; kun hisoblagichlari yo'q (to'xtatilgan
      // kunlar — "To'xtatilish davrlari" kapsulasida).
      if (period != null) (l.sellerCabinetStatAdvocacy, period),
      if (p.statusStartedAt.isNotEmpty) (l.sellerCabinetPracticeStartedAt, formatDate(_day(p.statusStartedAt))),
      if (p.verifiedAt != null) (l.sellerCabinetVerifiedAt, formatDate(p.verifiedAt)),
      if (p.certificateNumber.isNotEmpty) (l.sellerCabinetLicCertificateNumber, p.certificateNumber),
      if (p.issuingAuthority.isNotEmpty) (l.sellerCabinetLicIssuingAuthority, p.issuingAuthority),
    ];
    final suspendedTotal = p.suspensions.fold<num>(0, (s, x) => s + (x.days ?? 0));

    final sections = <Widget>[
      AppCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconTile(icon: AppIcons.certificate, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: FitText(
                    l.sellerCabinetLicFlowTitle,
                    minScale: 0.6,
                    style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            StateBar(
              icon: icon,
              title: practiceStatusLabel(l, p.verification),
              text: text,
              time: p.approved ? (period ?? '') : '',
              tone: tone,
            ),
            if (turned && p.latestReason.isNotEmpty) ...[
              const SizedBox(height: 12),
              QuoteBlock(p.latestReason, label: l.sellerProfileV3OperatorNote),
            ],
            const SizedBox(height: 12),
            Text(l.sellerCabinetPracticeLead, style: muted),
          ],
        ),
      ),
      if (facts.isNotEmpty)
        InfoCapsule(
          icon: AppIcons.idCard,
          title: l.sellerCabinetLicSecData,
          summary: p.certificateNumber.isNotEmpty ? p.certificateNumber : (period ?? ''),
          initiallyOpen: true,
          child: _Facts(facts: facts),
        ),
      if (p.suspensions.isNotEmpty)
        InfoCapsule(
          icon: AppIcons.pauseCircle,
          title: l.sellerCabinetSuspensions,
          summary: [
            l.sellerProfileV3PeriodsN(p.suspensions.length),
            if (suspendedTotal > 0) l.sellerCabinetDaysN(suspendedTotal.round()),
          ].join(' · '),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, s) in p.suspensions.indexed) ...[
                if (i > 0) Divider(height: 20, color: cs.outlineVariant.withValues(alpha: 0.6)),
                Text(
                  [
                    formatDate(_day(s.startedAt)),
                    s.endedAt.isEmpty ? l.sellerCabinetSuspOpen : formatDate(_day(s.endedAt)),
                  ].join(' — '),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (s.days != null || s.reason.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (s.days != null) l.sellerCabinetDaysN(s.days!.round()),
                      if (s.reason.isNotEmpty) s.reason,
                    ].join(' · '),
                    style: muted,
                  ),
                ],
              ],
            ],
          ),
        ),
      if (p.legalBasis.isNotEmpty)
        InfoCapsule(
          icon: AppIcons.gavel,
          title: l.sellerCabinetLegalBasis,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(p.legalBasis, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
              if (p.suspensionExcluded) ...[const SizedBox(height: 8), Text(l.sellerCabinetSuspExcluded, style: muted)],
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(AppIcons.lock, size: 14, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(l.sellerCabinetPracticeOnlyBackend, style: muted)),
          ],
        ),
      ),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        for (final (i, s) in sections.indexed) ...[
          if (i > 0) SizedBox(height: i == 1 ? 16 : 10),
          FadeSlideIn(
            delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
            child: s,
          ),
        ],
      ],
    );
  }
}

/// Kapsula ichidagi "nom — qiymat" qatorlari (nom kulrang, qiymat ostida qalin).
class _Facts extends StatelessWidget {
  const _Facts({required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, f) in facts.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          Text(f.$1, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(f.$2, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }
}
