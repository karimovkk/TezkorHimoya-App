import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_view.dart';

/// Hujjat so'rovining ish kartasi — mijozning tasdiqlangan "Jarayondagi
/// ishlar" kartasi ([CaseCard]): chapda "ISH" va so'rov raqami (sahifada
/// bosilsa nusxalanadi), o'ngda "Mijoz", ismi va avatar; hujjat nomi va mijoz
/// so'ragan tur (ro'yxatda; sahifada — sarlavhada); navbat oqimida 4 qadam;
/// [footer] — holat qatori ([docJobStateBar]) va bitta amal.
class DocJobCard extends StatelessWidget {
  const DocJobCard({
    super.key,
    required this.request,
    this.badge,
    this.detail = false,
    this.footer = const [],
    this.onTap,
  });

  final LawyerDocRequest request;

  /// Holat belgisi (null — [DocRules.badge]; navbatdan oldingi yozuvda — '').
  final String? badge;
  final bool detail;
  final List<Widget> footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    final title = DocJobView.title(context, r);
    final type = DocJobView.type(context, r, title);
    final b = badge ?? (r.poolFlow ? DocRules.badge(r) : '');
    final step = DocJobView.step(b);
    final labels = DocJobView.labels(l);
    final number = r.requestWorkId;
    return CaseCard(
      onTap: onTap,
      header: workCaseHeader(context, number: number, client: r.clientName, copy: detail),
      title: detail
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HyphenWrapText(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600)),
                if (type.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  FitText(type, style: theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ],
            ),
      track: r.poolFlow
          ? CaseStepTrack(
              step: step,
              labels: labels,
              images: DocJobView.glyphs,
              semanticsLabel: '${l.ordersStepCount(step)} · ${labels[step - 1]}',
              allPassed: b == 'sent',
            )
          : null,
      footer: footer,
      footerGap: 14,
    );
  }
}

/// Hujjat so'rovi holati — karta ichidagi bitta qator:
///
/// - navbatdan oldingi yozuv: holat nomi va "Tayyor DOCX ni yuklang…";
/// - yuborilgan: "Hujjat mijozga yuborildi — u ilovada yuklab olishi mumkin" (kulrang);
/// - muharrir yopiq: qulf va server sababi (kulrang);
/// - olinmagan: "Bu ish hali olinmagan";
/// - tayyor: "Hujjat tayyor"; olingan / jarayonda: "Hujjatni tayyorlang".
StateBar docJobStateBar(BuildContext context, LawyerDocRequest r, {String? badge, bool delivered = false}) {
  final l = AppLocalizations.of(context);
  final b = badge ?? (r.poolFlow ? DocRules.badge(r, delivered: delivered) : '');
  if (!r.poolFlow && !delivered) {
    // Navbatdan oldingi yozuv — advokat nuqtai nazaridan (mijozning "Advokat
    // tekshiruviga yuborildi" holati emas): hujjatni tayyorlab yuborish.
    return StateBar(icon: AppIcons.editNote, title: l.sellerWorkV3DocPrepare, text: l.sellerWorkV3DocLegacyText);
  }
  if (delivered || b == 'sent') {
    // Bitta jumla ("Hujjat mijozga yuborildi — u ilovada yuklab olishi mumkin"): sarlavha takrorlanmaydi.
    return StateBar(icon: AppIcons.send, title: '', text: l.sellerWorkDocDeliveredText, tone: StateBarTone.neutral);
  }
  if (DocRules.blocked(r)) {
    return StateBar(
      icon: AppIcons.lock,
      title: l.sellerWorkDocLocked,
      text: r.editorBlockReason.isNotEmpty ? serverText(context, r.editorBlockReason) : '',
      tone: StateBarTone.neutral,
    );
  }
  return switch (b) {
    'new' => StateBar(
      icon: AppIcons.handshake,
      title: l.sellerWorkDocNeedClaimTitle,
      text: l.sellerWorkDocNeedClaimLead,
    ),
    'ready' => StateBar(icon: AppIcons.documentDone, title: l.sellerWorkDocStatusFileReady),
    _ => StateBar(icon: AppIcons.editNote, title: l.sellerWorkV3DocPrepare, text: l.sellerWorkV3DocPrepareText),
  };
}
