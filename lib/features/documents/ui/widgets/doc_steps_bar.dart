import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';

import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';

/// Hujjat ishining 4 qadami (2026-11-20 — Buyurtmalar va bosh sahifadagi
/// tasdiqlangan kuzatuv, `CaseStepTrack`): Javoblar (advokat oqimida —
/// So'rov) → Qabul → Jarayonda → Tayyor. Doiralar ichida holat
/// belgilari; o'tilgan — to'q, hozirgisi — ko'k, keyingisi — kulrang; tayyor
/// hujjatda hammasi o'tilgan. Yopilgan so'rovda yo'l chizilmaydi.
class DocStepsBar extends StatelessWidget {
  const DocStepsBar({super.key, required this.kind, this.lawyerFlow = false});

  final DocCaseKind kind;
  final bool lawyerFlow;

  /// Yo'l chiziladimi (yopilgan so'rovda — yo'q).
  static bool shows(DocCaseKind kind) => docCaseStep(kind) > 0;

  @override
  Widget build(BuildContext context) {
    final step = docCaseStep(kind);
    if (step == 0) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return CaseStepTrack(
      step: step,
      labels: docStepLabels(l, lawyerFlow: lawyerFlow),
      semanticsLabel: '${l.documentsFlowStepN(step)} · ${docStateLine(l, kind).title}',
      allPassed: kind == DocCaseKind.ready,
    );
  }
}
