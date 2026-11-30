import 'dart:async';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';

/// AI sahifasining savol maydoni (2026-11-17, foydalanuvchi: "bosh sahifadagi
/// input kabi, undan ham yaxshiroq"): "tungi" fonda shishadek kapsula,
/// ingichka oqish chegara bo'ylab ko'k nur yuguradi
/// (bosh sahifadagi bilan bir xil [RunningLightPainter]),
/// chapda AI belgisi, o'ngda yuborish tugmasi — matn bo'lsa ko'k gradientli
/// doira, bo'lmasa xira. Matn ko'paysa maydon 4 qatorgacha o'sadi.
/// Yo'riqnoma (2026-11-18) — web'dagi "Vaziyatingizni oddiy so'zlar bilan
/// yozing — …" matnining bir qatorga to'liq sig'adigan eng uzun varianti
/// ([HintFit], bosh sahifadagi maydon bilan bir xil).
///
/// Unumdorlik (2026-11-21 — telefon qizimasin):
/// - nur maydon ko'ringanda ([shown] true bo'lganda) [laps] marta aylanadi
///   (aylanish [lap], orasida dam [rest]) va to'xtaydi — doimiy takrorlanmaydi;
///   yozayotganda va "Harakatni kamaytirish"da (iOS Reduce Motion ham) — yo'q;
/// - "shisha" orqa fonni xiralashtirish (`BackdropFilter`, σ 18 — har kadrda
///   qimmat o'tish) o'rnida sahifaning pastki tungi rangidagi deyarli shaffof
///   bo'lmagan to'ldirish: maydon ortida sahifa foni va uning ustidagi
///   so'nish qatlami turadi — ko'rinishi avvalgidek.
///
/// [onSubmit] null — savol berib bo'lmaydi (mehmon limiti tugagan).
///
/// 2026-11-24 dan umumiy (`core/widgets/ai_night`): mijozning AI sahifasi va
/// advokat/yuristning TH AI sahifasi. Standart qiymatlar — mijoz sahifasidagi
/// ko'rinish va xatti-harakat aynan o'zi. TH AI uchun qo'shimchalar: o'z
/// yo'riqnomasi ([hints]), tashqi matn boshqaruvchisi ([controller] —
/// to'xtatilgan savol maydonga qaytadi), javob kutilayotganda "to'xtatish"
/// ([busy], [onStop]), yuborilgach klaviatura ochiq qolishi
/// ([unfocusOnSubmit]), 48 pt bosish joyi ([tapTarget]) va juda katta matnda
/// o'raladigan yo'riqnoma ([wrapHint] — "…" bilan kesilmaydi).
class AiPromptBar extends StatefulWidget {
  const AiPromptBar({
    super.key,
    required this.onSubmit,
    this.shown = true,
    this.hints,
    this.sendTooltip,
    this.controller,
    this.busy = false,
    this.onStop,
    this.stopTooltip,
    this.unfocusOnSubmit = true,
    this.maxLength,
    this.tapTarget = buttonSize,
    this.wrapHint = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final ValueChanged<String>? onSubmit;

  /// Maydon ekranda ko'rinib turibdimi (AI sahifasida — halqa yig'ilgach
  /// chiqadi). false → true bo'lganda nur yana [laps] marta aylanadi.
  final bool shown;

  /// Yo'riqnoma variantlari — uzunidan qisqasiga (`HintFit.variants(l.…)`);
  /// null — mijoz AI sahifasiniki (`aiAskHints`).
  final List<String>? hints;

  /// "Yuborish" yorlig'i; null — `aiSend`.
  final String? sendTooltip;

  /// Tashqi matn boshqaruvchisi; null — o'zi yaratadi.
  final TextEditingController? controller;

  /// Javob kutilmoqda: yuborib bo'lmaydi (yozish mumkin); [onStop] berilsa —
  /// tugma "to'xtatish".
  final bool busy;
  final VoidCallback? onStop;

  /// "To'xtatish" yorlig'i; null — `commonCancel`.
  final String? stopTooltip;

  /// Yuborilgach klaviatura yopilsinmi.
  final bool unfocusOnSubmit;

  /// Savolning eng ko'p uzunligi (null — cheklanmaydi).
  final int? maxLength;

  /// Tugmaning bosish joyi (pt): ko'rinishi doim [buttonSize] doira; kattaroq
  /// bo'lsa — atrofida shaffof joy (maydon biroz balandlashadi).
  final double tapTarget;

  /// Eng qisqa yo'riqnoma ham bir qatorga sig'masa (juda katta matn) — o'raladi.
  final bool wrapHint;

  final TextCapitalization textCapitalization;

  static const height = 58.0;

  /// Yuborish doirasi.
  static const buttonSize = 44.0;

  /// Nur ritmi: ko'ringach [firstDelay], so'ng [lap] aylanadi, [rest] dam —
  /// jami [laps] marta.
  static const firstDelay = Duration(milliseconds: 700);
  static const lap = Duration(milliseconds: 2800);
  static const rest = Duration(milliseconds: 900);
  static const laps = 2;

  /// Orqa fon: sahifaning pastki tungi rangi shu shaffoflikda — ostidagi
  /// ro'yxat va qum avvalgi xiralashtirishdagidek ko'rinmaydi (0,9 da ostidagi
  /// matn "sharpa" bo'lib ko'rinardi; avvalgisidan farqi o'rtacha ~4/255).
  static const fillOpacity = 0.97;

  @override
  State<AiPromptBar> createState() => _AiPromptBarState();
}

class _AiPromptBarState extends State<AiPromptBar> with SingleTickerProviderStateMixin {
  TextEditingController? _own;
  TextEditingController get _text => widget.controller ?? (_own ??= TextEditingController());
  final _focus = FocusNode();

  /// Nurning joriy aylanishi (0 → 1; 0 yoki 1 da chizilmaydi).
  late final AnimationController _light = AnimationController(vsync: this, duration: AiPromptBar.lap)
    ..addStatusListener(_onLap);
  Timer? _next;

  /// Qolgan aylanishlar (maydon ko'ringanda [AiPromptBar.laps]).
  int _left = 0;
  bool _reduce = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onText);
    _focus.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = reduceMotionOf(context);
    if (reduce == _reduce && _started) return;
    final first = !_started;
    _started = true;
    _reduce = reduce;
    if (reduce) {
      _stopLight();
    } else if (first && widget.shown) {
      _startLaps();
    }
  }

  @override
  void didUpdateWidget(AiPromptBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      (oldWidget.controller ?? _own)?.removeListener(_onText);
      _text.addListener(_onText);
    }
    if (widget.shown && !oldWidget.shown) {
      _startLaps();
    } else if (!widget.shown && oldWidget.shown) {
      _stopLight();
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    _light.dispose();
    _text.removeListener(_onText);
    _own?.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  bool get _canRun => mounted && widget.shown && !_reduce && !_focus.hasFocus;

  /// Maydon ko'rindi: [AiPromptBar.firstDelay] dan so'ng [AiPromptBar.laps] marta aylanish.
  void _startLaps() {
    _stopLight();
    if (!_canRun) return;
    _left = AiPromptBar.laps;
    _next = Timer(AiPromptBar.firstDelay, _runLap);
  }

  void _runLap() {
    _next = null;
    if (!_canRun || _left <= 0) return _stopLight();
    _left--;
    _light.forward(from: 0);
  }

  /// Aylanish tugadi: yana bormi — [AiPromptBar.rest] dan so'ng, aks holda
  /// dam (kadr so'ralmaydi).
  void _onLap(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_left > 0 && _canRun) {
      _next = Timer(AiPromptBar.rest, _runLap);
    } else {
      _left = 0;
    }
  }

  void _stopLight() {
    _next?.cancel();
    _next = null;
    _left = 0;
    if (_light.isAnimating) _light.stop();
    if (_light.value != 0) _light.value = 0;
  }

  /// Yozayotganda nur o'chadi (chalg'itmasin) va qolgan aylanishlar bekor
  /// bo'ladi.
  void _onFocus() {
    if (_focus.hasFocus) _stopLight();
    if (mounted) setState(() {});
  }

  void _send() {
    final submit = widget.onSubmit;
    final q = _text.text.trim();
    if (submit == null || q.isEmpty || widget.busy) return;
    _text.clear();
    if (widget.unfocusOnSubmit) _focus.unfocus();
    submit(q);
  }

  /// Tugma: javob kutilayotganda — to'xtatish, aks holda yuborish.
  void _press() {
    if (widget.busy) {
      widget.onStop?.call();
      return;
    }
    _send();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final enabled = widget.onSubmit != null;
    final stop = widget.busy && widget.onStop != null;
    final canSend = enabled && !widget.busy && _text.text.trim().isNotEmpty;
    final active = canSend || stop;
    final tooltip = stop ? (widget.stopTooltip ?? l.commonCancel) : (widget.sendTooltip ?? l.aiSend);
    const radius = AiPromptBar.height / 2;
    final light = Color.lerp(cs.primary, on, 0.35)!;
    // Orqa fon — sahifaning pastki tungi rangi (maydon shu yerda turadi),
    // ustida avvalgi oqish "shisha" tusi.
    final base = AppColors.aiNight(cs).last.withValues(alpha: AiPromptBar.fillOpacity);
    final motion = motionDurationOf(context, const Duration(milliseconds: 220));
    final maxLength = widget.maxLength;

    final Widget circle = AnimatedContainer(
      duration: motion,
      curve: Curves.easeOutCubic,
      width: AiPromptBar.buttonSize,
      height: AiPromptBar.buttonSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? null : on.withValues(alpha: 0.1),
        gradient: active
            ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [light, cs.primary])
            : null,
        boxShadow: active ? [BoxShadow(color: cs.primary.withValues(alpha: 0.55), blurRadius: 16)] : null,
      ),
      child: AnimatedScale(
        duration: motion,
        scale: active ? 1 : 0.88,
        child: Icon(stop ? AppIcons.stopFill : AppIcons.send, size: 20, color: on.withValues(alpha: active ? 1 : 0.35)),
      ),
    );
    final target = widget.tapTarget;

    // Kesish nurni kapsula ichida saqlaydi (avvalgidek).
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(on.withValues(alpha: 0.12), base),
              Color.alphaBlend(on.withValues(alpha: 0.05), base),
            ],
          ),
          border: Border.all(color: on.withValues(alpha: _focus.hasFocus ? 0.34 : 0.16)),
        ),
        position: DecorationPosition.background,
        child: CustomPaint(
          foregroundPainter: RunningLightPainter(progress: _light, color: light, core: on, radius: radius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AiPromptBar.height),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: Icon(AppIcons.aiFill, size: 20, color: on.withValues(alpha: enabled ? 0.8 : 0.35)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    // Yo'riqnoma — bir qatorga to'liq sig'adigan eng uzun variant
                    // (bosh sahifadagi maydon bilan bir xil qoida, [HintFit]).
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final hintStyle = theme.textTheme.bodyLarge?.copyWith(color: on.withValues(alpha: 0.5));
                        final hint = HintFit.of(
                          context,
                          variants: widget.hints ?? HintFit.variants(l.aiAskHints),
                          width: c.maxWidth,
                          style: hintStyle,
                        );
                        final wrap =
                            widget.wrapHint && !_oneLine(context, hint.text, hint.style ?? hintStyle, c.maxWidth);
                        // O'raladigan yo'riqnomada eng uzun so'z ham sig'sin (so'z bo'linmasin).
                        var shownHint = hint.style ?? hintStyle;
                        if (wrap && shownHint != null) {
                          final k = FitText.fit(
                            hint.text,
                            shownHint,
                            scaler: MediaQuery.textScalerOf(context),
                            direction: Directionality.of(context),
                            maxWidth: c.maxWidth,
                            minScale: 0.6,
                          ).scale;
                          shownHint = FitText.scaled(shownHint, k);
                        }
                        return TextField(
                          controller: _text,
                          focusNode: _focus,
                          enabled: enabled,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          textCapitalization: widget.textCapitalization,
                          inputFormatters: maxLength == null ? null : [LengthLimitingTextInputFormatter(maxLength)],
                          onSubmitted: (_) => _send(),
                          cursorColor: on,
                          style: theme.textTheme.bodyLarge?.copyWith(color: on, height: 1.35),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            hintText: hint.text,
                            hintMaxLines: wrap ? 3 : 1,
                            hintStyle: shownHint,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: tooltip,
                    child: Semantics(
                      button: true,
                      enabled: active,
                      label: tooltip,
                      child: GestureDetector(
                        // Kattaroq bosish joyi — doira atrofidagi shaffof joy ham bosiladi.
                        behavior: target > AiPromptBar.buttonSize ? HitTestBehavior.opaque : null,
                        onTap: enabled || stop ? _press : null,
                        child: target <= AiPromptBar.buttonSize
                            ? circle
                            : SizedBox.square(
                                dimension: target,
                                child: Center(child: circle),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// [text] bir qatorda [width] ga to'liq sig'adimi (joriy matn kattaligi bilan).
  static bool _oneLine(BuildContext context, String text, TextStyle? style, double width) {
    if (!width.isFinite || width <= 0) return false;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout(maxWidth: width);
    final ok = !painter.didExceedMaxLines && painter.width <= width;
    painter.dispose();
    return ok;
  }
}
