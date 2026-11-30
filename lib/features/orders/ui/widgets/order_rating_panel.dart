import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_countdown.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

/// Ishni baholash (katta yulduzlar va izoh), faqat server oynasi ochiq
/// bo'lsa; qolgan vaqt ko'rsatiladi (och ko'k qator). 1–2 baho shikoyat sifatida sifat
/// bo'limiga ketadi. Baho qo'yilgan bo'lsa — rahmat va yulduzlar (oltin — faqat
/// yulduzlarda; tanlanmagan yulduz kulrang, kontrasti ≥ 3:1).
///
/// Izoh maydonining yorlig'i va yo'riqnomasi qisqa ("Izoh", "Nima noto'g'ri
/// bo'ldi?" — maydon matnlari qatorlari cheklangan, kesilmasin), "ixtiyoriy" —
/// maydon ostidagi izohda; past bahodagi tushuntirish — maydondan keyin oddiy
/// matn (o'raladi).
class OrderRatingPanel extends ConsumerStatefulWidget {
  const OrderRatingPanel({super.key, required this.order});

  final MarketOrder order;

  @override
  ConsumerState<OrderRatingPanel> createState() => _OrderRatingPanelState();
}

class _OrderRatingPanelState extends ConsumerState<OrderRatingPanel> {
  final _comment = TextEditingController();
  int _value = 0;
  int _sent = 0;
  bool _busy = false;
  bool _closed = false;
  String _error = '';
  String _commentError = '';

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _value == 0) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _error = '';
      _commentError = '';
    });
    try {
      await ref.read(orderDetailProvider(widget.order.id).notifier).rate(_value, _comment.text);
      if (mounted) setState(() => _sent = _value);
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && e.errorCode == 'rating_window_closed') {
        setState(() => _closed = true);
      } else {
        final fields = fieldErrorsOf(e, lang);
        setState(() {
          _commentError = fields['comment'] ?? '';
          _error = errorText(context, e, codes: {'rating_window_closed': l.ordersRatingClosed});
          if (_error.isEmpty) _error = l.ordersRatingError;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _label(AppLocalizations l, int n) => switch (n) {
    1 => l.ordersRatingLabel1,
    2 => l.ordersRatingLabel2,
    3 => l.ordersRatingLabel3,
    4 => l.ordersRatingLabel4,
    _ => l.ordersRatingLabel5,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final reduce = reduceMotionOf(context);
    final r = widget.order.rating;
    final given = _sent != 0 ? _sent : r.value.round();
    if (given > 0) {
      // Baho berilgan: matn va oltin yulduzlar (yonida ko'k yulduz belgisi yo'q — ikki xil yulduz rangi).
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _sent != 0 ? l.ordersRatingThanks : l.ordersRatingGiven(given),
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var n = 1; n <= 5; n++) ...[
                Icon(
                  n <= given ? AppIcons.starFill : AppIcons.star,
                  size: 22,
                  color: n <= given ? AppColors.rating(cs) : cs.onSurfaceVariant,
                ),
                if (n < 5) const SizedBox(width: 4),
              ],
            ],
          ),
          if (given <= 2) ...[const SizedBox(height: 6), Text(l.ordersRatingComplaintMade, style: muted)],
        ],
      );
    }
    if (_closed) return Text(l.ordersRatingClosed, style: muted);
    if (!r.canRate) return const SizedBox.shrink();
    final expires = r.expiresAt;
    if (expires != null && !expires.isAfter(DateTime.now().toUtc()) && !_busy) {
      return Text(l.ordersRatingClosed, style: muted);
    }
    final low = _value > 0 && _value <= 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(icon: AppIcons.star, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.ordersRatingTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(l.ordersRatingLead, style: muted),
                ],
              ),
            ),
          ],
        ),
        if (expires != null)
          OrderCountdown(
            until: expires,
            onExpired: () {
              if (mounted) setState(() {});
            },
            builder: (context, left) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: StateBar(
                icon: AppIcons.timer,
                title: l.ordersRatingLeft(orderTimeLeft(l, left, withSeconds: true)),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var n = 1; n <= 5; n++)
              AnimatedScale(
                scale: n <= _value ? 1.08 : 1,
                duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: IconButton(
                  tooltip: '${l.ordersRatingStar(n)} — ${_label(l, n)}',
                  iconSize: 34,
                  onPressed: _busy ? null : () => setState(() => _value = n),
                  icon: Icon(
                    n <= _value ? AppIcons.starFill : AppIcons.star,
                    color: n <= _value ? AppColors.rating(cs) : cs.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        MotionSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
            child: _value == 0
                ? const SizedBox(width: double.infinity)
                : Padding(
                    key: ValueKey(_value),
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      _label(l, _value),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(color: cs.primary),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        AppTextField(
          controller: _comment,
          label: l.ordersRatingCommentLabel,
          hint: low ? l.ordersRatingLowPh : l.ordersRatingCommentPh,
          helperText: l.ordersOptional,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          enabled: !_busy,
          errorText: _commentError.isEmpty ? null : _commentError,
        ),
        // Past baho: izoh qayerga ketishi — maydondan tashqarida (cheklanmagan qatorlarda o'raladi).
        if (low) ...[const SizedBox(height: 6), Text(l.ordersRatingLowHint, style: muted)],
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(_error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        const SizedBox(height: 10),
        WideButton(
          label: _busy ? l.ordersRatingSending : l.ordersRatingSubmit,
          icon: AppIcons.send,
          busy: _busy,
          onPressed: _value == 0 || _busy ? null : _submit,
        ),
      ],
    );
  }
}
