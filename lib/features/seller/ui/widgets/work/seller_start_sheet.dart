import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/service_runtime_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Ishni boshlash" natijasi: boshlandi (topshirish muddati bilan), server
/// ruxsat bermadi (403 — tugma yashiriladi) yoki holat allaqachon o'zgargan
/// (409 — buyurtma qayta o'qiladi). [message] — qisqa xabar matni.
typedef SellerStartOutcome = ({bool started, bool refused, DateTime? due, String message});

/// "Ishni boshlash" tasdig'i — pastki oyna (Material dialog o'rniga):
/// boshlaganda nima bo'lishi (nazorat ro'yxati qotiriladi, chat ochiladi,
/// muddat hisoblana boshlaydi, mijozga xabar boradi) va bajarish muddati.
/// So'rov shu oynada ketadi (yopib bo'lmaydi); oddiy xato — oynada.
///
/// Muddat — buyurtmaniki, bo'lmasa xizmat sozlamasidan
/// (`runtime-configuration`); kalendar muddatida "Hozir boshlasangiz — … gacha"
/// taxmini (ish kunlarida — yo'q: haqiqiy sanani boshlaganda backend
/// belgilaydi).
///
/// Web: `components/marketplace/order/StartWork.tsx`.
class SellerStartSheet extends ConsumerStatefulWidget {
  const SellerStartSheet({super.key, required this.order});

  final SellerOrder order;

  @override
  ConsumerState<SellerStartSheet> createState() => _SellerStartSheetState();
}

class _SellerStartSheetState extends ConsumerState<SellerStartSheet> {
  bool _busy = false;
  String _error = '';

  Future<void> _go() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final notifier = ref.read(sellerOrderProvider(widget.order.id).notifier);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final r = await notifier.start();
      if (!mounted) return;
      Navigator.of(context).pop<SellerStartOutcome>((
        started: true,
        refused: false,
        due: r.expectedCompletedAt,
        message: l.sellerWorkStartDoneTitle,
      ));
    } on ApiError catch (e) {
      if (!mounted) return;
      final text = e.status == 0 || e.status >= 500
          ? l.sellerWorkStartError
          : workRefusalText(context, e, l.sellerWorkStartError);
      if (e.isForbidden || e.isConflict) {
        if (e.isConflict) await notifier.refresh().catchError((_) {});
        if (!mounted) return;
        Navigator.of(context)
            .pop<SellerStartOutcome>((started: false, refused: e.isForbidden, due: null, message: text));
        return;
      }
      setState(() {
        _busy = false;
        _error = e.isAborted ? '' : text;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(context, e, codes: workErrorCodes(l));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final runtime = ref.watch(orderRuntimeProvider(widget.order.id)).value;
    final span = widget.order.duration ?? runtime?.duration;
    final duration = WorkLabels.duration(l, span);
    final due = OrderTiming.dueIfStartedNow(DateTime.now().toUtc(), span);
    final steps = [
      (AppIcons.checklist, l.sellerWorkStartWhatChecklist),
      (AppIcons.chatText, l.sellerWorkStartWhatChat),
      (AppIcons.timer, l.sellerWorkStartWhatDeadline),
      (AppIcons.notifications, l.sellerWorkStartWhatNotify),
    ];
    return ActionSheet(
      icon: AppIcons.duoBriefcase,
      title: l.sellerWorkStartConfirmTitle,
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: l.sellerWorkStartConfirm,
      onConfirm: _go,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Text(l.sellerWorkStartWhatTitle, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        for (final (icon, text) in steps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                IconTile(icon: icon, size: 30),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
              ],
            ),
          ),
        if (duration.isNotEmpty) ...[
          const SizedBox(height: 10),
          StateBar(icon: AppIcons.hourglass, title: '', text: l.sellerWorkStartDuration(duration)),
        ],
        if (due != null) ...[
          const SizedBox(height: 8),
          StateBar(icon: AppIcons.calendarCheck, title: '', text: l.sellerOrdersStartPreview(formatDateTime(due))),
        ],
      ],
    );
  }
}
