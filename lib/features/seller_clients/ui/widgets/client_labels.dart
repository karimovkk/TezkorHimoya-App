import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:tezkor_himoya_app/core/utils/uz_script.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';

/// Mijozlar bazasi matnlari: holatlar, sabablar, hudud va telefon qatori.
/// Noma'lum kod odam o'qiydigan ko'rinishga keltiriladi — xom kod
/// ko'rsatilmaydi.
abstract final class ClientLabels {
  /// Ajratgich: nuqta oldingi bo'lakka yopishadi (tor joyda yolg'iz "·" qolmaydi).
  static const sep = ' · ';

  /// Bo'sh bo'lmagan bo'laklarni [sep] bilan.
  static String join(Iterable<String> parts) => parts.where((s) => s.trim().isNotEmpty).join(sep);

  /// Bo'linmaydigan bo'lak ("2 ta ish", "12 ta buyurtma"): oddiy bo'shliqlar
  /// bo'linmas bo'shliqqa almashadi — qator faqat [sep] da bo'linadi, son
  /// bir qatorda, so'z keyingisida qolmaydi.
  static String tight(String s) => s.replaceAll(' ', '\u00A0');

  /// Qisqa sana ro'yxat qatori uchun: "21-noy" (yil boshqa bo'lsa — "21-noy 2025"); '' — sana yo'q.
  static String dayShort(DateTime? d, String lang) {
    if (d == null) return '';
    final local = d.toLocal();
    final code = switch (lang.split(RegExp('[-_]')).first) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'uz',
    };
    try {
      final f = local.year == DateTime.now().year ? DateFormat.MMMd(code) : DateFormat.yMMMd(code);
      return inUzScript(f.format(local).replaceAll('.', ''), lang);
    } catch (_) {
      return '${local.day}.${local.month.toString().padLeft(2, '0')}';
    }
  }

  /// `on_hold` → `On hold`.
  static String humanize(String slug) {
    final s = slug.trim().replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Telefon qatori (ekranda doim yashirilgan ko'rinishda — `maskUzPhone`):
  /// backend yashirgan — sababi ("buyurtma tasdiqlangach ochiladi" yoki
  /// "yashirilgan"); platforma mijozida raqam hali kelmagan — "buyurtma
  /// tasdiqlangach ochiladi"; qo'lda qo'shilganda raqam yo'q — ''.
  ///
  /// Web: `phoneLocked` (`ClientsPanel.tsx`), `ClientDetailModal`.
  static String phoneLine(
    AppLocalizations l, {
    required String phone,
    required ClientPhoneGate gate,
    required bool platform,
  }) {
    if (gate.hidden) return gate.waitsForConfirmation ? l.sellerClientsPhoneLocked : l.sellerClientsPhoneHidden;
    if (phone.trim().isEmpty) return platform ? l.sellerClientsPhoneLocked : '';
    final masked = maskUzPhone(phone);
    return masked.isEmpty ? l.sellerClientsPhoneHidden : masked;
  }

  /// Telefon qatori qulfli (raqam emas, sabab).
  static bool phoneLocked({required String phone, required ClientPhoneGate gate, required bool platform}) =>
      gate.hidden || (phone.trim().isEmpty && platform);

  /// Backend holatlari: buyurtma hali rasmiylashtirilmoqda.
  static const _preparing = {'waiting_payment', 'pending_payment', 'payment_pending', 'full_payment_required'};

  /// Backend holatlari: hujjat so'rovi hali rasmiylashtirilmoqda yoki to'xtatilgan.
  static const _docPreparing = {'awaiting_payment', 'payment_pending', 'pending_payment', 'payment_required'};
  static const _docStopped = {'payment_cancelled', 'payment_rejected'};

  /// Buyurtma holati (advokat ko'rinishi).
  static String orderStatus(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
    '' => '',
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
    'completed' || 'done' => l.sellerWorkOrderCompleted,
    'rated' => l.sellerWorkOrderRated,
    'lost' => l.sellerWorkOrderLost,
    'cancelled' || 'canceled' => l.sellerWorkOrderCancelled,
    'declined' || 'rejected' => l.sellerWorkOrderDeclined,
    'resolution_required' => l.sellerWorkOrderResolutionRequired,
    'refund_pending' || 'refunded' => l.sellerWorkOrderCancelled,
    'reassigned' => l.sellerWorkOrderReassigned,
    _ => humanize(status),
  };

  /// Ish va chat holati.
  static String caseStatus(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
    '' => '',
    'open_pool' => l.sellerWorkStatusOpenPool,
    'claimed' => l.sellerWorkStatusClaimed,
    'scheduled' => l.sellerWorkStatusScheduled,
    'in_progress' => l.sellerWorkStatusInProgress,
    'meeting_active' => l.sellerWorkStatusMeetingActive,
    'completed' || 'closed' || 'done' => l.sellerWorkStatusCompleted,
    'cancelled' || 'canceled' => l.sellerWorkStatusCancelled,
    'expired' => l.sellerWorkStatusExpired,
    'new' => l.sellerWorkStatusNew,
    'active' || 'open' => l.sellerWorkStatusActive,
    'investigation' => l.sellerWorkStatusInvestigation,
    'court' => l.sellerWorkStatusCourt,
    'appeal' => l.sellerWorkStatusAppeal,
    'archived' => l.sellerWorkStatusArchived,
    _ => humanize(status),
  };

  /// Hujjat so'rovi holati (mijoz hujjatlari bo'limidagi matnlar).
  static String documentStatus(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
    '' => '',
    'questionnaire' => l.documentsStatusQuestionnaire,
    'ready_to_generate' => l.documentsStatusReadyToGenerate,
    _ when _docPreparing.contains(status.trim().toLowerCase()) => l.sellerClientsDocPreparing,
    _ when _docStopped.contains(status.trim().toLowerCase()) => l.documentsStatusCancelled,
    'lawyer_review_requested' => l.documentsStatusLawyerReviewRequested,
    'open_pool' => l.documentsStatusOpenPool,
    'claimed' => l.documentsStatusClaimed,
    'lawyer_review' => l.documentsStatusLawyerReview,
    'pending_review' => l.documentsStatusPendingReview,
    'in_review' => l.documentsStatusInReview,
    'review' => l.documentsStatusReview,
    'file_ready' => l.documentsStatusFileReady,
    'rated' => l.documentsStatusRated,
    'closed' => l.documentsStatusClosed,
    'rejected' => l.documentsStatusRejected,
    'cancelled' || 'canceled' => l.documentsStatusCancelled,
    _ => humanize(status),
  };

  /// Tarix qatori turi.
  static String eventType(AppLocalizations l, String type) => switch (type) {
    'order' || 'marketplace_order' => l.sellerClientsEventOrder,
    'case' => l.sellerClientsEventCase,
    'secure_chat' || 'chat' => l.sellerClientsEventChat,
    'manual_client' => l.sellerClientsEventAdded,
    _ => l.sellerClientsEventOther,
  };

  /// Tarix qatori holati — turiga qarab.
  static String eventStatus(AppLocalizations l, String type, String status) => switch (type) {
    'order' || 'marketplace_order' => orderStatus(l, status),
    _ => caseStatus(l, status),
  };

  /// Moslik sababi. Noma'lum kod — umumiy matn; kod bo'lmagan (gap) — o'zi.
  static String reason(AppLocalizations l, String reason) => switch (reason.trim().toLowerCase()) {
    'counterparty_text_match' => l.sellerClientsReasonCounterparty,
    'representative_text_match' => l.sellerClientsReasonRepresentative,
    'phone_match' => l.sellerClientsReasonPhone,
    'pinfl_match' => l.sellerClientsReasonPinfl,
    'opponent_match' => l.sellerClientsReasonOpponent,
    '' => l.sellerClientsReasonOther,
    _ => ApiError.isCodeLike(reason.trim()) ? l.sellerClientsReasonOther : serverTextIn(l, reason.trim()),
  };

  /// Moslik nomi: sarlavha, ish raqami, bo'lmasa — ish yoki bazadagi yozuv.
  static String matchTitle(AppLocalizations l, ConflictMatch m) {
    if (m.title.isNotEmpty) return m.title;
    if (m.caseNumber.isNotEmpty) return m.caseNumber;
    return m.clientRecordId.isNotEmpty && m.caseId.isEmpty ? l.sellerClientsMatchClient : l.sellerClientsEventCase;
  }

  /// Viloyat nomi: kalit (yoki `tashkent_city` kabi boshqa tizim kaliti) —
  /// yadrodagi [regionLabelOf] nomi; odam yozgan erkin matn — o'zi, ilova
  /// yozuvida (taxmin qilinmaydi).
  static String region(AppLocalizations l, String value) => regionLabelOf(l, value, strict: true);
}
