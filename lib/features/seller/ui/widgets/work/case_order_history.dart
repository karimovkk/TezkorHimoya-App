import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/case_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_history_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Bog'langan buyurtma" kapsulasining ichi (2026-11-21, advokat v3 "A";
/// avvalgi "Buyurtma tarixi" kartasi o'rnida): buyurtma holatlari tik
/// qadamlarda (eskidan yangiga; oxirgisi — joriy, ko'k), har birida izoh va
/// vaqt; ostida advokat qila oladigan keyingi qadamlar ([CaseRules.
/// sellerNextStatuses]). Qadam bosilsa — pastki oyna (izoh ixtiyoriy) →
/// `PATCH /orders/{id}/status {status, note?}`.
///
/// Xatolar: 409 — o'tish mumkin emas (xabar), 403 — tugmalar yo'qoladi
/// (xabar), 422 `note` — maydon ostida. Tarix kapsula ochilganda o'qiladi
/// (`GET /orders/{id}/status-history`).
///
/// Web: `components/portal/OrderStatusPanel.tsx` (`side="seller"`).
class CaseOrderHistory extends ConsumerStatefulWidget {
  const CaseOrderHistory({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<CaseOrderHistory> createState() => _CaseOrderHistoryState();
}

class _CaseOrderHistoryState extends ConsumerState<CaseOrderHistory> {
  /// Server holatni o'zgartirishga ruxsat bermadi (403) — tugmalar yo'q.
  bool _denied = false;

  static const _statuses = 'assets/images/statuses';
  static const _glyphs = 'assets/images/glyphs';

  /// Backend holatlari: buyurtma tasdiqlangan yoki rasmiylashtirilmoqda.
  static const _preparing = {'paid', 'waiting_payment', 'pending_payment', 'payment_pending'};

  /// Holat glifi (qadam doirasi).
  static String _glyphOf(String status) => switch (status.trim().toLowerCase()) {
    final s when _preparing.contains(s) => '$_statuses/accept.png',
    'accepted' || 'started' || 'in_progress' || 'quality_check' => '$_statuses/work.png',
    'result_ready' || 'delivered' || 'client_confirmation' || 'completed' || 'rated' => '$_statuses/done.png',
    'waiting_info' || 'waiting_docs' => '$_glyphs/hourglass.png',
    _ => '$_statuses/request.png',
  };

  Future<void> _move(String to) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(orderHistoryProvider(widget.orderId).notifier);
    final target = WorkLabels.orderStatus(l, to);
    String? notice;
    var denied = false;
    final ok = await showReasonSheet(
      context,
      icon: AppIcons.duoGavel,
      title: WorkLabels.flowAction(l, to),
      lead: l.sellerWorkV3CaseMoveLead(target),
      label: l.sellerWorkV3Note,
      helper: l.sellerWorkV3Optional,
      maxLength: 300,
      confirmLabel: l.commonSave,
      busyLabel: l.sellerWorkV3Saving,
      keepLabel: l.commonBack,
      textErrorKeys: const ['note'],
      submit: (_, note) => notifier.move(to, note: note),
      onError: (e) {
        if (e is ApiError && e.isForbidden) {
          denied = true;
          notice = l.sellerWorkFlowForbidden;
          return true;
        }
        if (e is ApiError && e.isConflict) {
          notice = l.sellerWorkFlowConflict;
          return true;
        }
        return false;
      },
    );
    if (!mounted) return;
    if (denied) setState(() => _denied = true);
    final text = notice;
    if (text != null) {
      showSnack(context, text);
    } else if (ok == true) {
      showSnack(context, l.sellerWorkFlowMoved(target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final value = ref.watch(orderHistoryProvider(widget.orderId));
    final rows = value.value ?? const [];
    final current = rows.isEmpty ? '' : rows.first.status.toLowerCase();
    final next = _denied ? const <String>[] : CaseRules.sellerNextStatuses(current);
    // Eskidan yangiga: oxirgisi — joriy holat.
    final chrono = rows.reversed.toList();
    final Widget history;
    if (value.isLoading && !value.hasValue) {
      history = const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Skeleton(height: 14), SizedBox(height: 12), Skeleton(width: 200, height: 14)],
      );
    } else if (value.hasError && !value.hasValue) {
      history = InlineAction(
        label: l.commonRetry,
        icon: AppIcons.refresh,
        chevron: false,
        onPressed: () => ref.invalidate(orderHistoryProvider(widget.orderId)),
      );
    } else if (chrono.isEmpty) {
      history = Text(l.sellerWorkFlowEmpty, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant));
    } else {
      history = VerticalSteps(
        nodeSize: 34,
        announce: false,
        current: chrono.length - 1,
        steps: [
          for (final e in chrono)
            VerticalStep(
              title: WorkLabels.orderStatus(l, e.status),
              text: [e.note, formatDateTime(e.at)].where((s) => s.isNotEmpty).join(workSep),
              image: _glyphOf(e.status),
              closed: const {'cancelled', 'canceled', 'declined', 'rejected'}.contains(e.status.toLowerCase()),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        history,
        if (next.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l.sellerWorkFlowNextStep, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in next) InlineAction(label: WorkLabels.flowAction(l, s), onPressed: () => _move(s)),
            ],
          ),
        ],
      ],
    );
  }
}
