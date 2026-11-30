import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_dot.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_sheet_guard.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_stop_sheet.dart';

/// "Yozib olinmoqda" kapsulalari — qo'ng'iroq ekranidagi xabarlar qatorida
/// BIRINCHI (audio — vaqt ostida, video — tepa panel ostida; ilova qulfi
/// ustidagi qo'ng'iroqda ham — yozilayotganini hamma ko'radi):
/// - meniki: qizil nuqta va "Yozilmoqda · 01:23" (har soniya), bosilsa —
///   to'xtatish oynasi ([interactive] bo'lsa);
/// - boshqalarniki (web'dan boshlangani ham): "Aziz uchrashuvni yozib
///   olmoqda" — ekran o'quvchiga darhol aytiladi.
///
/// Ko'rinishi — qo'ng'iroq xabari (`CallNotice`) bilan bir xil: qorong'i
/// shaffof kapsula, oq yozuv, belgi o'rnida miltillovchi qizil nuqta
/// (tasdiqlangan prototip `call_v1`, "● Yozib olinmoqda"). Matn sig'masa
/// o'raladi ("…" yo'q). Hech kim yozmasa — hech narsa chizilmaydi ([shows]).
class CallRecChip extends StatefulWidget {
  const CallRecChip({super.key, required this.rec, required this.intents, this.interactive = true});

  final CallRecState rec;
  final RecIntents intents;

  /// false — bosilmaydi (ilova qulfi ustida: oyna ochib bo'lmaydi).
  final bool interactive;

  /// Testlar va ko'rinishlar uchun soat (ilovada null — `DateTime.now`).
  static DateTime Function()? debugClock;

  /// Kapsula chiziladimi (kimdir yozmoqda yoki mening yozuvim saqlanmoqda).
  static bool shows(CallRecState rec) => rec.mine is RecRecording || rec.mine is RecStopping || rec.recBy.isNotEmpty;

  @override
  State<CallRecChip> createState() => _CallRecChipState();
}

class _CallRecChipState extends State<CallRecChip> with RecSheetGuard {
  @override
  void didUpdateWidget(CallRecChip old) {
    super.didUpdateWidget(old);
    closeSheetUnless(widget.rec.isRecording);
  }

  Future<void> _stop() async {
    final ok = await showRecStopSheet(context, onRoute: trackSheet);
    sheetClosed();
    if (ok && mounted && widget.rec.isRecording) await widget.intents.stop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rec = widget.rec;
    final mine = rec.mine;
    final others = rec.recBy.values.map((n) => n.trim().isNotEmpty ? n.trim() : l.callsSomeone).toList();
    final showMine = mine is RecRecording || mine is RecStopping;
    if (!showMine && others.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMine)
          _Capsule(
            onTap: mine is RecRecording && widget.interactive ? () => unawaited(_stop()) : null,
            // Eng uzun holat ("Yozilmoqda 00:00:00") bo'yicha — har soniyada o'lcham sakramaydi.
            fit: mine is RecRecording ? '${l.callRecordingRecording} 00:00:00' : l.callRecordingA11y,
            child: mine is RecRecording ? _Elapsed(startedAt: mine.startedAt) : Text(l.callRecordingA11y),
          ),
        if (showMine && others.isNotEmpty) const SizedBox(height: 8),
        if (others.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: _Capsule(
              fit: l.callRecordingByOthers(others.join(', ')),
              child: Text(l.callRecordingByOthers(others.join(', '))),
            ),
          ),
      ],
    );
  }
}

/// Qorong'i shaffof kapsula (qo'ng'iroq xabari kabi), chapda qizil nuqta.
/// Bosiladigan bo'lsa — bosiladigan joy kamida 48 pt. Tor joyda (video
/// tepa paneli, 320 pt, katta matn) shrift [fit] matnining eng uzun so'zi
/// sig'guncha kichrayadi — so'z bo'linmaydi.
class _Capsule extends StatelessWidget {
  const _Capsule({required this.child, required this.fit, this.onTap});

  final Widget child;
  final String fit;
  final VoidCallback? onTap;

  static const maxWidth = 340.0;

  /// Matndan tashqari joy: chekinishlar (12 + 14), nuqta (9) va oraliq (8).
  static const _chrome = 43.0;

  static const _style = TextStyle(
    fontFamily: AppText.body,
    fontSize: 13.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: AppColors.callOnDark,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      var style = _style;
      if (c.hasBoundedWidth) {
        final k = FitText.fit(
          fit,
          _style,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: math.min(c.maxWidth, maxWidth) - _chrome,
        ).scale;
        style = FitText.scaled(_style, k);
      }
      return _build(style);
    },
  );

  Widget _build(TextStyle style) {
    final capsule = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.callShade.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.12), width: 0.8),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nuqta birinchi qator o'rtasida (matn o'ralsa ham).
              const Padding(padding: EdgeInsets.only(top: 4.5), child: RecDot(size: 9)),
              const SizedBox(width: 8),
              Flexible(
                child: DefaultTextStyle.merge(style: style, child: child),
              ),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return capsule;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(widthFactor: 1, heightFactor: 1, child: capsule),
        ),
      ),
    );
  }
}

/// "Yozilmoqda · 01:23" — har soniyada yangilanadi (faqat yozuv paytida va
/// ko'rinib turganda: ustida sahifa bo'lsa — `TickerMode` — soat to'xtaydi,
/// qaytganda darhol to'g'ri vaqt).
class _Elapsed extends StatefulWidget {
  const _Elapsed({required this.startedAt});

  final DateTime startedAt;

  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  Timer? _tick;
  ValueListenable<TickerModeData>? _mode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_sync);
      _mode = next..addListener(_sync);
    }
    _sync();
  }

  void _sync() {
    final on = mounted && (_mode?.value.enabled ?? true);
    if (on == (_tick != null)) return;
    _tick?.cancel();
    _tick = null;
    if (!on) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _mode?.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = CallRecChip.debugClock?.call() ?? DateTime.now();
    final ms = now.difference(widget.startedAt).inMilliseconds;
    return RecMetaText([
      AppLocalizations.of(context).callRecordingRecording,
      RecordingText.duration(ms),
    ], textAlign: TextAlign.center);
  }
}
