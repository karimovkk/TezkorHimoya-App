import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_cancellation_review.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Muammo bormi?" kapsulasining ichi: bekor qilish so'rovi (sabab va
/// yuborilgan vaqt), operator qarori (natija, izoh), alohida
/// muhokama chati, "Bekor qilishni so'rash" (sabab kamida 3 belgi — pastki
/// oynada) va — server aniq ruxsat bersa — "Buyurtmani bekor qilish" (sabab
/// ixtiyoriy). Material dialog yo'q; qoidalar o'zgarmagan: so'rov allaqachon
/// ochiq bo'lsa (409) — muvaffaqiyat, buyurtma yangilanadi; 403 — tugma
/// yashiriladi ([onRefused]).
///
/// Web: `components/marketplace/order/CancellationRequest.tsx`, `OrderActions.tsx`.
class SellerOrderProblem extends ConsumerWidget {
  const SellerOrderProblem({super.key, required this.view, required this.refused, required this.onRefused});

  final SellerOrderView view;

  /// Server rad etgan amallar: `review`, `cancel`.
  final Set<String> refused;
  final void Function(String action) onRefused;

  static const reasonMin = 3;
  static const reasonMax = 2000;
  static const cancelMax = 500;

  static bool _reviewOpen(SellerOrderView v) => v.reviewPending && !v.reviewResolved;
  static bool _resolved(SellerOrderView v) => v.reviewResolved && v.order.cancellationReview != null;
  static bool _canAsk(SellerOrderView v, Set<String> refused) => v.canAskCancellation && !refused.contains('review');
  static bool _canCancel(SellerOrderView v, Set<String> refused) => v.canCancel && !refused.contains('cancel');

  /// Kapsulada ko'rsatadigan narsa bormi.
  static bool shows(SellerOrderView v, Set<String> refused) =>
      (v.showCancellationSection && (_reviewOpen(v) || _resolved(v) || _canAsk(v, refused))) || _canCancel(v, refused);

  /// Kapsula ostidagi qisqa qiymat.
  static String summary(AppLocalizations l, SellerOrderView v, Set<String> refused) {
    // So'rov ko'rib chiqilayotgani ish kartasining holat qatorida (bir marta).
    if (_reviewOpen(v)) return '';
    if (_resolved(v)) return WorkLabels.outcome(l, v.order.cancellationReview!.action);
    if (_canAsk(v, refused)) return l.sellerWorkCancelRequest;
    return l.sellerWorkCancelOrderTitle;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final v = view;
    final r = v.order.cancellationReview;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final children = <Widget>[];
    void gap() {
      if (children.isNotEmpty) children.add(const SizedBox(height: 14));
    }

    if (v.showCancellationSection && _reviewOpen(v)) {
      if (r != null && r.reason.isNotEmpty) children.add(QuoteBlock(r.reason, label: l.sellerWorkCancelReviewReason));
      if (r?.createdAt != null) {
        children.addAll([
          const SizedBox(height: 6),
          Text(l.sellerWorkCancelReviewSent(formatDateTime(r!.createdAt)), style: muted),
        ]);
      }
      final chat = _discussion(context, r);
      if (chat != null) {
        gap();
        children.add(chat);
      }
    }
    if (v.showCancellationSection && _resolved(v)) {
      final rr = r!;
      gap();
      children.add(
        Text(
          WorkLabels.outcome(l, rr.action),
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.4),
        ),
      );
      if (rr.clientVisibleReason.trim().isNotEmpty) {
        children.addAll([
          const SizedBox(height: 8),
          QuoteBlock(rr.clientVisibleReason.trim(), label: l.sellerWorkCancelResolvedNote),
        ]);
      }
      final chat = _discussion(context, rr);
      if (chat != null) {
        children.addAll([const SizedBox(height: 14), chat]);
      }
    }
    if (v.showCancellationSection && _canAsk(v, refused)) {
      gap();
      children.addAll([
        Text(l.sellerWorkCancelProblemLead, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        const SizedBox(height: 12),
        WideButton(
          label: l.sellerWorkCancelRequest,
          icon: AppIcons.support,
          kind: WideButtonKind.secondary,
          onPressed: () => unawaited(_request(context, ref)),
        ),
      ]);
    }
    if (_canCancel(v, refused)) {
      gap();
      children.add(
        WideButton(
          label: l.sellerWorkCancelOrderTitle,
          icon: AppIcons.close,
          kind: WideButtonKind.dangerOutline,
          onPressed: () => unawaited(_cancel(context, ref)),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  /// Alohida muhokama chati (operator bilan): asosiy xizmat chatidan farqli
  /// xona bo'lsa — ochiq yoki faqat o'qish uchun.
  Widget? _discussion(BuildContext context, SellerCancellationReview? r) {
    if (r == null) return null;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final o = view.order;
    final raw = r.discussionRoomId.isNotEmpty ? r.discussionRoomId : r.groupChatRoomId;
    if (raw.isEmpty || raw == o.roomId || raw == r.serviceChatRoomId) return null;
    final closed = r.discussionReadOnly && r.discussionRoomId == raw;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          closed ? l.sellerWorkCancelDiscussionClosed : l.sellerWorkCancelGroupChatText,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: 10),
        WideButton(
          label: closed ? l.sellerWorkCancelDiscussionHistory : l.sellerWorkCancelOpenGroupChat,
          icon: closed ? AppIcons.chats : AppIcons.support,
          kind: WideButtonKind.tonal,
          onPressed: () => openRoute(context, Routes.sellerChat(raw)),
        ),
      ],
    );
  }

  /// Bekor qilishni so'rash: sabab kamida [reasonMin] belgi. So'rov allaqachon
  /// ochiq bo'lsa (409) — natija bir xil, buyurtma yangilanadi.
  Future<void> _request(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(sellerOrderProvider(view.order.id).notifier);
    await showReasonSheet(
      context,
      icon: AppIcons.duoSupport,
      title: l.sellerWorkCancelDialogTitle,
      lead: l.sellerWorkCancelDialogLead,
      label: l.sellerOrdersReason,
      hint: l.sellerWorkCancelReasonPh,
      minLength: reasonMin,
      maxLength: reasonMax,
      tooShortText: l.sellerWorkCancelReasonShort(reasonMin),
      confirmLabel: l.sellerWorkCancelSubmit,
      busyLabel: l.sellerWorkCancelSubmit,
      keepLabel: l.commonBack,
      errorCodes: workErrorCodes(l),
      textErrorKeys: const ['reason'],
      submit: (_, reason) async {
        try {
          await notifier.requestCancellationReview(reason);
        } on ApiError catch (e) {
          if (e.isConflict && RegExp('exist|already|open').hasMatch(e.errorCode)) {
            await notifier.refresh().catchError((_) {});
            return;
          }
          if (e.isForbidden) onRefused('review');
          if (e.isConflict) unawaited(notifier.refresh().catchError((_) {}));
          rethrow;
        }
      },
    );
  }

  /// Buyurtmani bekor qilish (server aniq ruxsat bergan): sabab ixtiyoriy.
  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(sellerOrderProvider(view.order.id).notifier);
    await showReasonSheet(
      context,
      icon: AppIcons.cancel,
      title: l.sellerWorkCancelOrderTitle,
      lead: l.sellerWorkCancelOrderLead,
      label: l.sellerOrdersReason,
      helper: l.sellerOrdersOptional,
      maxLength: cancelMax,
      confirmLabel: l.sellerWorkCancelOrderConfirm,
      busyLabel: l.sellerWorkCancelOrderConfirm,
      keepLabel: l.commonBack,
      danger: true,
      errorCodes: workErrorCodes(l),
      textErrorKeys: const ['reason'],
      submit: (_, reason) async {
        try {
          await notifier.cancel(reason);
        } on ApiError catch (e) {
          if (e.isForbidden) onRefused('cancel');
          rethrow;
        }
      },
    );
  }
}
