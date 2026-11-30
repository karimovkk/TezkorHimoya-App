import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_detail_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_details.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_join.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// Biriktirilgan Tezkor so'rov (`GET /urgent-advokat/requests/{id}`) —
/// qatnashchi ko'rinishi; 2026-11-21 (advokat v3 "A") mijozning tasdiqlangan
/// buyurtma sahifasi naqshida (advokatning buyurtma sahifasi bilan bir xil),
/// yuqoridan pastga:
///
/// 1. Xizmat nomi va "Yaratildi: …".
/// 2. Ish kartasi ([UrgentJobCard]): "ISH" va LGT raqami (bosilsa nusxalanadi),
///    mijoz, advokat yo'li 4 qadamda, holat qatori (bir marta) va BITTA
///    och "Chatni ochish" (yopilgan so'rovda — "Chatni ko'rish"; xabarlar
///    hisobga yopiq bo'lsa — yo'q).
/// 3. Kapsulalar: Natija (bo'lsa, ochiq), So'rov tafsilotlari (mijoz so'rovi,
///    yashirilgan telefon, fayllar), Jarayon tarixi.
/// 4. Pastda yopishgan BITTA bosqich amali: "Uchrashuvga kirish" (qo'ng'iroq
///    ochilgan bo'lsa), chat konsultatsiyasi jarayonida — "Chatni yakunlash"
///    (xulosa — pastki oynada). Bosqich amali bo'lmasa, chat kartada asosiy
///    tugma bo'ladi.
///
/// Sarlavha ostida "Faqat ko'rish: so'rovni Tezkor Himoya operatori
/// boshqaradi" (`can_manage = false` — tashqi advokat qatnashchi; 2026-11-23,
/// web `UrgentAssignedPanel` — `readOnly`). Uchrashuv va chat mantig'i
/// o'zgarmagan.
///
/// Holatlar: `urgent_jobs` yopiq — qulf (so'rov yuborilmaydi); 401/403/404/
/// 405/501 — "mavjud emas"; boshqa xato — "Qayta urinish". `urgent_advokat.*`
/// hodisalarida o'zi yangilanadi; pastga tortib yangilash.
///
/// Web: `components/portal/UrgentAssignedPanel.tsx` (`AssignedDetail`),
/// `components/chat/SecureChat.tsx` (`completeChat`).
class AssignedUrgentScreen extends ConsumerStatefulWidget {
  const AssignedUrgentScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<AssignedUrgentScreen> createState() => _AssignedUrgentScreenState();
}

class _AssignedUrgentScreenState extends ConsumerState<AssignedUrgentScreen> {
  bool _completing = false;

  /// Server bu qatnashchiga chatni yakunlashga ruxsat bermadi (403): tugma
  /// yashiriladi — qayta urinish baribir 403 (web `refuse("complete")`).
  bool _completeRefused = false;

  Future<void> _refresh() async {
    try {
      await ref.read(assignedUrgentDetailProvider(widget.requestId).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Chat konsultatsiyasini yakunlash: xulosa (ixtiyoriy) pastki oynada →
  /// `POST /urgent-advokat/requests/{id}/chat/complete`. 409 — allaqachon
  /// yakunlangan (muvaffaqiyat); 403 — oyna yopiladi, tugma yashiriladi va
  /// sababi qisqa xabarda; 422 `summary` — maydon ostida.
  Future<void> _completeChat() async {
    if (_completing) return;
    final l = AppLocalizations.of(context);
    final notifier = ref.read(assignedUrgentDetailProvider(widget.requestId).notifier);
    setState(() => _completing = true);
    ApiError? refused;
    final done = await showReasonSheet(
      context,
      icon: AppIcons.duoChatText,
      title: l.sellerWorkUrgentCompleteChat,
      lead: l.sellerWorkUrgentCompleteConfirm,
      label: l.sellerWorkUrgentCompleteSummary,
      hint: l.sellerWorkUrgentCompleteSummaryPh,
      helper: l.sellerWorkV3Optional,
      maxLength: 2000,
      confirmLabel: l.sellerWorkUrgentCompleteChat,
      busyLabel: l.sellerWorkV3Completing,
      keepLabel: l.commonBack,
      textErrorKeys: const ['summary'],
      submit: (_, text) => notifier.completeChat(text),
      onError: (e) {
        if (e is ApiError && e.isForbidden) {
          refused = e;
          return true;
        }
        return false;
      },
    );
    if (!mounted) return;
    final refusal = refused;
    setState(() {
      _completing = false;
      if (refusal != null) _completeRefused = true;
    });
    if (refusal != null) {
      showSnack(context, workRefusalText(context, refusal, l.commonForbidden));
    } else if (done == true) {
      showSnack(context, l.sellerWorkUrgentCompleted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final visible = visibleWorkSections(ref.watch(sessionProvider)).contains(WorkSection.urgent);
    AssignedUrgent? request;
    Widget body;
    if (!visible) {
      body = EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkUrgentUnavailable);
    } else {
      final value = ref.watch(assignedUrgentDetailProvider(widget.requestId));
      if (value.isLoading && !value.hasValue) {
        body = const CaseDetailSkeleton();
      } else if (value.hasError && !value.hasValue) {
        body = urgentUnavailable(value.error)
            ? EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkUrgentUnavailable)
            : ErrorView(
                error: value.error,
                onRetry: () => ref.invalidate(assignedUrgentDetailProvider(widget.requestId)),
              );
      } else {
        request = value.requireValue;
        body = _body(context, request);
      }
    }
    final stage = request == null ? null : _stage(context, request);
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerWorkV3UrgentPageTitle, maxLines: 1)),
      ),
      body: body,
      bottomNavigationBar: stage == null ? null : SellerBottomPanel(child: stage),
    );
  }

  /// Pastda yopishgan BITTA bosqich amali: uchrashuvga kirish yoki chat
  /// konsultatsiyasini yakunlash; yopilgan so'rovda — yo'q.
  Widget? _stage(BuildContext context, AssignedUrgent r) {
    final l = AppLocalizations.of(context);
    if (UrgentJobView.closed(r)) return null;
    if (UrgentRules.joinable(r)) return UrgentJoinButton(request: r);
    if (UrgentRules.canCompleteChat(r) && !_completeRefused) {
      return WideButton(
        label: l.sellerWorkUrgentCompleteChat,
        icon: AppIcons.checks,
        busy: _completing,
        onPressed: _completing ? null : _completeChat,
      );
    }
    return null;
  }

  Widget _body(BuildContext context, AssignedUrgent r) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final closed = UrgentJobView.closed(r);
    final room = r.secureChatRoomId;
    final peers = UrgentJobView.peersOf(r, ref.read(sessionProvider).user?.id ?? '');
    // Kartada BITTA chat tugmasi: pastda bosqich amali bo'lsa — och (ikkinchi
    // darajali), bo'lmasa — asosiy; yopilgan so'rovda — faqat o'qish uchun.
    final chat = room.isNotEmpty && workChatsOpen(ref)
        ? WideButton(
            label: closed ? l.sellerWorkViewChat : l.sellerWorkOpenChat,
            icon: AppIcons.chat,
            kind: closed || _stage(context, r) != null ? WideButtonKind.tonal : WideButtonKind.primary,
            onPressed: () => openWorkChat(context, room),
          )
        : null;
    final sections = <(String, Widget)>[
      (
        'title',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CasePageTitle(
              title: UrgentJobView.kind(l, r),
              subtitle: r.createdAt == null ? '' : l.sellerWorkV3CreatedAt(formatDateTime(r.createdAt)),
            ),
            if (!r.canManage) ...[
              const SizedBox(height: 8),
              CaseNote(icon: AppIcons.visibility, text: l.aiWorkReadOnly),
            ],
          ],
        ),
      ),
      (
        'card',
        UrgentJobCard(
          request: r,
          detail: true,
          footer: [
            UrgentJobStateBar(request: r),
            // Web: yaqinlashayotgan uchrashuvda guruhdagi boshqa advokatlar.
            if (!closed && UrgentRules.upcoming(r) && peers.isNotEmpty)
              CaseNote(icon: AppIcons.people, text: l.sellerWorkUrgentPanelOthers(peers.join(', '))),
            // Uchrashuv belgilangan, lekin hali ochilmagan (web: tugma o'rnida izoh).
            if (!closed && UrgentRules.upcoming(r) && !UrgentRules.joinable(r))
              CaseNote(text: l.sellerWorkUrgentJoinPending),
            ?chat,
          ],
        ),
      ),
      if (r.resultSummary.isNotEmpty)
        (
          'result',
          InfoCapsule(
            icon: AppIcons.documentDone,
            title: l.sellerWorkUrgentResult,
            initiallyOpen: true,
            child: UrgentJobResult(request: r),
          ),
        ),
      (
        'details',
        InfoCapsule(
          icon: AppIcons.document,
          title: l.sellerWorkV3UrgentDetails,
          summary: UrgentJobDetails.summary(l, r),
          child: UrgentJobDetails(request: r),
        ),
      ),
      (
        'history',
        InfoCapsule(
          icon: AppIcons.history,
          title: l.sellerWorkV3History,
          summary: UrgentJobHistory.summary(l, r),
          child: UrgentJobHistory(request: r),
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
