import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_duration.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';

/// Advokat ishlari ekranlari uchun holat va kod matnlari. Noma'lum qiymat
/// odam o'qiydigan ko'rinishga keltiriladi (xom kod ko'rsatilmaydi).
abstract final class WorkLabels {
  /// `on_hold` → `On hold`.
  static String humanize(String slug) {
    final s = slug.trim().replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Backend holatlari: buyurtma hali rasmiylashtirilmoqda.
  static const _preparing = {'waiting_payment', 'pending_payment', 'payment_pending', 'full_payment_required'};

  static String orderStatus(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
    'new' => l.sellerWorkOrderNew,
    'waiting_info' => l.sellerWorkOrderWaitingInfo,
    'waiting_docs' => l.sellerWorkOrderWaitingDocs,
    _ when _preparing.contains(status.trim().toLowerCase()) => l.sellerWorkOrderPreparing,
    'pending' => l.sellerWorkOrderPending,
    'cancellation_review' => l.sellerWorkOrderCancellationReview,
    'seller_selection' => l.sellerWorkOrderSellerSelection,
    'sent_to_seller' || 'awaiting_seller' || 'assigned' || 'seller_assigned' => l.sellerWorkOrderSentToSeller,
    'paid' => l.sellerWorkOrderReady,
    'accepted' => l.sellerWorkOrderAccepted,
    'started' => l.sellerWorkOrderStarted,
    'in_progress' => l.sellerWorkOrderInProgress,
    'result_ready' => l.sellerWorkOrderResultReady,
    'quality_check' => l.sellerWorkOrderQualityCheck,
    'delivered' => l.sellerWorkOrderDelivered,
    'client_confirmation' => l.sellerWorkOrderClientConfirmation,
    'completed' || 'done' || 'closed' => l.sellerWorkOrderCompleted,
    'rated' => l.sellerWorkOrderRated,
    'lost' => l.sellerWorkOrderLost,
    'cancelled' || 'canceled' => l.sellerWorkOrderCancelled,
    'declined' || 'rejected' => l.sellerWorkOrderDeclined,
    'resolution_required' => l.sellerWorkOrderResolutionRequired,
    'refund_pending' || 'refunded' => l.sellerWorkOrderCancelled,
    'reassigned' => l.sellerWorkOrderReassigned,
    _ => humanize(status),
  };

  static String phase(AppLocalizations l, MarketPhase p, {bool accepting = false}) {
    if (accepting) return l.sellerWorkPhaseAccepting;
    return switch (p) {
      MarketPhase.pending => l.sellerWorkPhasePending,
      MarketPhase.ready => l.sellerWorkPhaseReady,
      MarketPhase.inProgress => l.sellerWorkPhaseInProgress,
      MarketPhase.review => l.sellerWorkPhaseReview,
      MarketPhase.completed => l.sellerWorkPhaseCompleted,
      MarketPhase.rated => l.sellerWorkPhaseRated,
      MarketPhase.cancelled => l.sellerWorkPhaseCancelled,
    };
  }

  /// Tezkor advokat va ish holatlari.
  static String status(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
    'open_pool' => l.sellerWorkStatusOpenPool,
    'claimed' => l.sellerWorkStatusClaimed,
    'scheduled' => l.sellerWorkStatusScheduled,
    'in_progress' => l.sellerWorkStatusInProgress,
    'meeting_active' => l.sellerWorkStatusMeetingActive,
    'completed' => l.sellerWorkStatusCompleted,
    'cancelled' || 'canceled' => l.sellerWorkStatusCancelled,
    'expired' => l.sellerWorkStatusExpired,
    'new' => l.sellerWorkStatusNew,
    'active' => l.sellerWorkStatusActive,
    'investigation' => l.sellerWorkStatusInvestigation,
    'court' => l.sellerWorkStatusCourt,
    'appeal' => l.sellerWorkStatusAppeal,
    'archived' => l.sellerWorkStatusArchived,
    _ => humanize(status),
  };

  static String flow(AppLocalizations l, String flow) => switch (flow) {
    'template_lawyer_assisted' => l.sellerWorkFlowTemplate,
    'custom_from_scratch' => l.sellerWorkFlowScratch,
    'review_existing_document' => l.sellerWorkFlowReview,
    _ => humanize(flow),
  };

  static String urgentKind(AppLocalizations l, String kind, {String fallback = ''}) => switch (kind) {
    'video_consultation' => l.sellerWorkKindVideoConsultation,
    'express_video_consultation' => l.sellerWorkKindExpressVideoConsultation,
    'traffic_accident_consultation' => l.sellerWorkKindTrafficAccidentConsultation,
    'chat_consultation' => l.sellerWorkKindChatConsultation,
    'second_opinion_single' => l.sellerWorkKindSecondOpinionSingle,
    'second_opinion_group' => l.sellerWorkKindSecondOpinionGroup,
    'urgent_consultation' => l.sellerWorkKindUrgentConsultation,
    _ => fallback.isNotEmpty ? serverTextIn(l, fallback) : humanize(kind),
  };

  /// Amaliyot sohasi kaliti (`criminal`) yoki noma'lum slug.
  static String area(AppLocalizations l, String key) => switch (key.trim()) {
    'criminal' => l.sellerWorkAreaCriminal,
    'economic' => l.sellerWorkAreaEconomic,
    'civil' => l.sellerWorkAreaCivil,
    'family' => l.sellerWorkAreaFamily,
    'labor' => l.sellerWorkAreaLabor,
    'administrative' => l.sellerWorkAreaAdministrative,
    'tax' => l.sellerWorkAreaTax,
    _ => humanize(key),
  };

  static String declineReason(AppLocalizations l, String code) => switch (code) {
    'capacity_or_conflict' => l.sellerWorkReasonCapacityOrConflict,
    'conflict_of_interest' => l.sellerWorkReasonConflictOfInterest,
    'not_my_specialization' => l.sellerWorkReasonNotMySpecialization,
    'busy' => l.sellerWorkReasonBusy,
    'region_far' => l.sellerWorkReasonRegionFar,
    'documents_insufficient' => l.sellerWorkReasonDocumentsInsufficient,
    'prior_dispute' => l.sellerWorkReasonPriorDispute,
    'sick_or_vacation' => l.sellerWorkReasonSickOrVacation,
    _ => l.sellerWorkReasonOther,
  };

  static String channel(AppLocalizations l, String ch) => switch (ch) {
    'chat' => l.sellerWorkChannelChat,
    'audio' => l.sellerWorkChannelAudio,
    'video' => l.sellerWorkChannelVideo,
    'meeting' => l.sellerWorkChannelMeeting,
    _ => humanize(ch),
  };

  /// Operator qarori (bekor qilish so'rovi bo'yicha).
  static String outcome(AppLocalizations l, String action) => switch (action) {
    'continue' => l.sellerWorkOutcomeContinue,
    'cancel' => l.sellerWorkOutcomeCancel,
    'reassign' => l.sellerWorkOutcomeReassign,
    _ => l.sellerWorkOutcomeOther,
  };

  static String checklistStatus(AppLocalizations l, ChecklistStatus s) => switch (s) {
    ChecklistStatus.pending => l.sellerWorkChecklistStatusPending,
    ChecklistStatus.done => l.sellerWorkChecklistStatusDone,
    ChecklistStatus.skipped => l.sellerWorkChecklistStatusSkipped,
  };

  /// `3 kun · ish kunlari (dushanba–juma)`; noma'lum birlik — ''.
  static String duration(AppLocalizations l, WorkDuration? d) {
    if (d == null || !d.known) return '';
    final n = d.value.round();
    final unit = switch (d.unit) {
      'minute' => l.sellerWorkDurationMinute(n),
      'hour' => l.sellerWorkDurationHour(n),
      'day' => l.sellerWorkDurationDay(n),
      'week' => l.sellerWorkDurationWeek(n),
      _ => l.sellerWorkDurationMonth(n),
    };
    return '$unit · ${d.business ? l.sellerWorkDurationBusiness : l.sellerWorkDurationCalendar}';
  }

  /// Bog'langan buyurtmani o'tkazish tugmasi matni.
  static String flowAction(AppLocalizations l, String status) => switch (status) {
    'started' => l.sellerWorkFlowActionStarted,
    'in_progress' => l.sellerWorkFlowActionInProgress,
    'result_ready' => l.sellerWorkFlowActionResultReady,
    'delivered' => l.sellerWorkFlowActionDelivered,
    'waiting_info' => l.sellerWorkFlowActionWaitingInfo,
    'waiting_docs' => l.sellerWorkFlowActionWaitingDocs,
    _ => orderStatus(l, status),
  };
}
