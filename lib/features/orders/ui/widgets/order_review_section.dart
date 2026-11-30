import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_section.dart';

/// Bo'lim qismi: so'rov holati (ko'rib chiqilmoqda, qaror) yoki yangi so'rov
/// ("Muammo bormi?" kapsulasi — `OrderProblemPanel`).
enum OrderReviewPart { status, request }

/// Bekor qilish so'rovi: ko'rib chiqilayotgan so'rov, qaror va operator ochgan
/// alohida muhokama chati. Yangi so'rov ("Muammo bormi?") — sahifa pastidagi
/// kapsulada (server `can_request_cancellation` bersa).
class OrderReviewSection extends StatelessWidget {
  const OrderReviewSection({super.key, required this.order, required this.phase});

  final MarketOrder order;
  final MarketPhase phase;

  /// Shu qismda ko'rsatiladigan narsa bormi.
  static bool shows(MarketOrder o, MarketPhase phase, {OrderReviewPart part = OrderReviewPart.status}) {
    final v = _View.of(o, phase);
    return part == OrderReviewPart.request ? v.request : v.review || v.resolved;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final body = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final review = order.cancellationReview;
    final v = _View.of(order, phase);
    final room = review?.discussionRoomFor(order.roomId) ?? '';
    final discussion = room.isEmpty ? null : _Discussion(room: room, closed: review!.discussionClosedFor(room));
    final cards = <Widget>[];

    if (v.review) {
      final lead = order.clientMessage.isNotEmpty
          ? serverText(context, order.clientMessage)
          : (review?.requesterRole == 'client' ? l.ordersReviewByMe : l.ordersReviewBySeller);
      cards.add(
        OrderSection(
          icon: AppIcons.hourglass,
          title: l.ordersReviewTitle,
          subtitle: review?.createdAt != null ? l.ordersReviewSent(formatDateTime(review!.createdAt)) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(lead, style: body),
              if ((review?.reason ?? '').isNotEmpty) ...[
                const SizedBox(height: 12),
                _Quote(label: l.ordersReviewReasonLabel, text: review!.reason),
              ],
              // Qaror chiqqach muhokama qaror kartasida ko'rsatiladi.
              if (discussion != null && !v.resolved) ...[const SizedBox(height: 14), discussion],
            ],
          ),
        ),
      );
    }
    if (v.resolved) {
      final r = review!;
      final note = r.clientVisibleReason.trim();
      cards.add(
        OrderSection(
          icon: AppIcons.gavel,
          title: l.ordersReviewResolvedTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                orderOutcomeText(l, r.action),
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Quote(label: l.ordersReviewResolvedNote, text: localizeServerText(note, lang)),
              ],
              if (discussion != null) ...[const SizedBox(height: 14), discussion],
            ],
          ),
        ),
      );
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i++) ...[if (i > 0) const SizedBox(height: 12), cards[i]],
      ],
    );
  }
}

/// Qaysi kartalar ko'rinadi.
class _View {
  const _View({required this.review, required this.resolved, required this.request});

  final bool review;
  final bool resolved;
  final bool request;

  factory _View.of(MarketOrder o, MarketPhase phase) {
    final r = o.cancellationReview;
    final resolved = r?.isResolved ?? false;
    final review = phase == MarketPhase.review || (r != null && !resolved);
    final request = (o.canRequestCancellation ?? false) && !(r != null && !resolved) && !review;
    return _View(review: review, resolved: resolved, request: request);
  }
}

/// Sarlavhali iqtibos (sabab, operator izohi).
class _Quote extends StatelessWidget {
  const _Quote({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ColoredBox(
        color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 3, child: ColoredBox(color: cs.primary.withValues(alpha: 0.5))),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alohida muhokama chati (xizmat chati o'zgarmaydi). Yopilgan bo'lsa —
/// faqat tarix.
class _Discussion extends StatelessWidget {
  const _Discussion({required this.room, required this.closed});

  final String room;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void open() => context.push(Routes.clientChat(room));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StateBar(
          icon: closed ? AppIcons.lock : AppIcons.chat,
          tone: closed ? StateBarTone.neutral : StateBarTone.info,
          title: '',
          text: closed ? l.ordersReviewDiscussionClosed : l.ordersReviewDiscussionText,
        ),
        const SizedBox(height: 10),
        if (closed)
          WideButton(
            label: l.ordersReviewDiscussionHistory,
            icon: AppIcons.history,
            kind: WideButtonKind.tonal,
            onPressed: open,
          )
        else
          WideButton(label: l.ordersReviewDiscussionOpen, icon: AppIcons.chats, onPressed: open),
      ],
    );
  }
}
