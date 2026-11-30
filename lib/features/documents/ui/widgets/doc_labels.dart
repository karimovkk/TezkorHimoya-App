import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

/// Hujjat so'rovi holatining yorlig'i: o'z tarjimamiz, bo'lmasa server
/// yorlig'i (ilova yozuvida), bo'lmasa o'qiladigan ko'rinish (xom kod
/// ko'rsatilmaydi).
String docStatusLabel(AppLocalizations l, String status, {String serverLabel = ''}) {
  final s = status.trim().toLowerCase();
  final own = switch (s) {
    'ready_to_generate' => l.documentsStatusReadyToGenerate,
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
    _ => '',
  };
  if (own.isNotEmpty) return own;
  if (serverLabel.trim().isNotEmpty) return serverTextIn(l, serverLabel.trim());
  return s.isEmpty ? '' : humanizeSlug(s);
}

/// Katalog yo'nalishi nomi: kalit bo'yicha tarjima, bo'lmasa server nomi
/// (ilova yozuvida).
String docCategoryLabel(AppLocalizations l, String key, {String fallback = ''}) => switch (key) {
  'legal-doc-civil' => l.documentsCatCivil,
  'legal-doc-economic' => l.documentsCatEconomic,
  'legal-doc-administrative' => l.documentsCatAdministrative,
  'legal-doc-criminal' => l.documentsCatCriminal,
  _ => fallback.isNotEmpty ? serverTextIn(l, fallback) : humanizeSlug(key),
};

/// Shablon tili nomi.
String docLanguageLabel(AppLocalizations l, String code) => switch (code) {
  'uz-cyrl' => l.documentsLangUzCyrl,
  'uz-latn' => l.documentsLangUzLatn,
  'ru' => l.documentsLangRu,
  'en' => l.documentsLangEn,
  _ => code,
};

/// Ish kartasidagi 4 qadam nomi (`CaseStepTrack`): javoblar (advokat
/// oqimida — so'rov), qabul, jarayonda (Buyurtmalardagi so'z;
/// "Tayyorlanmoqda" tor ekranda katta matnda sig'masdi), tayyor.
List<String> docStepLabels(AppLocalizations l, {bool lawyerFlow = false}) => [
  lawyerFlow ? l.documentsFlowStepRequest : l.documentsFlowStepAnswers,
  l.documentsFlowStepAccept,
  l.documentsFlowStepWork,
  l.documentsStepReady,
];

/// Ish kartasi boshidagi yozuvlar: "ISH", "Advokat", "Tayinlanmoqda".
CaseLabels docCaseLabels(AppLocalizations l) => CaseLabels(
  caseLabel: l.documentsFlowCase,
  specialist: l.documentsFlowLawyer,
  assigning: l.documentsFlowAssigning,
  copy: l.commonCopy,
);

/// Holat qatori: belgi, sarlavha, izoh va ohang.
typedef DocStateLine = ({IconData icon, String title, String text, StateBarTone tone});

/// Ish holatining qatori (`StateBar`). [brief] — ro'yxat kartasi uchun qisqa
/// izoh; so'rov sahifasida — to'liq. Ohanglar faqat ko'k (jarayon) va
/// kulrang (yopilgan) — sariq va yashil yo'q.
DocStateLine docStateLine(AppLocalizations l, DocCaseKind kind, {bool brief = false}) => switch (kind) {
  DocCaseKind.preparing || DocCaseKind.hidden => (
    icon: AppIcons.hourglass,
    title: l.documentsGeneratingTitle,
    text: brief ? l.documentsFlowGeneratingShort : l.documentsGeneratingSub,
    tone: StateBarTone.info,
  ),
  DocCaseKind.lawyerWait => (
    icon: AppIcons.hourglass,
    title: l.documentsLawyerReviewStatus,
    text: brief ? l.documentsFlowLawyerWaitShort : l.documentsLawyerReviewSub,
    tone: StateBarTone.info,
  ),
  DocCaseKind.lawyerWork => (
    icon: AppIcons.work,
    title: l.documentsClaimedTitle,
    text: brief ? l.documentsFlowClaimedShort : l.documentsClaimedSub,
    tone: StateBarTone.info,
  ),
  DocCaseKind.ready => (
    icon: AppIcons.documentDone,
    title: l.documentsStatusFileReady,
    text: '',
    tone: StateBarTone.info,
  ),
  DocCaseKind.closed => (
    icon: AppIcons.lock,
    title: l.documentsClosedTitle,
    text: brief ? '' : l.documentsClosedText,
    tone: StateBarTone.neutral,
  ),
};
