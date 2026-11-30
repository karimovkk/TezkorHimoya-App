import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_sheet_guard.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_start_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_stop_sheet.dart';

/// Qo'ng'iroq ekranining yuqori o'ng burchagidagi yozib olish tugmasi
/// (2026-11-21, "iPhone" uslubidagi qo'ng'iroq ekrani): audio ko'rinishda —
/// tepada o'ngda, video ko'rinishda — tepa panelda "Chat" ostida. Pastki
/// katak va panel 320 pt da to'la, shuning uchun bu yerda.
///
/// - Bo'sh: 44 pt shisha doira, oq "yozish" belgisi → boshlash oynasi.
/// - Javob kutilmoqda / boshlanmoqda / saqlanmoqda: doira ichida oq aylana.
/// - Yozilmoqda: qizil doira (tugatish tugmasi qizili), oq "to'xtatish" →
///   to'xtatish oynasi.
/// - Faqat suhbat davomida ([live] yoki [reconnecting]) ko'rinadi; qayta
///   ulanishda (yozuvdan boshqa holatda) nofaol. Bosiladigan joy 48 pt.
/// - Ochgan oynasini eslaydi va qo'ng'iroq tugasa yoki holat o'zgarsa bir
///   marta yopadi ([RecSheetGuard]).
class CallRecordAction extends StatefulWidget {
  const CallRecordAction({
    super.key,
    required this.rec,
    required this.intents,
    required this.live,
    this.reconnecting = false,
    this.video = false,
    this.onVideo = false,
  });

  final CallRecState rec;
  final RecIntents intents;

  /// Suhbat davom etmoqda (`CallPhase.live`).
  final bool live;

  /// Aloqa tiklanmoqda (`CallPhase.reconnecting`).
  final bool reconnecting;

  /// Video qo'ng'iroq (oynada "video yozilmaydi" izohi).
  final bool video;

  /// Video kadri ustida (tepa panel): doira qorong'i shaffof — yorug' kadrda
  /// ham ko'rinadi; audio ko'rinishda — oq "shisha".
  final bool onVideo;

  static const circle = 44.0;
  static const target = 48.0;

  @override
  State<CallRecordAction> createState() => _CallRecordActionState();
}

enum _Opened { start, stop }

class _CallRecordActionState extends State<CallRecordAction> with RecSheetGuard {
  _Opened? _opened;

  bool get _visible => widget.live || widget.reconnecting;

  @override
  void didUpdateWidget(CallRecordAction old) {
    super.didUpdateWidget(old);
    final valid = switch (_opened) {
      _Opened.start => widget.live && widget.rec.isIdle && widget.rec.canStart,
      _Opened.stop => _visible && widget.rec.isRecording,
      null => true,
    };
    closeSheetUnless(valid);
    if (!valid) _opened = null;
  }

  Future<void> _start() async {
    final rec = widget.rec;
    if (rec.audience == RecAudience.clientNoApprover) {
      // Advokat yo'q — sababini qisqa xabar aytadi.
      unawaited(widget.intents.start());
      return;
    }
    _opened = _Opened.start;
    final ok = await showRecStartSheet(context, audience: rec.audience, video: widget.video, onRoute: trackSheet);
    sheetClosed();
    final wasOpen = _opened == _Opened.start;
    _opened = null;
    if (ok && wasOpen && mounted && widget.rec.isIdle) await widget.intents.start();
  }

  Future<void> _stop() async {
    _opened = _Opened.stop;
    final ok = await showRecStopSheet(context, onRoute: trackSheet);
    sheetClosed();
    final wasOpen = _opened == _Opened.stop;
    _opened = null;
    if (ok && wasOpen && mounted && widget.rec.isRecording) await widget.intents.stop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final rec = widget.rec;
    final mine = rec.mine;
    final recording = mine is RecRecording;
    final busy = mine is! RecIdle && !recording;
    final enabled = recording || (rec.isIdle && rec.canStart && widget.live);
    final label = recording
        ? l.callRecordingStop
        : busy
        ? l.callRecordingWaiting
        : l.callRecordingStart;
    final Widget glyph = busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.callOnDark),
          )
        : Icon(recording ? AppIcons.stopFill : AppIcons.record, size: 22, color: AppColors.callOnDark);
    final idle = widget.onVideo ? AppColors.callShade.withValues(alpha: 0.32) : AppColors.callGlass;
    final VoidCallback? onTap = !enabled || busy
        ? null
        : recording
        ? () => unawaited(_stop())
        : () => unawaited(_start());
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        excludeSemantics: true,
        child: Opacity(
          opacity: enabled || busy ? 1 : 0.45,
          child: SizedBox.square(
            dimension: CallRecordAction.target,
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Center(
                  child: AnimatedContainer(
                    duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                    curve: Curves.ease,
                    width: CallRecordAction.circle,
                    height: CallRecordAction.circle,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: recording ? AppColors.callDecline : idle),
                    child: Center(child: glyph),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
