import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_reason_sheet.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_review_section.dart';

/// "Muammo bormi?" kapsulasining ichi — faqat backend ruxsat bersa:
///
/// - "Bekor qilish" ([clientCanCancel], `cancel_url`) — qizil chegarali
///   tugma, sabab so'raydigan pastki oyna (sabab ixtiyoriy);
/// - "Bekor qilishni so'rash" (`can_request_cancellation`, ochiq so'rov
///   bo'lmasa) — sabab kamida 3 belgi; 409 "allaqachon ochiq" va 403 — xabar.
class OrderProblemPanel extends ConsumerWidget {
  const OrderProblemPanel({super.key, required this.order, required this.phase});

  final MarketOrder order;
  final MarketPhase phase;

  static const _reviewMin = 3;
  static const _reviewMax = 2000;

  /// Kapsula kerakmi.
  static bool shows(MarketOrder o, MarketPhase phase) =>
      clientCanCancel(o, phase) || OrderReviewSection.shows(o, phase, part: OrderReviewPart.request);

  /// Kapsula ostidagi qisqa qiymat.
  static String summary(AppLocalizations l, MarketOrder o, MarketPhase phase) =>
      clientCanCancel(o, phase) ? l.ordersCancelTitle : l.ordersReviewRequest;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(orderDetailProvider(order.id).notifier);
    await showOrderReasonSheet(
      context,
      icon: AppIcons.duoWarning,
      title: l.ordersCancelTitle,
      lead: l.ordersCancelLead,
      label: l.ordersReason,
      hint: l.ordersReasonHint,
      helper: l.ordersOptional,
      confirmLabel: l.ordersCancelConfirm,
      busyLabel: l.ordersCancelling,
      keepLabel: l.ordersKeep,
      maxLength: 500,
      danger: true,
      submit: notifier.cancel,
    );
  }

  Future<void> _request(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(orderDetailProvider(order.id).notifier);
    await showOrderReasonSheet(
      context,
      icon: AppIcons.duoSupport,
      title: l.ordersReviewDialogTitle,
      lead: l.ordersReviewDialogLead,
      label: l.ordersReviewReason,
      hint: l.ordersReviewReasonHint,
      confirmLabel: l.ordersReviewSubmit,
      busyLabel: l.ordersReviewSending,
      keepLabel: l.ordersKeep,
      minLength: _reviewMin,
      maxLength: _reviewMax,
      tooShortText: l.ordersReviewReasonShort(_reviewMin),
      submit: notifier.requestCancellationReview,
      onError: (e) {
        if (e is! ApiError) return false;
        final code = e.errorCode;
        if (e.isConflict && RegExp('exist|already|open').hasMatch(code)) {
          showSnack(context, l.ordersReviewAlreadyOpen);
          notifier.refresh().catchError((_) {});
          return true;
        }
        if (e.isForbidden) {
          showSnack(context, '${l.ordersReviewError}\n${errorText(context, e)}');
          return true;
        }
        return false;
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cancel = clientCanCancel(order, phase);
    final request = OrderReviewSection.shows(order, phase, part: OrderReviewPart.request);
    final body = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(request ? l.ordersReviewProblemLead : l.ordersCancelProblemLead, style: body),
        if (request) ...[
          const SizedBox(height: 12),
          WideButton(
            label: l.ordersReviewRequest,
            icon: AppIcons.support,
            kind: WideButtonKind.secondary,
            onPressed: () => _request(context, ref),
          ),
        ],
        if (cancel) ...[
          const SizedBox(height: 12),
          WideButton(
            label: l.ordersCancel,
            icon: AppIcons.close,
            kind: WideButtonKind.dangerOutline,
            onPressed: () => _cancel(context, ref),
          ),
        ],
      ],
    );
  }
}
