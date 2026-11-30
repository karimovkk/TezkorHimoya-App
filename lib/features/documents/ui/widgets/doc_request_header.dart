import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_steps_bar.dart';

/// Hujjat nomi: o'z nomi, bo'lmasa so'ralgan hujjat turi (backend matni —
/// ilova yozuvida), bo'lmasa "Nomsiz".
String docRequestTitle(BuildContext context, DocRequest req) {
  if (req.title.isNotEmpty) return serverText(context, req.title);
  if (req.requestedDocumentType.isNotEmpty) return serverText(context, req.requestedDocumentType);
  return AppLocalizations.of(context).commonUntitled;
}

/// So'rovda advokat ishtirok etadimi (kartada "Advokat" bloki va birinchi
/// qadam — "So'rov").
bool docLawyerFlowOf(DocRequest req, DocCaseKind kind) =>
    req.lawyerRequestActive ||
    isLawyerHeld(req) ||
    (req.assignedLawyerName ?? '').isNotEmpty ||
    kind == DocCaseKind.lawyerWait ||
    kind == DocCaseKind.lawyerWork;

/// So'rov sahifasining boshi (2026-11-20 — Buyurtma sahifasi uslubida):
/// hujjat nomi (2 qatorgacha, "…" yo'q) va yaratilgan sana, ostida ish
/// kartasi (`CaseCard`): "ISH" va raqam (bosilsa nusxalanadi), advokat
/// oqimida — advokat; 4 qadamli kuzatuv ([DocStepsBar]) va pastda bosqichning
/// holat qatori va amallari ([footer] — panel beradi).
class DocRequestHeader extends StatelessWidget {
  const DocRequestHeader({super.key, required this.req, required this.kind, this.footer = const []});

  final DocRequest req;
  final DocCaseKind kind;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lawyer = docLawyerFlowOf(req, kind);
    final hasHeader = req.workId.isNotEmpty || lawyer;
    final caseHeader = hasHeader
        ? CaseHeader(
            workId: req.workId,
            seller: req.assignedLawyerName ?? '',
            labels: docCaseLabels(l),
            showSeller: lawyer,
            onCopy: req.workId.isNotEmpty ? () => _copy(context, req.workId) : null,
          )
        : null;
    final track = DocStepsBar.shows(kind) ? DocStepsBar(kind: kind, lawyerFlow: lawyer) : null;
    // Birinchi bo'lak — karta boshi (raqam bo'lmasa — kuzatuv, u ham bo'lmasa — holat qatori);
    // hech biri bo'lmasa — karta yo'q.
    final first = caseHeader ?? track ?? (footer.isNotEmpty ? footer.first : null);
    final rest = caseHeader != null || track != null ? footer : footer.skip(1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: LineFitText(
            docRequestTitle(context, req),
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
          ),
        ),
        if (req.createdAt != null) ...[
          const SizedBox(height: 4),
          Text(
            l.documentsRequestCreatedAt(formatDateTime(req.createdAt)),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        if (first != null) ...[
          const SizedBox(height: 14),
          CaseCard(header: first, track: caseHeader != null ? track : null, footer: rest, footerGap: 14),
        ],
      ],
    );
  }

  static Future<void> _copy(BuildContext context, String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (context.mounted) showSnack(context, l.commonCopied);
  }
}
