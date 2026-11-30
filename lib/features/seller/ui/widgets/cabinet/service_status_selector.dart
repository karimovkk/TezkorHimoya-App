import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';

// O'lchamlar: kapsula ichki cheti va bo'laklar orasi, belgi, bo'lak ichidagi
// chetlar (yonma-yon / ustma-ust), nom shriftining eng kam ulushi (yonma-yon
// joylashuv uchun) va bo'lak balandligi.
const _pad = 4.0;
const _gap = 4.0;
const _glyph = 22.0;
const _hPad = 6.0;
const _vPad = 9.0;
const _rowPad = 14.0;
const _rowGap = 12.0;
const _minHorizontal = 0.8;
const _minHeight = 48.0;

/// Yonma-yon bo'lakdagi belgi (nom bilan bir qatorda — ixcham, 2026-11-25, egasi: "holatlarni biroz kichikroq").
const _inlineGlyph = 16.0;
const _inlineGap = 6.0;
const _minRowHeight = 52.0;

/// Xizmat holati tanlagichi — kartaning o'zida (2026-11-24, egasi: "mana shu
/// holatlarni cardning o'ziga ham chiqarish kerak edi"):
/// Faol · Pauzada · Nofaol — uch bo'lak, har birida holat belgisi va nomi (2026-11-25 dan bir qatorda, 48 pt).
///
/// - Tanlangan bo'lak — brend ko'ki gradientli "tabletka" (oq belgi va nom);
///   holat almashsa tabletka yangi bo'lakka sirpanadi (240 ms), nomlar rangi
///   u o'tayotgan joyda silliq almashadi. "Harakatni kamaytirish"da — darhol.
/// - [value] — ko'rsatiladigan holat (saqlanayotgan tanlov ham); tanlagich
///   o'zi hech narsa saqlamaydi — [onChanged] ota-onaga beradi. [saving] —
///   tabletkada belgi o'rnida kichik aylana (so'rov ketmoqda).
/// - [locked] — to'g'ridan-to'g'ri tanlab bo'lmaydigan holatlar (qulf belgisi,
///   xira). Bosilsa — [onLocked] (masalan, qoidalar oynasi);
///   u yo'q bo'lsa — tanlagich yengil chayqaladi (sababi pastdagi qatorda).
/// - Nomlar bir qatorga sig'masa (tor ekran, katta tizim matni) — bo'laklar
///   ustma-ust (belgi chapda), tabletka tik sirpanadi. Nom "…" bilan
///   kesilmaydi, so'z o'rtasidan bo'linmaydi; har bo'lak ≥ 52 pt.
/// - Tinch turganda kadr so'ralmaydi.
class ServiceStatusSelector extends StatefulWidget {
  const ServiceStatusSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.locked = const {},
    this.onLocked,
    this.lockReason = '',
    this.saving = false,
    this.enabled = true,
    this.keyPrefix = 'svc-status',
  });

  final String value;
  final ValueChanged<String>? onChanged;
  final Set<String> locked;
  final ValueChanged<String>? onLocked;

  /// Yopiq bo'lak sababi (ekran o'quvchi uchun).
  final String lockReason;
  final bool saving;
  final bool enabled;

  /// Bo'laklar kaliti: `ValueKey('$keyPrefix-<holat>')` (testlar va ko'rinish uchun).
  final String keyPrefix;

  static const statuses = ServiceStatuses.all;

  /// Tabletka sirpanishi.
  static const slide = Duration(milliseconds: 240);

  static TextStyle labelStyle(ThemeData theme) =>
      theme.textTheme.labelLarge!.copyWith(fontSize: 14, height: 1.2, letterSpacing: 0, fontWeight: FontWeight.w600);

  @override
  State<ServiceStatusSelector> createState() => _ServiceStatusSelectorState();
}

/// Joylashuv: yo'nalish, bo'lak o'lchami va nom shrifti ulushi.
typedef _Plan = ({bool row, double extent, double cross, double scale});

class _ServiceStatusSelectorState extends State<ServiceStatusSelector> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: (ServiceStatusSelector.statuses.length - 1).toDouble(),
    value: _indexOf(widget.value),
  );
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  static double _indexOf(String status) => math.max(0, ServiceStatusSelector.statuses.indexOf(status)).toDouble();

  @override
  void didUpdateWidget(ServiceStatusSelector old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _slideTo(_indexOf(widget.value));
  }

  void _slideTo(double target) {
    if (reduceMotionOf(context)) {
      _pos.value = target;
      return;
    }
    _pos.animateTo(target, duration: ServiceStatusSelector.slide, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _pos.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _tap(String status) {
    if (!widget.enabled || widget.saving) return;
    if (widget.locked.contains(status)) {
      final unlock = widget.onLocked;
      if (unlock != null) {
        unawaited(HapticFeedback.selectionClick());
        unlock(status);
        return;
      }
      unawaited(HapticFeedback.lightImpact());
      if (!reduceMotionOf(context)) _shake.forward(from: 0);
      return;
    }
    if (status == widget.value) return;
    unawaited(HapticFeedback.selectionClick());
    widget.onChanged?.call(status);
  }

  /// Joylashuv rejasi: uchala nom bir qatorga (umumiy shriftda, kamida
  /// `_minHorizontal` ulushda) sig'sa — yonma-yon, aks holda ustma-ust.
  _Plan _plan(double width, List<String> labels, TextStyle style, TextScaler scaler, TextDirection dir) {
    final n = labels.length;
    final cell = (width - _pad * 2 - _gap * (n - 1)) / n;
    final inner = cell - _hPad * 2 - _inlineGlyph - _inlineGap;
    var k = 1.0;
    final painter = TextPainter(textDirection: dir, textScaler: scaler, maxLines: 1);
    for (final label in labels) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      if (painter.width > inner) k = math.min(k, inner / painter.width * 0.99);
    }
    if (k >= _minHorizontal) {
      final line = scaler.scale((style.fontSize ?? 14) * k) * (style.height ?? 1.2);
      final h = math.max(_minHeight, _vPad * 2 + math.max(line, _inlineGlyph) + 2);
      painter.dispose();
      return (row: false, extent: cell, cross: h, scale: k);
    }
    // Ustma-ust: nom bir necha qatorga o'raladi; eng uzun so'z sig'masa — shrift kichrayadi.
    final rowInner = width - _pad * 2 - _rowPad * 2 - _glyph - _rowGap;
    var rk = 1.0;
    for (final label in labels) {
      rk = math.min(
        rk,
        FitText.fit(label, style, scaler: scaler, direction: dir, maxWidth: rowInner, minScale: 0.6).scale,
      );
    }
    var h = _minRowHeight;
    for (final label in labels) {
      painter
        ..maxLines = null
        ..text = TextSpan(text: label, style: FitText.scaled(style, rk))
        ..layout(maxWidth: math.max(0, rowInner));
      h = math.max(h, painter.height + _vPad * 2 + 4);
    }
    painter.dispose();
    return (row: true, extent: h, cross: width - _pad * 2, scale: rk);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final style = ServiceStatusSelector.labelStyle(theme);
    final statuses = ServiceStatusSelector.statuses;
    final labels = [for (final s in statuses) serviceStatusLabel(l, s)];
    final idle = cs.onSurface;
    final idleGlyph = cs.onSurfaceVariant;
    // Tabletka foni — brendning asl ko'ki (qorong'i temada ham), ustida oq.
    const on = Colors.white;
    return Semantics(
      container: true,
      label: l.sellerCabinetServiceStatusLabel,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          final t = _shake.value;
          final dx = t == 0 || t == 1 ? 0.0 : math.sin(t * math.pi * 5) * 7 * (1 - t);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: LayoutBuilder(
          builder: (context, c) {
            // O'lchov qalin (tanlangan) yozuv bilan — tanlanganda ham sig'sin.
            final plan = _plan(
              c.maxWidth,
              labels,
              style.copyWith(fontWeight: FontWeight.w700),
              MediaQuery.textScalerOf(context),
              Directionality.of(context),
            );
            final vertical = plan.row;
            final n = statuses.length;
            final total = vertical ? plan.extent * n + _gap * (n - 1) + _pad * 2 : plan.cross + _pad * 2;
            final labelStyle = FitText.scaled(style, plan.scale);

            Widget segment(int i) {
              final status = statuses[i];
              final locked = widget.locked.contains(status);
              final selected = status == widget.value;
              final tappable = widget.enabled && !widget.saving && (!selected || locked);
              final content = AnimatedBuilder(
                animation: _pos,
                builder: (context, _) {
                  // Tabletka shu bo'lak ustidaligi (0..1): nom va belgi oqarib boradi.
                  final over = (1 - (_pos.value - i).abs()).clamp(0.0, 1.0);
                  // Yopiq bo'lak — xira; tanlagich band (boshqa amal) — biroz xira, saqlanayotganda — yo'q.
                  final fade = locked ? 0.45 : (widget.enabled || widget.saving ? 1.0 : 0.6);
                  final ink = Color.lerp(idle, on, over)!.withValues(alpha: fade);
                  final glyphInk = Color.lerp(idleGlyph, on, over)!.withValues(alpha: fade);
                  final Widget mark;
                  if (widget.saving && selected) {
                    mark = SizedBox.square(
                      dimension: _glyph,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: on),
                      ),
                    );
                  } else if (locked) {
                    mark = Image.asset(
                      'assets/images/glyphs/lock.png',
                      width: _glyph - 2,
                      height: _glyph - 2,
                      color: glyphInk,
                      colorBlendMode: BlendMode.srcIn,
                      excludeFromSemantics: true,
                    );
                  } else {
                    mark = ServiceStatusGlyph(ServiceStatusMark.ofStatus(status), size: _glyph, color: glyphInk);
                  }
                  final text = Text(
                    labels[i],
                    textAlign: vertical ? TextAlign.start : TextAlign.center,
                    maxLines: vertical ? null : 1,
                    softWrap: vertical,
                    style: labelStyle.copyWith(color: ink, fontWeight: over > 0.5 ? FontWeight.w700 : FontWeight.w600),
                  );
                  if (vertical) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _rowPad, vertical: _vPad),
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: _glyph,
                            child: Center(child: mark),
                          ),
                          const SizedBox(width: _rowGap),
                          Expanded(child: text),
                        ],
                      ),
                    );
                  }
                  // Yonma-yon: kichik belgi va nom bitta qatorda (ixcham bo'lak).
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: _vPad),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: _inlineGlyph,
                          child: FittedBox(child: mark),
                        ),
                        const SizedBox(width: _inlineGap),
                        Flexible(child: text),
                      ],
                    ),
                  );
                },
              );
              return KeyedSubtree(
                key: ValueKey('${widget.keyPrefix}-$status'),
                child: Semantics(
                  button: true,
                  inMutuallyExclusiveGroup: true,
                  selected: selected,
                  enabled: tappable,
                  label: locked && widget.lockReason.isNotEmpty ? '${labels[i]}. ${widget.lockReason}' : labels[i],
                  onTap: tappable ? () => _tap(status) : null,
                  excludeSemantics: true,
                  child: SizedBox(
                    width: vertical ? plan.cross : plan.extent,
                    height: vertical ? plan.extent : plan.cross,
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: widget.enabled && !widget.saving ? () => _tap(status) : null,
                        splashFactory: NoSplash.splashFactory,
                        highlightColor: on.withValues(alpha: 0.06),
                        child: content,
                      ),
                    ),
                  ),
                ),
              );
            }

            final thumb = AnimatedBuilder(
              animation: _pos,
              builder: (context, child) {
                final offset = _pad + _pos.value * (plan.extent + _gap);
                return Positioned(
                  left: vertical ? _pad : offset,
                  top: vertical ? offset : _pad,
                  width: vertical ? plan.cross : plan.extent,
                  height: vertical ? plan.extent : plan.cross,
                  child: child!,
                );
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: ServiceStatusGlyph.gradientOf(AppColors.brandBlue),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: dark
                      ? null
                      : [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                ),
              ),
            );

            final segments = [for (var i = 0; i < n; i++) segment(i)];
            return SizedBox(
              height: total,
              child: DecoratedBox(
                decoration: BoxDecoration(color: insetColorOf(theme), borderRadius: BorderRadius.circular(16)),
                child: Stack(
                  children: [
                    thumb,
                    Padding(
                      padding: const EdgeInsets.all(_pad),
                      child: vertical
                          ? Column(
                              children: [
                                for (final (i, w) in segments.indexed) ...[if (i > 0) const SizedBox(height: _gap), w],
                              ],
                            )
                          : Row(
                              children: [
                                for (final (i, w) in segments.indexed) ...[if (i > 0) const SizedBox(width: _gap), w],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
