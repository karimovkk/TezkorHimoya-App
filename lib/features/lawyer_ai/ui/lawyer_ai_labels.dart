import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_prompts.dart';

/// TH AI interfeys yozuvlari va belgilari: tayyor savollar, taklif turlari,
/// kontekst nomi, "Matn bo'yicha" vositalari. Belgilar fonsiz va bir rangli
/// (`AppIcons`, rasmi bo'lsa — `AppGlyphs`).
abstract final class LawyerAiLabels {
  /// Tayyor savol matni (yuboriladigan savol ham shu).
  static String prompt(AppLocalizations l, LawyerAiPrompt p) => switch (p) {
    LawyerAiPrompt.summarizeRequest => l.lawyerAiPromptSummarizeRequest,
    LawyerAiPrompt.missingFacts => l.lawyerAiPromptMissingFacts,
    LawyerAiPrompt.workPlan => l.lawyerAiPromptWorkPlan,
    LawyerAiPrompt.factTimeline => l.lawyerAiPromptFactTimeline,
    LawyerAiPrompt.evidenceMap => l.lawyerAiPromptEvidenceMap,
    LawyerAiPrompt.contradictions => l.lawyerAiPromptContradictions,
    LawyerAiPrompt.reviewDraft => l.lawyerAiPromptReviewDraft,
    LawyerAiPrompt.clientReply => l.lawyerAiPromptClientReply,
    LawyerAiPrompt.meetingAgenda => l.lawyerAiPromptMeetingAgenda,
    LawyerAiPrompt.meetingSummary => l.lawyerAiPromptMeetingSummary,
    LawyerAiPrompt.scopeReview => l.lawyerAiPromptScopeReview,
    LawyerAiPrompt.completionCheck => l.lawyerAiPromptCompletionCheck,
    LawyerAiPrompt.prioritize => l.lawyerAiPromptPrioritize,
    LawyerAiPrompt.handoffPack => l.lawyerAiPromptHandoffPack,
    LawyerAiPrompt.deadlines => l.lawyerAiPromptDeadlines,
  };

  static IconData promptIcon(LawyerAiPrompt p) => switch (p) {
    LawyerAiPrompt.summarizeRequest => AppIcons.document,
    LawyerAiPrompt.missingFacts => AppIcons.searchFill,
    LawyerAiPrompt.workPlan => AppIcons.checklist,
    LawyerAiPrompt.factTimeline => AppIcons.history,
    LawyerAiPrompt.evidenceMap => AppIcons.linkFill,
    LawyerAiPrompt.contradictions => AppIcons.shieldWarning,
    LawyerAiPrompt.reviewDraft => AppIcons.editNote,
    LawyerAiPrompt.clientReply => AppIcons.reply,
    LawyerAiPrompt.meetingAgenda => AppIcons.schedule,
    LawyerAiPrompt.meetingSummary => AppIcons.quoteFill,
    LawyerAiPrompt.scopeReview => AppIcons.layers,
    LawyerAiPrompt.completionCheck => AppIcons.checksFill,
    LawyerAiPrompt.prioritize => AppIcons.reportFill,
    LawyerAiPrompt.handoffPack => AppIcons.handshake,
    LawyerAiPrompt.deadlines => AppIcons.calendar,
  };

  /// Taklif (qoralama) turi; noma'lum tur — "AI taklifi".
  static String actionType(AppLocalizations l, String type) => switch (type) {
    'save_draft' => l.lawyerAiActionTypeSaveDraft,
    'save_note' => l.lawyerAiActionTypeSaveNote,
    'save_work_plan' => l.lawyerAiActionTypeSaveWorkPlan,
    'save_timeline' => l.lawyerAiActionTypeSaveTimeline,
    'save_evidence_map' => l.lawyerAiActionTypeSaveEvidenceMap,
    'save_meeting_summary' => l.lawyerAiActionTypeSaveMeetingSummary,
    'draft_client_reply' => l.lawyerAiActionTypeDraftClientReply,
    'draft_complaint' => l.lawyerAiActionTypeDraftComplaint,
    'draft_document' => l.lawyerAiActionTypeDraftDocument,
    'create_handoff' => l.lawyerAiActionTypeCreateHandoff,
    _ => l.lawyerAiActionPreview,
  };

  static IconData actionIcon(String type) => switch (type) {
    'save_note' => AppIcons.editNote,
    'save_work_plan' => AppIcons.checklist,
    'save_timeline' => AppIcons.history,
    'save_evidence_map' => AppIcons.link,
    'save_meeting_summary' => AppIcons.schedule,
    'draft_client_reply' => AppIcons.reply,
    'draft_complaint' => AppIcons.report,
    'create_handoff' => AppIcons.handshake,
    _ => AppIcons.document,
  };

  /// Saqlangan qoralama holati ('' yoki `draft` — "Qoralama").
  static String draftStatus(AppLocalizations l, String status) => switch (status) {
    '' || 'draft' => l.lawyerAiDraftStatusDraft,
    'saved' => l.lawyerAiDraftStatusSaved,
    'completed' => l.lawyerAiDraftStatusCompleted,
    'archived' => l.lawyerAiDraftStatusArchived,
    'deleted' => l.lawyerAiDraftStatusDeleted,
    _ => status.replaceAll(RegExp('[_-]+'), ' '),
  };

  /// Kontekst turi: sahifa bo'yicha ("Buyurtma", "Ish", "Hujjat so'rovi" …),
  /// bosh sahifada — ish turi bo'yicha; null — kontekst yo'q.
  static String? contextType(AppLocalizations l, LawyerAiContext c) {
    final byPage = switch (c.surface) {
      LawyerAiSurface.workDetail => l.lawyerAiCtxOrder,
      LawyerAiSurface.checklist => l.lawyerAiCtxChecklist,
      LawyerAiSurface.caseDetail => l.lawyerAiCtxCase,
      LawyerAiSurface.documentRequest => l.lawyerAiCtxDocument,
      LawyerAiSurface.editor => l.lawyerAiCtxEditor,
      LawyerAiSurface.chat => l.lawyerAiCtxChat,
      LawyerAiSurface.meeting => l.lawyerAiCtxMeeting,
      LawyerAiSurface.workQueue => l.lawyerAiCtxQueue,
      LawyerAiSurface.dashboard => null,
    };
    if (byPage != null) return byPage;
    return switch (c.entity?.type) {
      LawyerAiEntityType.serviceOrder => l.lawyerAiCtxOrder,
      LawyerAiEntityType.legalCase => l.lawyerAiCtxCase,
      LawyerAiEntityType.secureChat => l.lawyerAiCtxChat,
      null => null,
    };
  }

  /// Ish turi nomi (backend nomi bo'yicha: `service_order` …); noma'lum — ''.
  static String entityType(AppLocalizations l, String wire) => switch (LawyerAiEntityType.tryParse(wire)) {
    LawyerAiEntityType.serviceOrder => l.lawyerAiCtxOrder,
    LawyerAiEntityType.legalCase => l.lawyerAiCtxCase,
    LawyerAiEntityType.secureChat => l.lawyerAiCtxChat,
    null => '',
  };

  /// Kontekst belgisi.
  static IconData contextIcon(LawyerAiContext c) => switch (c.surface) {
    LawyerAiSurface.caseDetail => AppIcons.scales,
    LawyerAiSurface.documentRequest || LawyerAiSurface.editor => AppIcons.document,
    LawyerAiSurface.chat => AppIcons.chat,
    LawyerAiSurface.meeting => AppIcons.video,
    LawyerAiSurface.checklist => AppIcons.checklist,
    LawyerAiSurface.workQueue => AppIcons.inbox,
    LawyerAiSurface.workDetail => AppIcons.experience,
    LawyerAiSurface.dashboard => switch (c.entity?.type) {
      LawyerAiEntityType.legalCase => AppIcons.scales,
      LawyerAiEntityType.secureChat => AppIcons.chat,
      _ => AppIcons.experience,
    },
  };

  /// "Matn bo'yicha" vosita nomi.
  static String tool(AppLocalizations l, LawyerAiTextTool t) => switch (t) {
    LawyerAiTextTool.summarize => l.lawyerAiToolSummarize,
    LawyerAiTextTool.chronology => l.lawyerAiToolChronology,
    LawyerAiTextTool.compare => l.lawyerAiToolCompare,
    LawyerAiTextTool.contradictions => l.lawyerAiToolContradictions,
    LawyerAiTextTool.missing => l.lawyerAiToolMissing,
    LawyerAiTextTool.deadlines => l.lawyerAiToolDeadlines,
    LawyerAiTextTool.questions => l.lawyerAiToolQuestions,
    LawyerAiTextTool.draft => l.lawyerAiToolDraft,
  };
}
