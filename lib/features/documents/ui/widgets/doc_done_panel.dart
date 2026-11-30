import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_chat_action.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_feedback.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_file_row.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_icons.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_link_row.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_request_header.dart';

/// Tayyor hujjat (2026-11-20 — Buyurtma sahifasi uslubida; foydalanuvchi:
/// "«ko'rish» degan tugma… hujjat to'liq original formatda ochilishi kerak"):
///
/// - ish kartasi (hamma qadam o'tilgan), pastida "Hujjatingiz tayyor" qatori,
///   fayl qatori, asosiy tugma "Hujjatni ko'rish" — fayl Bearer bilan olinadi
///   va ilova ichida, asl ko'rinishida ochiladi — va "Ulashish" (saqlash ham
///   shu oynada);
/// - advokat ishtirok etgan bo'lsa — "Advokat bilan chat".
class DocDonePanel extends ConsumerStatefulWidget {
  const DocDonePanel({super.key, required this.requestId, required this.state});

  final String requestId;
  final DocRequestState state;

  @override
  ConsumerState<DocDonePanel> createState() => _DocDonePanelState();
}

class _DocDonePanelState extends ConsumerState<DocDonePanel> {
  /// Fayl ulashish uchun olinmoqda (aylana "Ulashish" tugmasida).
  bool _sharing = false;

  DocRequestController get _notifier => ref.read(docRequestProvider(widget.requestId).notifier);

  /// Fayl (Bearer bilan) olinadi, keyin ko'rsatiladi yoki ulashiladi.
  Future<void> _file({required bool share}) async {
    final l = AppLocalizations.of(context);
    setState(() => _sharing = share);
    try {
      final file = await _notifier.fetchFile();
      if (file == null || !mounted) return;
      if (share) {
        await shareDocFile(context, file);
      } else {
        await openDocFile(context, file);
      }
    } catch (e) {
      if (mounted) showDocError(context, l.documentsFileError, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = widget.state;
    final idle = s.busy == DocBusy.none;
    final fileBusy = s.busy == DocBusy.file;
    final cf = s.req.contractFile;
    final fileName = cf?.fileName ?? '';
    final ext = fileName.isNotEmpty ? docFileExt(fileName) : extFromMime(cf?.mimeType);
    final lawyerInvolved = s.req.lawyerRequestActive || (s.req.assignedLawyerName ?? '').isNotEmpty;

    final view = WideButton(
      label: l.documentsDoneView,
      icon: AppIcons.visibility,
      busy: fileBusy && !_sharing,
      onPressed: idle ? () => _file(share: false) : null,
    );
    final share = WideButton(
      label: l.documentsShare,
      icon: AppIcons.share,
      kind: WideButtonKind.secondary,
      busy: fileBusy && _sharing,
      onPressed: idle ? () => _file(share: true) : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocRequestHeader(
          req: s.req,
          kind: DocCaseKind.ready,
          footer: [
            StateBar(icon: AppIcons.documentDone, title: l.documentsReady, text: l.documentsKeptInCabinet),
            DocFileRow(name: fileName.isNotEmpty ? fileName : l.documentsFileGeneric, ext: ext),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [view, const SizedBox(height: 8), share]),
          ],
        ),
        if (lawyerInvolved) ...[
          const SizedBox(height: 12),
          DocLinkRow(
            icon: AppIcons.chat,
            title: l.documentsChatOpen,
            busy: s.busy == DocBusy.chat,
            onTap: idle ? () => openDocRequestChat(context, ref, widget.requestId) : null,
          ),
        ],
      ],
    );
  }
}
