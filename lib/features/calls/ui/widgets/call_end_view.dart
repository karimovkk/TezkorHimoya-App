import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';

/// Ulanib bo'lmagan yoki aloqasi uzilib qolgan qo'ng'iroq ("Aloqa uzildi ·
/// Qayta ulanish"): boshqaruv katagi o'rnida ikki dumaloq tugma — oq
/// "Qayta ulanish" (yangi join-token bilan) va qizil "Tugatish" (ekran
/// yopiladi, qo'ng'iroq yakunlanadi). Joylashuv katakdagidek — holat
/// almashganda tugmalar sakramaydi.
class CallEndView extends StatelessWidget {
  const CallEndView({
    super.key,
    required this.onRetry,
    required this.onEnd,
    this.compact = false,
    this.tooltips = true,
  });

  final VoidCallback onRetry;
  final VoidCallback onEnd;
  final bool compact;

  /// false — sahifa (Overlay) yo'q joyda (qulf qatlami).
  final bool tooltips;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = compact ? CallControls.compactSize : CallControls.buttonSize;
    Widget cell(Widget Function(double width) child) => Expanded(
      child: Center(child: LayoutBuilder(builder: (context, box) => child(box.maxWidth - 6))),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Row(
        children: [
          cell(
            (w) => RingActionButton(
              label: l.callsReconnect,
              icon: AppIcons.refresh,
              kind: CallButtonKind.selected,
              size: size,
              labelWidth: w,
              tooltip: tooltips,
              onPressed: onRetry,
            ),
          ),
          cell(
            (w) => RingActionButton(
              label: l.callsEnd,
              glyph: CallHangUpGlyph(size: size * 0.46),
              kind: CallButtonKind.decline,
              size: size,
              labelWidth: w,
              tooltip: tooltips,
              onPressed: onEnd,
            ),
          ),
        ],
      ),
    );
  }
}
