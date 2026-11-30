import 'package:tezkor_himoya_app/core/utils/case_step.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';

/// Mijozga ko'rinadigan bosqichlar (`law/lib/orderStatus.ts`, `CLIENT_STAGES`).
/// Jadval `core` da — bosh sahifadagi "Jarayondagi ishlar" kartasi bilan
/// bitta (2026-11-20).
typedef OrderStage = CaseStage;

/// Holatning bosqichi (noma'lum — null).
OrderStage? clientStageOf(String status) => caseStageOf(status);

/// Ro'yxat tablari: kutilmoqda / faol / yakunlangan / bekor qilingan.
enum MarketStage { pending, active, completed, cancelled }

/// Tafsilot fazasi (`marketPhaseOf`): [ready] — rasmiylashtirilgan, ish hali boshlanmagan.
enum MarketPhase { pending, ready, inProgress, review, completed, rated, cancelled }

const marketDone = caseDoneStatuses;
const marketStopped = caseStoppedStatuses;

/// Buyurtma rasmiylashtirilgan ([MarketOrder.settlement]).
bool orderSettled(MarketOrder o) => caseSettled(o.settlement);

/// Mutaxassis javobi kutilmoqda: server biriktirish holati ustun;
/// rasmiylashtirilgan bo'lsa — faqat u; aks holda birinchi bosqich yoki holat
/// bo'yicha (qoida `core` da).
bool awaitingSeller(MarketOrder o) => caseAwaitingSeller(
  status: o.status,
  settlement: o.settlement,
  assignmentStatus: o.assignment?.status ?? '',
  advanceStatus: o.stageStatus,
);

/// Hali rasmiylashtirilmagan yoki mutaxassis javobi kutilmoqda (`accepted`
/// o'zi rasmiylashtirishni isbotlamaydi).
bool isOrderPending(MarketOrder o) =>
    casePending(status: o.status, settlement: o.settlement, awaitingSeller: awaitingSeller(o));

MarketPhase marketPhaseOf(MarketOrder o) {
  if (marketStopped.contains(o.status)) return MarketPhase.cancelled;
  if (o.status == 'rated' || (marketDone.contains(o.status) && o.rating.value > 0)) return MarketPhase.rated;
  if (marketDone.contains(o.status)) return MarketPhase.completed;
  if (o.status == 'cancellation_review') return MarketPhase.review;
  if (o.status == 'in_progress' || o.startedAt != null) return MarketPhase.inProgress;
  if (isOrderPending(o)) return MarketPhase.pending;
  return MarketPhase.ready;
}

MarketStage marketStageOf(MarketOrder o) {
  if (marketStopped.contains(o.status)) return MarketStage.cancelled;
  if (marketDone.contains(o.status)) return MarketStage.completed;
  if (o.paused) return MarketStage.active;
  if (isOrderPending(o)) return MarketStage.pending;
  return MarketStage.active;
}

/// 4 qadamli yo'ldagi qadam (0..4) — bosh sahifa kartasi bilan bitta jadval
/// (so'rov · qabul · jarayonda · natija; mutaxassis javobi kutilsa — "Qabul").
int orderStepOf(MarketOrder o) =>
    caseStepOf(status: o.status, settlement: o.settlement, awaitingSeller: awaitingSeller(o));

/// Mijoz o'zi bekor qila oladimi (server bayrog'i bo'lsa — yopiq fazalar
/// va ko'rib chiqishdan tashqari; bo'lmasa faqat kutish fazasida).
bool clientCanCancel(MarketOrder o, MarketPhase phase) {
  if (!o.canCancel) return false;
  const closed = {MarketPhase.completed, MarketPhase.rated, MarketPhase.cancelled};
  return o.explicitCancel ? !closed.contains(phase) && phase != MarketPhase.review : phase == MarketPhase.pending;
}
