import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_steps_bar.dart';

/// "Yuridik hujjatlarim" kartasi (2026-11-20 — Buyurtmalar ro'yxatidagi
/// "Tanish karta" uslubida):
///
/// - jarayondagi hujjat — ish kartasi (`CaseCard`): chapda "ISH" va ko'k raqam;
///   advokat oqimida o'ngda advokat (tayinlanmagan — "Tayinlanmoqda");
///   hujjat nomi (2 qatorgacha, "…" yo'q); 4 qadam (Javoblar → Qabul →
///   Jarayonda → Tayyor); pastda holatga qarab bitta narsa: advokat
///   ishlayotgan bo'lsa — "Advokat bilan chat", qolganida — holat qatori
///   (`StateBar`, qisqa izoh bilan);
/// - tayyor va yopilgan hujjat — ixcham karta: holat doirasi, nom, raqam,
///   holat va sana; tayyor hujjatda "Hujjatni ko'rish" (ilova ichida ochiladi
///   — avval "Yuklab olish" deb atalgan edi); chat — hujjat sahifasida.
///
/// Ranglar: faqat ko'k, to'q va kulrang. Butun karta bosiladi (so'rov
/// sahifasi). Ko'rsatilmaydigan qatorlar ro'yxatga kirmaydi ([docFlowVisible]).
class DocFlowTile extends StatelessWidget {
  const DocFlowTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onView,
    required this.onChat,
    this.viewing = false,
    this.chatting = false,
  });

  final DocFlowItem item;
  final VoidCallback onTap;

  /// Tayyor faylni ko'rish (Bearer bilan olinadi, ilova ichida ochiladi).
  final VoidCallback onView;
  final VoidCallback onChat;

  /// Fayl olinmoqda / chat xonasi olinmoqda (ikkala tugma ham to'xtaydi).
  final bool viewing;
  final bool chatting;

  @override
  Widget build(BuildContext context) {
    final kind = docFlowKindOf(item);
    if (docFinished(kind)) return _CompactCard(tile: this, kind: kind);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lawyer = docFlowLawyerOf(item);
    final header = item.workId.isNotEmpty || lawyer
        ? CaseHeader(
            workId: item.workId,
            seller: item.assignedLawyer?.name ?? '',
            labels: docCaseLabels(l),
            showSeller: lawyer,
          )
        : null;
    final title = LineFitText(
      docFlowTitle(context, item),
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    return CaseCard(
      onTap: onTap,
      header: header ?? title,
      title: header == null ? null : title,
      track: DocStepsBar(kind: kind, lawyerFlow: lawyer),
      footer: _footer(context, kind),
      footerGap: 14,
    );
  }

  List<Widget> _footer(BuildContext context, DocCaseKind kind) {
    final l = AppLocalizations.of(context);
    final line = docStateLine(l, kind, brief: true);
    final bar = StateBar(icon: line.icon, title: line.title, text: line.text, tone: line.tone);
    final meeting = (item.meeting?.active ?? false)
        ? StateBar(icon: AppIcons.videoCall, title: l.documentsMeetingActive)
        : null;
    final busy = viewing || chatting;
    Widget chat() => WideButton(
      label: l.documentsChatOpen,
      icon: AppIcons.chat,
      height: 46,
      busy: chatting,
      onPressed: busy ? null : onChat,
    );
    return switch (kind) {
      // Advokat ishlamoqda: chat ochiq bo'lsa — kartaning yagona amali.
      DocCaseKind.lawyerWork => [?meeting, if (_hasChat) chat() else bar],
      _ => [?meeting, bar],
    };
  }

  /// Chat bor: xona ochilgan yoki advokat ishni olgan.
  bool get _hasChat => item.secureChatRoomId.isNotEmpty || item.assignedLawyer != null;
}

/// Qator nomi: o'z nomi, bo'lmasa so'ralgan hujjat turi (backend matni —
/// ilova yozuvida), bo'lmasa "Nomsiz".
String docFlowTitle(BuildContext context, DocFlowItem item) {
  if (item.title.isNotEmpty) return serverText(context, item.title);
  if (item.requestedDocumentType.isNotEmpty) return serverText(context, item.requestedDocumentType);
  return AppLocalizations.of(context).commonUntitled;
}

/// Tayyor yoki yopilgan hujjat — ixcham karta.
class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.tile, required this.kind});

  final DocFlowTile tile;
  final DocCaseKind kind;

  static const _node = 38.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final item = tile.item;
    final ready = kind == DocCaseKind.ready;
    final date = formatDate(ready ? (item.updatedAt ?? item.createdAt) : item.createdAt);
    final state = ready
        ? (date.isEmpty ? l.documentsStatusFileReady : l.documentsFlowReadyAt(date))
        : [docStatusLabel(l, item.status, serverLabel: item.statusLabel), if (date.isNotEmpty) date].join(' · ');
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    return AppCard(
      onTap: tile.onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CaseStepNode(index: CaseStepTrack.steps - 1, size: _node, closed: !ready, state: CaseNodeState.passed),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LineFitText(
                        docFlowTitle(context, item),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (item.workId.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        // Raqam bo'linmaydi: juda tor joyda biroz kichrayadi.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('#${item.workId}', style: muted, maxLines: 1, softWrap: false),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        state,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: ready ? cs.onSurface : cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (ready) ...[
            const SizedBox(height: 12),
            WideButton(
              label: l.documentsDoneView,
              icon: AppIcons.visibility,
              kind: WideButtonKind.tonal,
              height: 46,
              busy: tile.viewing,
              onPressed: tile.viewing || tile.chatting ? null : tile.onView,
            ),
          ],
        ],
      ),
    );
  }
}
