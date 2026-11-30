import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';

/// Tanlov oynasi natijasi.
enum ResolutionDialogResult {
  /// Tanlov qabul qilindi.
  sent,

  /// Taklif allaqachon yopilgan yoki tanlov qilingan — buyurtma qayta o'qiladi.
  closed,

  /// Server rad etdi (403) — tanlov tugmalari yashiriladi.
  refused,
}

/// Tanlovni tasdiqlash oynasi (pastdan chiqadi; 2026-11-20 dan oddiy Material
/// oyna o'rniga): tepada belgi va ixtiyoriy izoh. Tanlov `Idempotency-Key` bilan bir marta yuboriladi; javobi
/// yo'qolgan so'rov o'zgarishsiz qayta yuboriladi: izoh qotadi, "Orqaga"
/// o'chadi va oynani yopib bo'lmaydi — fon, "orqaga" ham, sudrash ham
/// (oyna umuman sudrab yopilmaydi: aks holda boshqa tanlov yangi kalit bilan
/// ketishi mumkin edi).
Future<ResolutionDialogResult?> showOrderResolutionSheet(
  BuildContext context, {
  required MarketOrder order,
  required String choice,
}) => showActionSheet<ResolutionDialogResult>(
  context,
  enableDrag: false,
  builder: (_) => OrderResolutionSheet(order: order, choice: choice),
);

class OrderResolutionSheet extends ConsumerStatefulWidget {
  const OrderResolutionSheet({super.key, required this.order, required this.choice});

  final MarketOrder order;

  /// `reassign`.
  final String choice;

  @override
  ConsumerState<OrderResolutionSheet> createState() => _OrderResolutionSheetState();
}

class _OrderResolutionSheetState extends ConsumerState<OrderResolutionSheet> {
  final _note = TextEditingController();
  bool _busy = false;
  bool _lost = false;
  String _error = '';
  String? _noteError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _error = '';
      _noteError = null;
    });
    try {
      await ref.read(orderDetailProvider(widget.order.id).notifier).chooseResolution(widget.choice, _note.text);
      if (mounted) Navigator.of(context).pop(ResolutionDialogResult.sent);
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && resolutionClosedCodes.contains(e.errorCode)) {
        Navigator.of(context).pop(ResolutionDialogResult.closed);
        return;
      }
      if (e is ApiError && e.isForbidden) {
        final detail = errorText(context, e);
        showSnack(context, detail.isEmpty ? l.ordersResolutionError : '${l.ordersResolutionError}\n$detail');
        Navigator.of(context).pop(ResolutionDialogResult.refused);
        return;
      }
      final lost = isIdempotencyLost(e);
      final detail = lost ? l.ordersResolutionLost : errorText(context, e);
      // Izoh qotadi: o'sha so'rov o'zgarishsiz qayta yuboriladi.
      if (lost) FocusScope.of(context).unfocus();
      setState(() {
        _busy = false;
        _lost = lost;
        _noteError = fieldErrorsOf(e, lang)['reason'];
        _error = detail.isEmpty ? l.ordersResolutionError : '${l.ordersResolutionError}\n$detail';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.duoUsers,
      title: l.ordersResolutionConfirmReassign,
      lead: l.ordersResolutionConfirmTextReassign,
      busy: _busy,
      canPop: !_busy && !_lost,
      error: _error,
      confirmLabel: l.ordersResolutionSubmitReassign,
      onConfirm: _submit,
      cancelLabel: l.ordersResolutionBack,
      onCancel: _lost ? null : () => Navigator.of(context).pop(),
      children: [
        // Javobi yo'qolgan so'rov o'sha izoh bilan qayta ketadi — izoh o'zgarmaydi.
        AbsorbPointer(
          absorbing: _lost,
          child: AppTextField(
            controller: _note,
            enabled: !_busy,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            label: l.ordersResolutionNote,
            hint: l.ordersResolutionNotePh,
            helperText: l.ordersOptional,
            errorText: _noteError,
          ),
        ),
      ],
    );
  }
}
