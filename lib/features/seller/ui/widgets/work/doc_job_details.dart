import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/client_phone_text.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Mijoz ma'lumotlari" kapsulasining ichi: mijoz ehtiyoji (iqtibos, uzun
/// bo'lsa "Batafsil"), u to'ldirgan ma'lumotlar (maydon nomi web'dagidek —
/// odam o'qiydigan ko'rinishda), mijoz va telefoni (faqat yashirilgan
/// ko'rinishda), so'ralgan hujjat, ish turi, xizmat, sana va ([template] —
/// topshirish qadamlari ko'rinmaganda) asl shablon. Bo'sh qatorlar yo'q.
///
/// Web: `DocumentRequestsInbox.tsx` (`FulfillModal`: need, answers, template).
class DocJobDetails extends ConsumerWidget {
  const DocJobDetails({super.key, required this.request, this.template = true});

  final LawyerDocRequest request;
  final bool template;

  /// Kapsula ostidagi qisqa qiymat: mijoz va ish turi.
  static String summary(AppLocalizations l, LawyerDocRequest r) =>
      [if (r.clientName.isNotEmpty) r.clientName, if (r.flow.isNotEmpty) WorkLabels.flow(l, r.flow)].join(workSep);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    final answers = r.answers.entries.where((e) => e.value != null && '${e.value}'.trim().isNotEmpty).toList();
    final tpl = r.templateFile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuoteBlock(r.need.isNotEmpty ? r.need : '—', label: l.sellerWorkDocNeed),
        const SizedBox(height: 14),
        if (answers.isNotEmpty) ...[
          Text(
            l.sellerWorkDocAnswers,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          for (final e in answers) CaseFact(label: WorkLabels.humanize(e.key), value: '${e.value}'),
        ],
        CaseFact(label: l.sellerWorkFactClient, value: r.clientName),
        CaseFact(
          label: l.sellerWorkV3ClientPhone,
          value: ClientPhoneText.textOf(l, phone: r.clientPhone, gate: r.clientPhoneGate),
        ),
        CaseFact(label: l.sellerWorkDocDocument, value: serverText(context, r.requestedDocumentType.trim())),
        CaseFact(label: l.sellerWorkV3CaseType, value: r.flow.isEmpty ? '' : WorkLabels.flow(l, r.flow)),
        CaseFact(label: l.sellerWorkDocService, value: serverText(context, r.serviceName)),
        CaseFact(label: l.sellerWorkDocCreated, value: formatDateTime(r.createdAt)),
        if (template && tpl != null && tpl.hasFile && tpl.url.isNotEmpty)
          CaseFact(
            label: l.sellerWorkDocTemplate,
            child: CaseFileRow(
              name: tpl.fileName.isNotEmpty ? tpl.fileName : l.sellerWorkDocTemplate,
              download: () => ref.read(docRecordProvider(r.id).notifier).download(tpl.url),
            ),
          ),
      ],
    );
  }
}
