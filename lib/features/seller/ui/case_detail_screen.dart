import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_edit_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_links.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_order_history.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';

/// Ish sahifasi (2026-11-21, advokat v3 "A") — mijozning tasdiqlangan
/// buyurtma sahifasi naqshida, yuqoridan pastga:
///
/// 1. Ish turi (sarlavha).
/// 2. Ish kartasi ([CaseJobCard]): "ISH" va raqam (bosilsa nusxalanadi),
///    mijoz, holat qatori (holat va bosqich, muddat, qolgan vaqt — o'tib
///    ketsa qizil), keyingi qadam va bitta asosiy amal — "Holat va bosqichni
///    yangilash" (pastki oyna, [showCaseEditSheet]). Ruxsat yo'q (403) — tugma
///    o'rnida izoh.
/// 3. Kapsulalar: Ish tafsilotlari (tavsif — bo'lsa, ochiq), "Majlis, vazifa
///    va fayllar" ([CaseLinksSection]: sud majlisini qo'shish, vazifa qo'shish,
///    ish vazifalari, ish fayllari — hisob ochmaydiganlari yo'q), AI vositalari
///    (2026-11-23: xulosa, xronologiya, yetishmayotgan hujjatlar, mijozga
///    savollar, versiyalar — [CaseAiTools]; "TH AI'dan so'rash"), Bog'langan
///    buyurtma (holat tarixi va advokatning keyingi qadamlari).
/// 4. Sarlavhada "TH AI" ([WorkAiButton]) — TH AI shu ish bilan
///    (`legal_case`, `lawyer_case_detail`).
///
/// Alohida GET yo'q (web ham chaqirmaydi): ma'lumot `GET /lawyers/me/cases`
/// qatoridan; saqlash — `PATCH /cases/{id}`. Holat bir marta ko'rsatiladi.
///
/// Web: `components/portal/CaseManageModal.tsx`, `OrderStatusPanel.tsx`.
class CaseDetailScreen extends ConsumerStatefulWidget {
  const CaseDetailScreen({super.key, required this.caseId});

  final String caseId;

  @override
  ConsumerState<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends ConsumerState<CaseDetailScreen> {
  /// Saqlashga ruxsat yo'q (403) — ish faqat o'qish uchun.
  bool _denied = false;

  Future<void> _refresh() async {
    try {
      await ref.read(casesProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _edit(SellerCase c) async {
    final result = await showCaseEditSheet(context, item: c);
    if (!mounted || result == null) return;
    final (kind, message) = result;
    if (kind == CaseEditResult.denied) setState(() => _denied = true);
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final visible = casesVisible(ref.watch(sessionProvider));
    Widget body;
    SellerCase? found;
    if (!visible) {
      body = EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkNotAvailable);
    } else {
      final value = ref.watch(casesProvider);
      if (value.isLoading && !value.hasValue) {
        body = const CaseDetailSkeleton();
      } else if (value.hasError && !value.hasValue) {
        body = ErrorView(error: value.error, onRetry: () => ref.invalidate(casesProvider));
      } else {
        final s = value.requireValue;
        final c = found = s.byId(widget.caseId);
        body = c == null
            ? EmptyView(icon: AppIcons.duoSearch, message: l.sellerWorkCaseNotFound)
            : _body(context, c, s.clientOf(c));
      }
    }
    final c = found;
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerWorkV3CaseTitle, maxLines: 1)),
        actions: [
          if (c != null) WorkAiButton(route: aiRouteOf(l, c)),
          const HelpAction(),
        ],
      ),
      body: body,
    );
  }

  /// TH AI shu ish bilan (web `CaseManageModal` — `lawyer_case_detail`,
  /// `legal_case`, nomi "raqam · tur", holati).
  static String aiRouteOf(AppLocalizations l, SellerCase c) => lawyerAiAboutRoute(
    pageId: 'lawyer_case_detail',
    entityType: 'legal_case',
    entityId: c.id,
    title: [CaseJobCard.numberOf(c), CaseJobCard.titleOf(l, c)].where((s) => s.isNotEmpty).join(' · '),
    context: {'status': c.status},
  );

  Widget _body(BuildContext context, SellerCase c, String clientName) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final links = CaseLinksSection.linksOf(l, ref.watch(sessionProvider), c.id);
    final sections = <(String, Widget)>[
      ('title', CasePageTitle(title: CaseJobCard.titleOf(l, c))),
      (
        'card',
        CaseJobCard(
          item: c,
          clientName: clientName,
          detail: true,
          footer: [
            if (_denied)
              CaseNote(icon: AppIcons.lock, text: l.sellerWorkCaseReadOnly)
            else
              WideButton(label: l.sellerWorkV3CaseUpdate, icon: AppIcons.edit, onPressed: () => _edit(c)),
          ],
        ),
      ),
      if (c.description.isNotEmpty)
        (
          'details',
          InfoCapsule(
            icon: AppIcons.document,
            title: l.sellerWorkV3CaseDetails,
            initiallyOpen: true,
            child: Text(c.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45)),
          ),
        ),
      if (links.isNotEmpty) ('links', CaseLinksSection(links: links)),
      if (c.id.isNotEmpty)
        (
          'ai',
          InfoCapsule(
            icon: AppIcons.aiFill,
            title: l.aiWorkCaseTools,
            summary: l.aiWorkCaseToolsSummary,
            child: CaseAiTools(caseId: c.id, aiRoute: aiRouteOf(l, c)),
          ),
        ),
      if (c.orderId.isNotEmpty)
        (
          'order',
          InfoCapsule(
            icon: AppIcons.history,
            title: l.sellerWorkV3CaseOrder,
            summary: l.sellerWorkV3CaseOrderSummary,
            child: CaseOrderHistory(orderId: c.orderId),
          ),
        ),
    ];
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        children: [
          for (var i = 0; i < sections.length; i++)
            KeyedSubtree(
              key: ValueKey(sections[i].$1),
              child: Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : (i == 1 ? 14 : (i == 2 ? 12 : 10))),
                child: FadeSlideIn(
                  delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
                  child: sections[i].$2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
