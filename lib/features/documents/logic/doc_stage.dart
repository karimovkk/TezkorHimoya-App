import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';

/// Hujjat so'rovi sahifasining bosqichi (ilova faqat ko'radi).
///
/// Web: `stageFor` (`law/components/portal/DocumentRequestPanel.tsx`).
/// `rated` ham tayyor ([done]); `closed/cancelled/canceled/rejected` —
/// yopilgan ([closed]).
enum DocStage {
  /// Ilovada ko'rsatilmaydi: so'rov hali rasmiylashtirilmagan (qoralama yoki
  /// sayt tomonida kutilayotgan qadam bor).
  hidden,

  /// Hujjat tayyorlanmoqda.
  generating,

  /// Navbatchi advokat kutilmoqda.
  lawyerReview,

  /// Advokat ishni oldi.
  claimed,

  /// Fayl tayyor.
  done,

  /// So'rov yopilgan / bekor qilingan.
  closed,
}

/// Yopilgan holatlar (web ro'yxati: `closed`).
const docClosedStatuses = {'closed', 'cancelled', 'canceled', 'rejected'};

/// Advokat ishlayotgan holatlar.
const docLawyerWorkStatuses = {'claimed', 'lawyer_review', 'pending_review', 'in_review', 'review'};

/// Advokat kutilayotgan holatlar.
const docLawyerWaitStatuses = {'lawyer_review_requested', 'open_pool'};

/// Hali rasmiylashtirilmagan holatlar (backend kodlari; ilovada ko'rsatilmaydi).
const _docOnHold = {
  'awaiting_payment',
  'payment_pending',
  'pending_payment',
  'payment_required',
  'payment_cancelled',
  'payment_rejected',
};

/// Qoralama holatlari (javoblar hali to'ldirilmoqda).
const _docDraft = {'', 'questionnaire', 'draft'};

/// Advokat hozir hujjatni ushlab turibdimi.
bool isLawyerHeld(DocRequest r) =>
    docLawyerWaitStatuses.contains(r.status) || const {'claimed', 'lawyer_review'}.contains(r.status);

DocStage stageFor(DocRequest r) {
  final s = r.status;
  if (s == 'file_ready' || s == 'rated') return DocStage.done;
  if (_docDraft.contains(s)) return DocStage.hidden;
  if (docClosedStatuses.contains(s)) return DocStage.closed;
  if (docLawyerWaitStatuses.contains(s)) return r.held ? DocStage.hidden : DocStage.lawyerReview;
  if (docLawyerWorkStatuses.contains(s)) return DocStage.claimed;
  // Rasmiylashtirish yakunlangan "kutish" holati — hujjat tayyorlanmoqda.
  if (s == 'awaiting_payment') return r.cleared && !r.held ? DocStage.generating : DocStage.hidden;
  if (_docOnHold.contains(s) || r.held) return DocStage.hidden;
  if (s == 'ready_to_generate' || r.cleared) return DocStage.generating;
  return DocStage.hidden;
}

/// Odam kutilayotgan bosqichlar (sekinroq so'rov: 15 s).
bool isHumanWait(DocStage s) => s == DocStage.lawyerReview || s == DocStage.claimed;

/// Holat avtomatik tekshiriladigan bosqichlar.
bool isPolledStage(DocStage s) => s == DocStage.generating || isHumanWait(s);

/// Hujjat ishining holati — ro'yxat kartasi va so'rov sahifasi shu bo'yicha
/// bitta holat qatori ko'rsatadi (Buyurtmalar kartasi uslubida).
enum DocCaseKind {
  /// Ilovada ko'rsatilmaydi (qoralama yoki rasmiylashtirilmagan so'rov).
  hidden,

  /// Hujjat tayyorlanmoqda.
  preparing,

  /// Navbatchi advokat kutilmoqda.
  lawyerWait,

  /// Advokat ishlamoqda.
  lawyerWork,

  /// Fayl tayyor.
  ready,

  /// So'rov yopilgan.
  closed,
}

/// So'rov sahifasidagi bosqichning holati.
DocCaseKind docKindOfStage(DocStage stage) => switch (stage) {
  DocStage.hidden => DocCaseKind.hidden,
  DocStage.generating => DocCaseKind.preparing,
  DocStage.lawyerReview => DocCaseKind.lawyerWait,
  DocStage.claimed => DocCaseKind.lawyerWork,
  DocStage.done => DocCaseKind.ready,
  DocStage.closed => DocCaseKind.closed,
};

/// "Yuridik hujjatlarim" qatorining holati (`service-flow` qatorida to'liq
/// so'rov yo'q — holat kodi, fayl va [held] belgisi bo'yicha; so'rov
/// sahifasi [stageFor] bilan aniqroq hisoblaydi).
DocCaseKind docKindOfStatus({
  required String status,
  required bool fileReady,
  bool held = false,
  bool lawyerFlow = false,
}) {
  final s = status.trim().toLowerCase();
  if (fileReady || s == 'file_ready' || s == 'rated') return DocCaseKind.ready;
  if (docClosedStatuses.contains(s)) return DocCaseKind.closed;
  if (held || _docOnHold.contains(s) || _docDraft.contains(s)) return DocCaseKind.hidden;
  if (s == 'ready_to_generate') return DocCaseKind.preparing;
  if (docLawyerWaitStatuses.contains(s)) return DocCaseKind.lawyerWait;
  if (docLawyerWorkStatuses.contains(s)) return DocCaseKind.lawyerWork;
  return lawyerFlow ? DocCaseKind.lawyerWait : DocCaseKind.hidden;
}

/// Qatorda advokat ishtirok etadimi.
bool docFlowLawyerOf(DocFlowItem item) =>
    item.mode == 'lawyer' || item.lawyerRequestActive || item.assignedLawyer != null;

/// "Yuridik hujjatlarim" qatorining holati.
DocCaseKind docFlowKindOf(DocFlowItem item) => docKindOfStatus(
  status: item.status,
  fileReady: item.file.ready,
  held: item.held,
  lawyerFlow: docFlowLawyerOf(item),
);

/// Qator ilovada ko'rsatiladimi.
bool docFlowVisible(DocFlowItem item) => docFlowKindOf(item) != DocCaseKind.hidden;

/// 4 qadamli yo'ldagi qadam (`CaseStepTrack`): 1 — javoblar (advokat
/// oqimida — so'rov), 2 — qabul, 3 — jarayonda (tayyorlash yoki
/// advokat ishi), 4 — tayyor; 0 — yo'l chizilmaydi (yopilgan yoki ko'rinmaydigan).
int docCaseStep(DocCaseKind kind) => switch (kind) {
  DocCaseKind.lawyerWait => 2,
  DocCaseKind.preparing || DocCaseKind.lawyerWork => 3,
  DocCaseKind.ready => 4,
  DocCaseKind.closed || DocCaseKind.hidden => 0,
};

/// Yakunlangan ish (ro'yxatda ixcham karta): tayyor yoki yopilgan.
bool docFinished(DocCaseKind kind) => kind == DocCaseKind.ready || kind == DocCaseKind.closed;
