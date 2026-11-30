import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';

/// Tayyor savollar (web `copilot/prompts.ts`, advokat/yurist — `LAWYER_PROMPTS`
/// va bosh sahifadagi `deadlines`).
enum LawyerAiPrompt {
  /// "Mijoz so'rovini qisqacha bayon qiling".
  summarizeRequest,

  /// "Yetishmayotgan faktlar va dalillarni toping".
  missingFacts,

  /// "Ish rejasini tuzing".
  workPlan,

  /// "Faktlar xronologiyasini tuzing".
  factTimeline({'get_work_context', 'get_case_context', 'get_chat_context'}),

  /// "Faktlarni dalillarga bog'lang".
  evidenceMap({'get_work_context', 'get_case_context'}),

  /// "Qarama-qarshiliklar va xavflarni toping".
  contradictions,

  /// "Hujjat qoralamasini tekshiring".
  reviewDraft,

  /// "Mijozga javob qoralamasini tuzing".
  clientReply,

  /// "Uchrashuv kun tartibini tayyorlang".
  meetingAgenda,

  /// "Uchrashuv xulosasini yozing".
  meetingSummary,

  /// "Ish hajmi va qo'shimcha ishlarni ko'rib chiqing".
  scopeReview({'get_work_context', 'get_chat_context'}),

  /// "Yakunlashga tayyorlikni tekshiring".
  completionCheck({'get_work_context'}),

  /// "Ishlarimni ustuvorlik bo'yicha tartiblang".
  prioritize({'get_my_works', 'get_deadlines'}),

  /// "Ishni topshirish paketini tayyorlang".
  handoffPack,

  /// "Yaqin muddatlarni ko'rsating".
  deadlines({'get_deadlines'});

  const LawyerAiPrompt([this.needs = const {}]);

  /// Kerakli backend vositalaridan biri (`GET /api/ai/capabilities` — `tools`);
  /// bo'sh — vosita shart emas.
  final Set<String> needs;

  /// Faqat umumiy suhbatda (ish tanlanmaganda) — web `GENERAL_ONLY`.
  bool get generalOnly => this == prioritize || this == deadlines;

  /// Faqat ish tanlanganda — web `NEEDS_ENTITY`.
  bool get needsEntity => !generalOnly;
}

/// Sahifa bo'yicha savollar (web `BY_SURFACE`, advokat sahifalari).
const lawyerAiSurfacePrompts = <LawyerAiSurface, List<LawyerAiPrompt>>{
  LawyerAiSurface.dashboard: [LawyerAiPrompt.prioritize, LawyerAiPrompt.deadlines],
  LawyerAiSurface.workDetail: [
    LawyerAiPrompt.summarizeRequest,
    LawyerAiPrompt.missingFacts,
    LawyerAiPrompt.workPlan,
    LawyerAiPrompt.scopeReview,
    LawyerAiPrompt.completionCheck,
    LawyerAiPrompt.clientReply,
  ],
  LawyerAiSurface.caseDetail: [
    LawyerAiPrompt.factTimeline,
    LawyerAiPrompt.evidenceMap,
    LawyerAiPrompt.contradictions,
    LawyerAiPrompt.workPlan,
    LawyerAiPrompt.missingFacts,
    LawyerAiPrompt.handoffPack,
  ],
  LawyerAiSurface.chat: [
    LawyerAiPrompt.summarizeRequest,
    LawyerAiPrompt.missingFacts,
    LawyerAiPrompt.contradictions,
    LawyerAiPrompt.clientReply,
  ],
  LawyerAiSurface.documentRequest: [
    LawyerAiPrompt.summarizeRequest,
    LawyerAiPrompt.missingFacts,
    LawyerAiPrompt.reviewDraft,
    LawyerAiPrompt.clientReply,
    LawyerAiPrompt.prioritize,
    LawyerAiPrompt.deadlines,
  ],
  LawyerAiSurface.editor: [LawyerAiPrompt.reviewDraft, LawyerAiPrompt.contradictions, LawyerAiPrompt.missingFacts],
  LawyerAiSurface.meeting: [
    LawyerAiPrompt.meetingAgenda,
    LawyerAiPrompt.meetingSummary,
    LawyerAiPrompt.missingFacts,
    LawyerAiPrompt.deadlines,
    LawyerAiPrompt.prioritize,
  ],
  LawyerAiSurface.checklist: [LawyerAiPrompt.completionCheck, LawyerAiPrompt.scopeReview, LawyerAiPrompt.missingFacts],
  LawyerAiSurface.workQueue: [LawyerAiPrompt.prioritize, LawyerAiPrompt.deadlines],
};

/// Ko'rsatiladigan tayyor savollar (web `copilotPrompts`): sahifa ro'yxatidan
/// — ish tanlangan bo'lsa ([hasEntity]) faqat ishga oidlari, aks holda faqat
/// umumiylari; backend vositalari ([tools], bo'sh — noma'lum) bo'yicha
/// kerakli vositasi borlari. Sahifada mosi qolmasa — bosh sahifa savollari.
List<LawyerAiPrompt> lawyerAiPrompts({
  LawyerAiSurface surface = LawyerAiSurface.dashboard,
  bool hasEntity = false,
  List<String> tools = const [],
}) {
  final known = tools.toSet();
  bool fits(LawyerAiPrompt p) =>
      (hasEntity ? !p.generalOnly : !p.needsEntity) &&
      (known.isEmpty || p.needs.isEmpty || p.needs.any(known.contains));
  final own = [...?lawyerAiSurfacePrompts[surface]].where(fits).toList();
  if (own.isNotEmpty) return own;
  return [...?lawyerAiSurfacePrompts[LawyerAiSurface.dashboard]].where(fits).toList();
}
