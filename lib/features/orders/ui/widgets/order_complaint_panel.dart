import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_complaint.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_countdown.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

/// Sifat bo'yicha shikoyat (baholash kartasida; faqat server `available`
/// desa). Avval bitta qator va "Shikoyat qilish", bosilsa — maydon (sabab
/// kamida 10 belgi): yo'riqnoma qisqa savol, namuna va talab — maydon ostida
/// oddiy matn (o'raladi, kesilmaydi). [divider] — ko'rinsa, tepada ajratuvchi
/// chiziq.
class OrderComplaintPanel extends ConsumerStatefulWidget {
  const OrderComplaintPanel({super.key, required this.order, this.divider = false});

  final MarketOrder order;
  final bool divider;

  @override
  ConsumerState<OrderComplaintPanel> createState() => _OrderComplaintPanelState();
}

class _OrderComplaintPanelState extends ConsumerState<OrderComplaintPanel> {
  static const _min = 10;
  static const _max = 2000;

  final _reason = TextEditingController();
  bool _open = false;
  bool _busy = false;
  bool _filed = false;
  bool _closed = false;
  String _error = '';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _reason.text.trim().length < _min) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await ref.read(orderDetailProvider(widget.order.id).notifier).complain(_reason.text);
      if (mounted) setState(() => _filed = true);
    } catch (e) {
      if (!mounted) return;
      final code = e is ApiError ? e.errorCode : '';
      if (code == 'complaint_window_closed' || code == 'rating_window_closed') {
        setState(() => _closed = true);
      } else {
        final text = errorText(context, e);
        setState(() => _error = text.isEmpty ? l.ordersComplaintError : text);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _framed(Widget child) => widget.divider
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 14),
            child,
          ],
        )
      : child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final o = widget.order;
    final c = o.complaint;
    final fresh = c.available && c.submitted == false;
    final lowRated = !fresh && o.rating.value > 0 && o.rating.value <= 2;
    if (_filed || (!fresh && (OrderComplaint.filedStatuses.contains(c.status) || (lowRated && c.status.isNotEmpty)))) {
      return _framed(StateBar(icon: AppIcons.hourglass, title: '', text: l.ordersComplaintPending));
    }
    final deadline = c.deadlineAt;
    final expired = deadline != null && !deadline.isAfter(DateTime.now().toUtc());
    if (_closed || (expired && c.available && !lowRated)) return _framed(Text(l.ordersComplaintClosed, style: muted));
    if (!c.available || lowRated) return const SizedBox.shrink();

    final clock = deadline == null
        ? null
        : OrderCountdown(
            until: deadline,
            onExpired: () {
              if (mounted) setState(() {});
            },
            builder: (context, left) => Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.timer, size: 14, color: cs.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(orderTimeLeft(l, left, withSeconds: true), style: muted),
                ],
              ),
            ),
          );

    if (!_open) {
      // Shikoyat — xavfli amal emas: oddiy (ko'k) havola-tugma, bosiladigan joy ≥ 48 pt.
      final open = TextButton(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => setState(() => _open = true),
        child: Text(l.ordersComplaintOpen, textAlign: TextAlign.center),
      );
      final lead = Text(l.ordersComplaintLead, style: theme.textTheme.bodyMedium);
      return _framed(
        LayoutBuilder(
          builder: (context, c) {
            // Tugma matn yonida sig'masa (tor ekran, katta matn) — matn ostida.
            final scaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);
            double measure(String text, TextStyle? style, {bool word = false}) {
              final p = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: direction,
                textScaler: scaler,
              )..layout();
              final w = word ? p.minIntrinsicWidth : p.width;
              p.dispose();
              return w;
            }

            final button = measure(l.ordersComplaintOpen, theme.textTheme.labelLarge) + 24;
            final side =
                30 + measure(l.ordersComplaintLead, theme.textTheme.bodyMedium, word: true) + 8 + button <= c.maxWidth;
            final text = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.report, size: 20, color: cs.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [lead, ?clock]),
                ),
                if (side) ...[const SizedBox(width: 8), open],
              ],
            );
            if (side) return text;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                Padding(padding: const EdgeInsetsDirectional.only(start: 18), child: open),
              ],
            );
          },
        ),
      );
    }
    final short = _reason.text.trim().length < _min;
    return _framed(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l.ordersComplaintTitle, style: theme.textTheme.titleSmall)),
              ?clock,
            ],
          ),
          const SizedBox(height: 10),
          AppTextField(
            controller: _reason,
            hint: l.ordersComplaintAsk,
            minLines: 3,
            maxLines: 6,
            maxLength: _max,
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          ),
          // Namuna va talab maydondan tashqarida: maydon matnlarining qatorlari cheklangan (kesilmasin).
          Text('${l.ordersComplaintExample} ${l.ordersComplaintHint(_min)}', style: muted),
          if (_error.isNotEmpty) Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
          const SizedBox(height: 10),
          WideButton(
            label: _busy ? l.ordersComplaintSending : l.ordersComplaintSend,
            icon: AppIcons.send,
            busy: _busy,
            onPressed: short || _busy ? null : _submit,
          ),
          const SizedBox(height: 8),
          WideButton(
            label: l.ordersComplaintCancel,
            kind: WideButtonKind.secondary,
            onPressed: _busy ? null : () => setState(() => _open = false),
          ),
        ],
      ),
    );
  }
}
