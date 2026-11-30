/// Mijoz buyurtmasining 4 qadamli yo'li — bosh sahifadagi "Jarayondagi ishlar"
/// kartasi va Buyurtmalar uchun BITTA jadval.
///
/// Qadamlar: 1 — so'rov (mutaxassis tanlash ham), 2 — qabul (mutaxassis
/// buyurtmani qabul qiladi), 3 — jarayonda, 4 — natija; 0 — yopilgan (yo'l
/// chizilmaydi).
///
/// Asos — web `law/lib/orderStatus.ts` (`STAGE_OF`). Mutaxassis javobi
/// kutilayotgan buyurtma — «Qabul» (2), qabul qilingani — "Jarayonda" (3).
library;

/// Mijozga ko'rinadigan bosqich (`CLIENT_STAGES`) va [closed] (yo'ldan tashqarida).
enum CaseStage { request, matching, accept, work, done, closed }

/// `STAGE_OF`: 19 ta asosiy holat + marketplace holatlari. Noma'lum holat — null.
const _stageOf = {
  'new': CaseStage.request,
  'waiting_info': CaseStage.request,
  'waiting_docs': CaseStage.request,
  'seller_selection': CaseStage.matching,
  'sent_to_seller': CaseStage.matching,
  'accepted': CaseStage.matching,
  'waiting_payment': CaseStage.accept,
  'pending_payment': CaseStage.accept,
  'payment_pending': CaseStage.accept,
  'full_payment_required': CaseStage.accept,
  'pending': CaseStage.matching,
  'cancellation_review': CaseStage.work,
  'paid': CaseStage.work,
  'started': CaseStage.work,
  'in_progress': CaseStage.work,
  'result_ready': CaseStage.work,
  'quality_check': CaseStage.work,
  'delivered': CaseStage.done,
  'client_confirmation': CaseStage.done,
  'completed': CaseStage.done,
  'rated': CaseStage.done,
  'lost': CaseStage.closed,
  'cancelled': CaseStage.closed,
  'canceled': CaseStage.closed,
  'declined': CaseStage.closed,
};

/// Holatning bosqichi (noma'lum — null).
CaseStage? caseStageOf(String status) => _stageOf[_norm(status)];

/// Yakunlangan holatlar.
const caseDoneStatuses = {'completed', 'rated', 'done', 'closed'};

/// To'xtatilgan holatlar: bekor qilingan, rad etilgan, qaytarilgan.
const caseStoppedStatuses = {'cancelled', 'canceled', 'declined', 'rejected', 'lost', 'refunded', 'refund_pending'};

/// Mutaxassisga yuborilgan, hali qabul qilinmagan holatlar.
const _awaitingStatuses = {'sent_to_seller', 'awaiting_seller', 'assigned', 'seller_assigned'};

String _norm(String s) => s.trim().toLowerCase();

/// Buyurtma to'liq rasmiylashtirilgan (backend `payment_status: paid`).
bool caseSettled(String settlement) => _norm(settlement) == 'paid';

/// Mutaxassis javobi kutilmoqda: biriktirish holati ([assignmentStatus]) ustun;
/// rasmiylashtirilgan bo'lsa — faqat u; aks holda [advanceStatus] yoki holat
/// bo'yicha.
bool caseAwaitingSeller({
  required String status,
  String settlement = '',
  String assignmentStatus = '',
  String advanceStatus = '',
}) {
  final st = _norm(assignmentStatus);
  if (st == 'waiting_seller_response' || st == 'waiting_seller_acceptance') return true;
  if (caseSettled(settlement)) return false;
  return _norm(advanceStatus) == 'awaiting_seller_acceptance' || _awaitingStatuses.contains(_norm(status));
}

/// Hali rasmiylashtirilmagan yoki mutaxassis javobi kutilmoqda (web
/// `isOrderPending`).
bool casePending({required String status, String settlement = '', bool awaitingSeller = false}) {
  final s = _norm(status);
  return s == 'pending_payment' ||
      s == 'payment_pending' ||
      s == 'waiting_payment' ||
      ((s == 'pending' || s == 'accepted') && !caseSettled(settlement)) ||
      awaitingSeller;
}

/// 4 qadamli yo'ldagi qadam (0..4).
///
/// - yopilgan (bekor, rad, qaytarildi) — 0; yakunlangan (natija ham) — 4;
/// - mutaxassis javobi kutilmoqda — 2 («Qabul»);
/// - rasmiylashtirilgan — 3;
/// - qolgani jadval bo'yicha: so'rov va tanlash — 1, ish — 3; noma'lum — 1.
int caseStepOf({required String status, String settlement = '', bool awaitingSeller = false}) {
  final s = _norm(status);
  final stage = _stageOf[s];
  if (stage == CaseStage.closed || caseStoppedStatuses.contains(s)) return 0;
  if (stage == CaseStage.done || caseDoneStatuses.contains(s)) return 4;
  if (awaitingSeller) return 2;
  if (caseSettled(settlement)) return 3;
  if (casePending(status: s, settlement: settlement)) return 2;
  return switch (stage) {
    CaseStage.accept => 2,
    CaseStage.work => 3,
    _ => 1,
  };
}
