import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/documents/logic/doc_request_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_chat_action.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_feedback.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_request_header.dart';

/// Kutish bosqichlari (2026-11-20 — Buyurtma sahifasi uslubida): hujjat
/// tayyorlanmoqda, navbatchi advokat kutilmoqda, advokat ishni oldi, so'rov
/// yopilgan.
///
/// Har biri — ish kartasining pastida holat qatori (`StateBar`: belgi, nom,
/// izoh) va bitta amal (advokat ishlayotganda — "Advokat bilan chat",
/// tayyorlanayotganda va advokat kutilganda — "Holatni tekshirish"). Ranglar —
/// ko'k (jarayon) va kulrang (yopilgan).
class DocWaitingPanel extends ConsumerWidget {
  const DocWaitingPanel({super.key, required this.requestId, required this.state});

  final String requestId;
  final DocRequestState state;

  Future<void> _check(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    try {
      await ref.read(docRequestProvider(requestId).notifier).refresh();
    } catch (e) {
      if (context.mounted) showDocError(context, l.documentsStatusFailed, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = state;
    final idle = s.busy == DocBusy.none;
    final kind = docKindOfStage(s.stage);
    final line = docStateLine(l, kind);
    final bar = StateBar(icon: line.icon, title: line.title, text: line.text, tone: line.tone);

    final refreshing = s.busy == DocBusy.refreshing;
    final onCheck = idle ? () => _check(context, ref) : null;
    final check = WideButton(
      label: l.documentsCheckStatus,
      icon: AppIcons.refresh,
      kind: WideButtonKind.tonal,
      busy: refreshing,
      onPressed: onCheck,
    );
    // Kartada asosiy amal (chat) bo'lsa — yengilroq tugma.
    final checkLight = AppButton(
      label: l.documentsCheckStatus,
      kind: AppButtonKind.text,
      icon: AppIcons.refresh,
      wrapLabel: true,
      loading: refreshing,
      onPressed: onCheck,
    );
    final stopped = s.pollStopped
        ? StateBar(icon: AppIcons.timer, title: '', text: l.documentsStillPending, tone: StateBarTone.neutral)
        : null;

    final footer = switch (s.stage) {
      DocStage.claimed => <Widget>[
        bar,
        ?stopped,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DocChatAction(requestId: requestId, busy: s.busy),
            const SizedBox(height: 8),
            checkLight,
          ],
        ),
      ],
      DocStage.closed => <Widget>[bar],
      _ => <Widget>[bar, ?stopped, check],
    };

    return DocRequestHeader(req: s.req, kind: kind, footer: footer);
  }
}
