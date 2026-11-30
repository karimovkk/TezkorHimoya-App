import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_records.dart';

/// Buyurtma bosqichi (advokat ko'rinishi) — `marketPhaseOf` qoidasi
/// (`law/lib/services/marketplace.ts`).
enum ClientOrderPhase { pending, ready, inProgress, review, completed, rated, cancelled }

/// Mijoz kartasidagi buyurtma: `GET /marketplace/me/orders?role_view=seller`
/// qatori yoki `GET /marketplace/me/orders/{id}` tafsiloti (karta uchun
/// kerakli maydonlar), bo'lmasa mijoz kartasidagi qisqa yozuv
/// ([ClientWorkOrder.fromBrief]).
///
/// Web: `normMarketOrder` (`law/lib/services/marketplace.ts`) — sotuvchi
/// ekrani o'qiydigan maydonlar, zaxira kalitlari bilan.
@immutable
class ClientWorkOrder {
  const ClientWorkOrder({
    required this.id,
    this.workId = '',
    this.status = '',
    this.cleared = false,
    this.serviceTitle = '',
    this.clientUserId = '',
    this.roomId = '',
    this.canChat = false,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.checklistUrl = '',
    this.ratingValue = 0,
    this.assignmentStatus = '',
    this.stageAwaitsSeller = false,
    this.workPaused = false,
    this.full = true,
  });

  final String id;

  /// `MP-…` raqami ('' — yo'q).
  final String workId;

  /// Kichik harflarda.
  final String status;

  /// Buyurtma platformada tasdiqlangan (backend bayrog'i).
  final bool cleared;
  final String serviceTitle;
  final String clientUserId;

  /// Buyurtma chati ('' — yo'q).
  final String roomId;

  /// Chat ochiq (`can_start_chat`, kontakt ochilgan, xona bor).
  final bool canChat;
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// Nazorat ro'yxati havolasi (server bergan; '' — standart yo'l).
  final String checklistUrl;
  final num ratingValue;
  final String assignmentStatus;

  /// Dastlabki bosqich advokat javobini kutyapti (backend holati).
  final bool stageAwaitsSeller;

  /// Ish vaqtincha to'xtatilgan (backend holati).
  final bool workPaused;

  /// To'liq buyurtma (ro'yxat yoki tafsilot); false — faqat mijoz kartasidagi qisqa yozuv.
  final bool full;

  static const done = {'completed', 'rated', 'done', 'closed'};
  static const stopped = {'cancelled', 'canceled', 'declined', 'rejected', 'lost', 'refunded', 'refund_pending'};
  static const _awaiting = {'sent_to_seller', 'awaiting_seller', 'assigned', 'seller_assigned'};
  static final _roomRe = RegExp(r'/secure-chats/([^/?#]+)');

  /// Advokat javobini kutyapti (web `awaitingSeller`).
  bool get awaitingSeller {
    if (assignmentStatus == 'waiting_seller_response' || assignmentStatus == 'waiting_seller_acceptance') return true;
    if (cleared) return false;
    return stageAwaitsSeller || _awaiting.contains(status);
  }

  /// Backend holatlari: buyurtma hali rasmiylashtirilmoqda.
  static const _preparing = {'pending_payment', 'payment_pending', 'waiting_payment'};

  bool get _pending =>
      _preparing.contains(status) || ((status == 'pending' || status == 'accepted') && !cleared) || awaitingSeller;

  ClientOrderPhase get phase {
    if (stopped.contains(status)) return ClientOrderPhase.cancelled;
    if (status == 'rated' || (done.contains(status) && ratingValue > 0)) return ClientOrderPhase.rated;
    if (done.contains(status)) return ClientOrderPhase.completed;
    if (status == 'cancellation_review') return ClientOrderPhase.review;
    if (status == 'in_progress' || startedAt != null) return ClientOrderPhase.inProgress;
    if (_pending) return ClientOrderPhase.pending;
    return ClientOrderPhase.ready;
  }

  /// Hali yopilmagan (yakunlanmagan va bekor qilinmagan).
  bool get active =>
      !const {ClientOrderPhase.completed, ClientOrderPhase.rated, ClientOrderPhase.cancelled}.contains(phase);

  /// Nazorat ro'yxati bor bosqich (ish boshlangan).
  bool get hasChecklist => const {
    ClientOrderPhase.inProgress,
    ClientOrderPhase.review,
    ClientOrderPhase.completed,
    ClientOrderPhase.rated,
  }.contains(phase);

  /// Bandlarni o'zgartirish mumkin (faqat ish jarayonida).
  bool get checklistEditable => phase == ClientOrderPhase.inProgress;

  factory ClientWorkOrder.fromJson(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final client = dict(d['client']);
    // Backend bosqich obyekti (faqat holat va bosqich o'qiladi).
    final stageRow = dict(d['payment']);
    final service = dict(d['service']);
    final pkg = dict(d['package'] ?? d['package_snapshot'] ?? details['package_snapshot'] ?? details['package']);
    final status = str(d['status']).trim().toLowerCase();
    final cleared = str(d['payment_status'] ?? stageRow['status']).trim().toLowerCase() == 'paid';
    final chatUrl = str(d['chat_url']);
    final roomOwn = str(d['secure_chat_room_id'] ?? details['secure_chat_room_id']).trim();
    final roomId = roomOwn.isNotEmpty ? roomOwn : (_roomRe.firstMatch(chatUrl)?.group(1) ?? '');
    final actions = dict(d['actions']);
    String actionUrl(String k) {
      final a = actions[k];
      final s = (a is String ? a : str(dict(a)['url'] ?? dict(a)['href'])).trim();
      return RegExp(r'^(https?://|/)', caseSensitive: false).hasMatch(s) ? s : '';
    }

    final stage = str(dict(stageRow['provider_payload'])['stage'] ?? stageRow['stage']);
    final early = str(stageRow['target_type']) == 'marketplace_advance' || stage == 'advance';
    final rating = dict(d['rating_window'] ?? details['rating_window']);
    final ratingOwn = d['rating'] is num
        ? d['rating'] as num
        : numOf(dict(d['rating'])['value'] ?? rating['value'] ?? rating['rating']);
    final ratingDetails = details['rating'] is num ? details['rating'] as num : numOf(dict(details['rating'])['value']);
    final extra = _extraPending(d, details);
    final title = [
      str(d['service_title']),
      str(details['service_title']),
      str(pick(service, const ['name', 'title'])),
      str(d['service_name']),
      str(details['service_name']),
      str(pkg['title'] ?? d['package_title'] ?? details['package_title']),
    ].map((s) => s.trim()).firstWhere((s) => s.isNotEmpty, orElse: () => '');
    return ClientWorkOrder(
      id: str(d['id'] ?? d['order_id']).trim(),
      workId: str(d['work_id']).trim(),
      status: status,
      cleared: cleared,
      serviceTitle: title,
      clientUserId: str(d['client_user_id'] ?? client['id']).trim(),
      roomId: roomId,
      canChat: d['can_start_chat'] == true && d['contact_unlocked'] != false && roomId.isNotEmpty,
      createdAt: dateOf(d['created_at']),
      startedAt: dateOf(d['started_at'] ?? details['started_at'] ?? details['work_started_at']),
      completedAt: dateOf(d['completed_at'] ?? details['completed_at']),
      checklistUrl: d.containsKey('checklist_url') ? str(d['checklist_url']).trim() : actionUrl('checklist'),
      ratingValue: ratingOwn != 0 ? ratingOwn : ratingDetails,
      assignmentStatus: str(details['assignment_status'] ?? d['assignment_status']).trim(),
      stageAwaitsSeller: early && str(stageRow['status']).trim() == 'awaiting_seller_acceptance',
      workPaused: extra || (status == 'waiting_payment' && cleared),
    );
  }

  /// Mijoz kartasidagi qisqa yozuvdan (`GET /lawyers/me/clients/{id}` → `orders[]`).
  factory ClientWorkOrder.fromBrief(ClientOrder o) => ClientWorkOrder(
    id: o.id,
    workId: o.workId,
    status: o.status.toLowerCase(),
    cleared: o.cleared,
    serviceTitle: o.displayTitle,
    createdAt: o.createdAt,
    full: false,
  );

  /// `{order: {...}}`, yalang'och buyurtma yoki `{items: [...]}` ichidan [orderId] li buyurtma.
  static Map<String, dynamic>? inBody(Object? body, String orderId) {
    final d = dict(body);
    final direct = d['order'] is Map ? dict(d['order']) : d;
    if (str(direct['id'] ?? direct['order_id']).trim() == orderId) return direct;
    for (final x in listOf(d['items'])) {
      final m = dict(x);
      if (str(m['id'] ?? m['order_id']).trim() == orderId) return m;
    }
    return null;
  }

  /// Mijoz tomonidagi qo'shimcha so'rov hal bo'lishi kutilmoqda (web
  /// `supplementalOf`; backend obyektlari, faqat holati o'qiladi).
  static bool _extraPending(Map<String, dynamic> d, Map<String, dynamic> details) {
    const waiting = {'pending', 'pending_payment', 'waiting_payment', 'requested', ''};
    bool open(Object? v) => v is Map && v.isNotEmpty && waiting.contains(str(v['status']).trim().toLowerCase());
    final direct =
        d['additional_payment'] ??
        d['additional_payment_request'] ??
        details['additional_payment_request'] ??
        details['additional_payment'];
    if (direct is Map) return open(direct);
    return listOf(d['additional_payment_requests'] ?? details['additional_payment_requests']).any(open);
  }
}
