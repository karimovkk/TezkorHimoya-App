import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Dumaloq tugma turi (tasdiqlangan prototip `call_v1`).
enum CallButtonKind {
  /// Oq-shaffof "shisha".
  glass,

  /// Yoqilgan holat (oq doira, to'q belgi) — iPhone'dagidek: ovozsiz,
  /// karnay, kamera o'chiq.
  selected,

  /// Yashil — qabul qilish.
  accept,

  /// Qizil — rad etish / tugatish.
  decline,

  /// Qo'ng'iroq tugagan: kulrang.
  off,
}

/// Qo'ng'iroq ekranlaridagi dumaloq tugma va ostida yozuvi: kiruvchi
/// qo'ng'iroqning katta "Qabul qilish" / "Rad etish" tugmalari, boshqaruv
/// katagi (Karnay, Video, Ovozsiz, Chat, Tugatish, Kichraytirish) va video
/// panel (faqat belgi, [showLabel] = false).
///
/// - Yozuv "…" bilan kesilmaydi — sig'masa kichrayadi; katta matnda ko'pi
///   bilan ×1,3 o'sadi (tugmalar joyidan chiqmasin).
/// - Bosiladigan joy — doiraning o'zi (≥ 48 pt).
/// - Nofaol ([onPressed] null) — xira.
/// - Ekran o'quvchi va bosib turish uchun yozuv — ko'rsatma (`Tooltip`);
///   [tooltip] false — sahifa (Overlay) yo'q joyda, yozuv `Semantics` da.
class RingActionButton extends StatelessWidget {
  const RingActionButton({
    super.key,
    required this.label,
    this.icon,
    this.glyph,
    this.kind = CallButtonKind.glass,
    this.size = 74,
    this.iconSize,
    this.labelWidth,
    this.showLabel = true,
    this.onPressed,
    this.loading = false,
    this.tooltip = true,
  });

  final String label;
  final IconData? icon;

  /// [icon] o'rniga maxsus belgi (masalan, yotiq trubka — [CallHangUpGlyph]).
  final Widget? glyph;
  final CallButtonKind kind;
  final double size;
  final double? iconSize;

  /// Yozuv eni (standart — doiradan 32 pt keng).
  final double? labelWidth;
  final bool showLabel;
  final VoidCallback? onPressed;

  /// So'rov ketmoqda (qabul qilinmoqda): doirada aylanma, bosilmaydi.
  final bool loading;
  final bool tooltip;

  /// Yozuvlar matn kattaligi bilan shu chegaragacha o'sadi.
  static const maxLabelScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      CallButtonKind.glass => (AppColors.callGlass, AppColors.callOnDark),
      CallButtonKind.selected => (AppColors.callOnDark, AppColors.callInk),
      CallButtonKind.accept => (AppColors.callAccept, AppColors.callOnDark),
      CallButtonKind.decline => (AppColors.callDecline, AppColors.callOnDark),
      CallButtonKind.off => (AppColors.callOnDark.withValues(alpha: 0.18), AppColors.callOnDark.withValues(alpha: 0.7)),
    };
    final enabled = onPressed != null && !loading;
    final colored = kind == CallButtonKind.accept || kind == CallButtonKind.decline;
    final dim = !enabled && !loading;
    final inner = loading
        ? SizedBox.square(
            dimension: size * 0.34,
            child: CircularProgressIndicator(strokeWidth: 3, color: fg),
          )
        : glyph ?? Icon(icon, size: iconSize ?? size * 0.4, color: fg);
    Widget circle = Material(
      type: MaterialType.transparency,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        customBorder: const CircleBorder(),
        splashFactory: NoSplash.splashFactory,
        highlightColor: (kind == CallButtonKind.selected ? AppColors.callShade : AppColors.callOnDark).withValues(
          alpha: 0.18,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(child: ExcludeSemantics(child: inner)),
        ),
      ),
    );
    final fade = motionDurationOf(context, const Duration(milliseconds: 180));
    circle = AnimatedContainer(
      duration: fade,
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: kind == CallButtonKind.glass
            ? Border.all(color: AppColors.callOnDark.withValues(alpha: 0.08), width: 0.8)
            : null,
        boxShadow: colored && !dim
            ? [BoxShadow(color: bg.withValues(alpha: 0.36), blurRadius: 22, offset: const Offset(0, 8))]
            : null,
      ),
      child: circle,
    );
    if (tooltip) circle = Tooltip(message: label, child: circle);
    final semantics = Semantics(
      button: true,
      enabled: enabled,
      selected: kind == CallButtonKind.selected,
      // Ko'rsatma bo'lsa — yozuv o'shandan (ikki marta o'qilmasin).
      label: tooltip ? null : label,
      child: circle,
    );
    final body = !showLabel
        ? semantics
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              semantics,
              const SizedBox(height: 8),
              // Yozuv ham bosiladi (kattaroq nishon).
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: enabled ? onPressed : null,
                child: SizedBox(
                  width: labelWidth ?? size + 32,
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxLabelScale),
                        style: TextStyle(
                          fontFamily: AppText.body,
                          fontSize: size >= 76 ? 15 : 13,
                          height: 1.2,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.1,
                          color: AppColors.callOnDark.withValues(alpha: 0.94),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
    return AnimatedOpacity(opacity: dim ? 0.36 : 1, duration: fade, child: body);
  }
}

/// "Go'shakni qo'yish" belgisi: telefon trubkasi yotiq (iPhone'dagi
/// `phone.down.fill` kabi) — trubka 135° burilgan.
class CallHangUpGlyph extends StatelessWidget {
  const CallHangUpGlyph({super.key, required this.size, this.color = AppColors.callOnDark});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi * 0.75,
    child: Icon(AppIcons.callFill, size: size, color: color),
  );
}
