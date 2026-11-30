import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';

/// Robotli pastki oynani ochadi ([RobotSheet] yoki uni o'raydigan vidjet).
/// true — asosiy tugma bosildi; false — yopildi (×, oyna tashqarisi yoki
/// "orqaga"); null — oyna javobsiz olib tashlandi (masalan, yo'naltirish).
Future<bool?> showRobotSheet(BuildContext context, {required Widget sheet}) => _openRobotSheet<bool>(context, sheet);

/// Muqobil yo'lli robot oynasi (masalan, Tezkor advokatdagi 402 "avvalgi
/// xizmat kerak": asosiy tugma va [RobotSheet.children] dagi yo'llar).
/// [RobotSheetOption] o'z [RobotSheetOption.value] si bilan yopadi.
///
/// Natija: tanlangan yo'lning qiymati; asosiy tugma bosilsa — [action];
/// yopildi (×, oyna tashqarisi, "orqaga") yoki javobsiz olib tashlandi — null.
Future<T?> showRobotSheetChoice<T extends Object>(
  BuildContext context, {
  required Widget sheet,
  required T action,
}) async {
  final result = await _openRobotSheet<Object>(context, sheet);
  // RobotSheet o'zi true (asosiy tugma) yoki false (yopildi) bilan yopiladi.
  if (result == true) return action;
  if (result is bool) return null;
  return result is T ? result : null;
}

Future<T?> _openRobotSheet<T>(BuildContext context, Widget sheet) {
  final cs = Theme.of(context).colorScheme;
  final reduce = reduceMotionOf(context);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.coachScrim(cs).withValues(alpha: 0.7),
    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 460),
    pageBuilder: (_, _, _) => sheet,
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
      child: child,
    ),
  );
}

/// Yordamchi robotli pastki oyna (bosh sahifa tanishtiruvi, 2026-11-17;
/// foydalanuvchi: "AI instruktor pastdan chiqib kelgandek"):
/// - brend ko'ki gradientli panel, tepa chetida yordamchi robot ([TourRobot]):
///   tana pastdan ko'tariladi, bosh ustidan tushadi, qo'llar yon tomondan uchib
///   keladi, ko'zlar yonadi (shu lahzada telefon yengil tebranadi); keyin robot
///   qo'l silkitib salom beradi va kaft bilan "tushuntiradi", havoda suzadi;
/// - ortida golografik halqa va ko'tarilayotgan nur zarralari (kod bilan
///   chiziladi — rasm emas);
/// - ~5 s dan keyin ([TourRobot.liveFor]; 2026-11-21, unumdorlik: oyna ochiq
///   turganda doim 60 kadr/s chizilardi) robot tinchlanadi, halqa aylanishi va
///   zarralar sekinlashib to'xtaydi — oyna shu holatda turadi, kadr so'ralmaydi
///   (tanishtiruv har ochilishda chiqadi — egasi talabi; ostidagi bosh sahifa
///   bezaklari ham oyna turganda to'xtaydi);
/// - sarlavha ([title] — robotning gapi), izoh ([text]), oq asosiy tugma
///   ([action] — `true` bilan yopiladi), yopish (×).
///
/// Ekranga sig'adi: oyna bo'yi ekrandan (status bar ostidan) oshmaydi — past
/// ekranda robot kichrayadi, matn suriladi, tugma doim ko'rinadi; eni 520 dan
/// oshmaydi (planshet, yotiq ekran) va yon chetlarni (kamera kesigi) chetlab
/// o'tadi. Katta matnda so'z o'rtasidan bo'linmaydi (shrift kichrayadi).
/// "Harakatni kamaytirish"da (Android `disableAnimations`, iOS `reduceMotion`)
/// yoki [animate] = false bo'lsa hammasi darhol va harakatsiz.
///
/// Belgili oyna ([icon]) cheksiz harakatlanmaydi — kirish (1,5 s) va jonli
/// belgi dam oladi, testlarda `pumpAndSettle` tugaydi; robotli oyna ham
/// [TourRobot.liveFor] dan keyin tinchlanadi.
class RobotSheet extends StatefulWidget {
  const RobotSheet({
    super.key,
    required this.title,
    required this.text,
    required this.action,
    this.icon,
    this.children = const [],
    this.childrenTitle = '',
    this.animate = true,
  });

  final String title;
  final String text;

  /// Asosiy (oq) tugma yozuvi.
  final String action;

  /// Robot o'rniga oddiy jonli belgi (panel tepasida, oq, [IconBadge]) —
  /// SOS'dagi qulf (2026-11-19, foydalanuvchi: "robot emas, shunchaki qulf
  /// chiqib kelishi kerak"). null — robot.
  final IconData? icon;

  /// Izoh ([text]) va asosiy tugma orasidagi qatorlar — masalan, muqobil
  /// yo'llar ([RobotSheetOption]; oyna [showRobotSheetChoice] bilan ochiladi).
  /// Matn bilan birga suriladi, tugma doim ko'rinadi. Bo'sh — oyna avvalgidek.
  final List<Widget> children;

  /// [children] ustidagi qisqa yozuv ("Bulardan biri guruhni ham ochadi:");
  /// '' — yo'q.
  final String childrenTitle;

  /// false — kirish harakatisiz va belgi tinch (ko'rinish rasmlari, testlar).
  final bool animate;

  /// Oynaning eng katta eni.
  static const maxWidth = 520.0;

  @override
  State<RobotSheet> createState() => _RobotSheetState();
}

class _RobotSheetState extends State<RobotSheet> with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// Robot ortidagi halqa va zarralar soati — robot bilan birga [TourRobot.liveFor]
  /// davomida, oxirida sekinlashib to'xtaydi ([_HoloPainter.phaseOf]).
  late final AnimationController _idle = AnimationController(vsync: this, duration: TourRobot.liveFor);
  bool _started = false;
  bool _reduce = false;
  bool _buzzed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduce = !widget.animate || reduceMotionOf(context);
    if (_reduce) {
      _enter.value = 1;
      return;
    }
    _enter
      ..addListener(_buzz)
      ..forward();
    // Soat faqat robot ortidagi halqa va zarralar uchun: belgili oynada ular
    // chizilmaydi — behuda kadr so'ralmasin (testlarda `pumpAndSettle` tugaydi).
    if (widget.icon == null) _idle.forward();
  }

  /// Robot "yonganda" (ko'zlari yonadi) — yengil tebranish (bir marta).
  void _buzz() {
    if (_buzzed || _enter.value < 0.6) return;
    _buzzed = true;
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _enter.dispose();
    _idle.dispose();
    super.dispose();
  }

  double _span(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((_enter.value - a) / (b - a)).clamp(0.0, 1.0));

  /// [child] [a]..[b] oralig'ida pastdan chiqib keladi (o'zi qayta qurilmaydi).
  Widget _appear(double a, double b, Widget child) => AnimatedBuilder(
    animation: _enter,
    child: child,
    builder: (_, child) {
      final v = _span(a, b, Curves.easeOutCubic);
      return Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
      );
    },
  );

  /// Izoh ostidagi qatorlar ([RobotSheet.childrenTitle] va [RobotSheet.children]).
  Widget _extra(ThemeData theme, Color on) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      if (widget.childrenTitle.isNotEmpty) ...[
        FitText(
          widget.childrenTitle,
          style: theme.textTheme.labelLarge!.copyWith(color: on.withValues(alpha: 0.82), height: 1.3),
        ),
        const SizedBox(height: 8),
      ],
      for (var i = 0; i < widget.children.length; i++) ...[if (i > 0) const SizedBox(height: 8), widget.children[i]],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final w = math.max(0.0, math.min(RobotSheet.maxWidth, size.width - pad.left - pad.right));
    // Robot eniga va ekran bo'yiga qarab: past ekranda (yotiq, kichik telefon) kichikroq.
    final byHeight = (size.height - pad.top) * 0.36 / 1.16;
    final icon = widget.icon;
    final robot = icon == null;
    final rw = math.min((w * 0.5).clamp(168.0, 230.0), math.max(96.0, byHeight)).toDouble();
    final rh = robot ? RobotLayout(rw).height : 0.0;
    // Robotning panel ustida qoladigan qismi (belgi bo'lsa — yo'q, belgi panel ichida).
    final rise = rh * 0.6;
    final cx = w / 2;
    // Sarlavha — robotning "gapi": uzunroq jumla, shuning uchun biroz
    // kichikroq shrift — uch qatorda ham og'ir ko'rinmaydi.
    final title = theme.textTheme.headlineMedium?.copyWith(
      color: on,
      fontSize: 26,
      fontWeight: FontWeight.w800,
      height: 1.12,
      letterSpacing: -0.5,
    );
    final body = theme.textTheme.bodyLarge?.copyWith(color: on.withValues(alpha: 0.86), fontSize: 15.5, height: 1.4);
    final extra = widget.children.isNotEmpty || widget.childrenTitle.isNotEmpty;

    final panel = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppColors.menuGradient(cs),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, robot ? rh - rise + 22 : 30, 24, pad.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Matn joyga sig'masa suriladi; tugma doim ko'rinadi.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (icon != null) ...[
                      Center(
                        child: IconBadge(icon: icon, color: on, size: 84, animate: widget.animate),
                      ),
                      const SizedBox(height: 14),
                    ],
                    _appear(0.46, 0.78, FitText(widget.title, textAlign: TextAlign.center, style: title!)),
                    const SizedBox(height: 12),
                    _appear(0.52, 0.84, FitText(widget.text, textAlign: TextAlign.center, style: body!)),
                    if (extra) _appear(0.55, 0.88, _extra(theme, on)),
                  ],
                ),
              ),
            ),
            SizedBox(height: extra ? 20 : 26),
            _appear(
              0.58,
              0.92,
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: on,
                  foregroundColor: AppColors.brandInk,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  textStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 17),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(widget.action, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // "Orqaga" va oyna tashqarisi — aniq javob (false); javobsiz olib
      // tashlash (yo'naltirish) — null. Natija turi ochiq (`Object?`):
      // [showRobotSheetChoice] da oyna tanlangan yo'l qiymati bilan yopiladi.
      child: PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(false);
        },
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(left: pad.left, right: pad.right),
            child: SizedBox(
              width: w,
              child: ConstrainedBox(
                // Robot status bar ostiga kirmaydi.
                constraints: BoxConstraints(maxHeight: math.max(0, size.height - pad.top - 8)),
                child: Material(
                  type: MaterialType.transparency,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: rise),
                        child: panel,
                      ),
                      // Golografik halqa va nur zarralari (robot ortida) — o'z qatlamida
                      // qayta chiziladi, sahifa qayta qurilmaydi.
                      if (robot)
                        Positioned(
                          left: cx - rw * 0.95,
                          top: 0,
                          width: rw * 1.9,
                          height: rh + 24,
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _HoloPainter(
                                  enter: _enter,
                                  idle: _reduce ? null : _idle,
                                  ringCenter: Offset(rw * 0.95, rh * 0.95),
                                  ringSize: Size(rw * 1.0, rw * 0.22),
                                  light: on,
                                  tint: cs.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (robot)
                        Positioned(
                          left: cx - rw / 2,
                          top: 0,
                          width: rw,
                          height: rh,
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _enter,
                                builder: (_, _) {
                                  final robot = TourRobot(width: rw, appear: _span(0.12, 0.72));
                                  // Tinch oyna (animate: false) — robot ham suzmaydi ("Harakatni
                                  // kamaytirish"ni u o'zi ham biladi).
                                  if (!_reduce) return robot;
                                  return MediaQuery(
                                    data: MediaQuery.of(context).copyWith(disableAnimations: true),
                                    child: robot,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 14,
                        top: rise + 14,
                        child: _appear(
                          0.4,
                          0.7,
                          IconButton(
                            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                            style: IconButton.styleFrom(
                              backgroundColor: on.withValues(alpha: 0.16),
                              foregroundColor: on,
                            ),
                            icon: const Icon(AppIcons.close, size: 20),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                        ),
                      ),
                    ],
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

/// Robot oynasidagi muqobil yo'l ([RobotSheet.children]; 402 oynasidagi
/// videokonsultatsiya, chat, hujjat, xizmatlar kabi): ko'k panel ustida oq
/// shaffof kapsula — chapda oq belgi ([image] — bir rangli glif PNG, yoki
/// [icon]), nom (o'raladi; "…" yo'q, so'z bo'linmaydi), o'ngda "›".
/// Bosiladigan joy to'liq enli, bo'yi ≥ [minHeight].
///
/// Bosilsa — [onTap]; berilmasa oyna [value] bilan yopiladi (oyna
/// [showRobotSheetChoice] bilan ochilgan bo'lishi kerak — [showRobotSheet]
/// faqat true/false qaytaradi).
class RobotSheetOption extends StatelessWidget {
  const RobotSheetOption({super.key, required this.label, this.image, this.icon, this.value, this.onTap})
    : assert(value != null || onTap != null, 'RobotSheetOption: value yoki onTap kerak');

  final String label;

  /// Glif rasmi (`assets/images/glyphs/…`, `assets/images/services/…`): oqqa bo'yaladi.
  final String? image;

  /// Rasm bo'lmasa — belgi.
  final IconData? icon;

  /// Oyna shu qiymat bilan yopiladi ([onTap] berilmasa).
  final Object? value;
  final VoidCallback? onTap;

  static const minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    final radius = BorderRadius.circular(16);
    final asset = image;
    final glyph = icon;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: on.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: on.withValues(alpha: 0.18)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap ?? () => Navigator.of(context).pop(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 10, 8),
                child: Row(
                  children: [
                    if (asset != null || glyph != null) ...[
                      SizedBox(
                        width: 30,
                        child: Center(
                          child: asset != null
                              ? Image.asset(
                                  asset,
                                  width: 30,
                                  height: 26,
                                  fit: BoxFit.contain,
                                  color: on,
                                  colorBlendMode: BlendMode.srcIn,
                                  filterQuality: FilterQuality.medium,
                                  excludeFromSemantics: true,
                                )
                              : Icon(glyph, size: 24, color: on),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FitText(
                        label,
                        style: theme.textTheme.titleSmall!.copyWith(
                          color: on,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(AppIcons.chevronRight, size: 20, color: on.withValues(alpha: 0.75)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Robot ortidagi golografik halqa (ikki qatlam: yaxlit nur va aylanuvchi
/// uzuq-uzuq chiziq) va halqadan ko'tarilib so'nadigan nur zarralari. Robot
/// tinchlanganda ([TourRobot.calmFor]) aylanish va ko'tarilish silliq
/// sekinlashib to'xtaydi ("Harakatni kamaytirish"dagidek tinch rasm qoladi).
class _HoloPainter extends CustomPainter {
  _HoloPainter({
    required this.enter,
    required this.idle,
    required this.ringCenter,
    required this.ringSize,
    required this.light,
    required this.tint,
  }) : super(repaint: Listenable.merge([enter, ?idle]));

  /// Oyna kirishi (halqa 0,3..0,85 da ochiladi) va robot "tirik" turgan vaqt
  /// (0 → 1 = [TourRobot.liveFor]; null — harakatsiz).
  final Animation<double> enter;
  final Animation<double>? idle;

  /// Halqa va zarralarning bir sikli (soniya): halqa shu vaqtda bir aylanadi.
  static const _cycle = 6.0;

  /// [v] (soat, 0..1) dan sikl ulushi: oxirgi [TourRobot.calmFor] da tezlik
  /// silliq nolga tushadi — ∫(1 − smoothstep) = x − x³ + x⁴/2 (sakrash yo'q).
  static double phaseOf(double v) {
    double sec(Duration d) => d.inMicroseconds / Duration.microsecondsPerSecond;
    final live = sec(TourRobot.liveFor);
    final calm = sec(TourRobot.calmFor);
    final from = live - calm;
    final s = v * live;
    if (s <= from) return s / _cycle;
    final x = ((s - from) / calm).clamp(0.0, 1.0);
    return (from + calm * (x - x * x * x + x * x * x * x / 2)) / _cycle;
  }

  final Offset ringCenter;
  final Size ringSize;
  final Color light;
  final Color tint;

  static const _particles = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final appear = Curves.easeOutCubic.transform(((enter.value - 0.3) / 0.55).clamp(0.0, 1.0));
    final t = idle == null ? 0.0 : phaseOf(idle!.value);
    if (appear <= 0) return;
    final ring = Rect.fromCenter(center: ringCenter, width: ringSize.width * appear, height: ringSize.height * appear);
    // Halqa ostidagi yumshoq nur.
    canvas.drawOval(
      ring.inflate(10),
      Paint()
        ..color = tint.withValues(alpha: 0.35 * appear)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = light.withValues(alpha: 0.55 * appear),
    );
    // Aylanuvchi uzuq-uzuq tashqi halqa.
    final outer = ring.inflate(9);
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = light.withValues(alpha: 0.4 * appear);
    const segments = 14;
    for (var i = 0; i < segments; i++) {
      final a = (i / segments + t) * 2 * math.pi;
      canvas.drawArc(outer, a, 0.18, false, dash);
    }
    // Ko'tarilayotgan nur zarralari (har biri o'z tezligi va joyi bilan).
    final rnd = math.Random(7);
    for (var i = 0; i < _particles; i++) {
      final x0 = rnd.nextDouble();
      final speed = 0.6 + rnd.nextDouble() * 0.8;
      final phase = rnd.nextDouble();
      final radius = 1.2 + rnd.nextDouble() * 1.8;
      final p = (t * speed + phase) % 1.0;
      final x = ringCenter.dx + (x0 - 0.5) * ringSize.width * 1.5 + math.sin((p + x0) * math.pi * 2) * 6;
      final y = ringCenter.dy - p * size.height * 0.95;
      final fade = math.sin(p * math.pi) * appear;
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..color = light.withValues(alpha: 0.7 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  @override
  bool shouldRepaint(_HoloPainter old) =>
      old.enter != enter ||
      old.idle != idle ||
      old.ringCenter != ringCenter ||
      old.ringSize != ringSize ||
      old.light != light ||
      old.tint != tint;
}
