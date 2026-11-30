import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Suv belgisi eni: odatda [LockPanelBackground.watermarkMax] (300 pt); qisqa
/// ekranda (SE, 8, kichik Android) klaviaturaning birinchi qatoridan kamida
/// 16 pt yuqorida tugaydi — tugmalar ostida qolmaydi.
///
/// Klaviatura joyi eng katta tugma (80 pt) bilan hisoblanadi: qoida matnga
/// bog'liq emas, shuning uchun maxfiylik pardasi (`PrivacyCover`) va iOS native
/// parda (`AppDelegate.swift`) ham aynan shunday chizadi — qaytganda parda va
/// qulf paneli almashinuvi sezilmaydi. Yotqizilgan holatda klaviatura o'ngda — 300.
double lockWatermarkWidth(Size size, EdgeInsets padding) {
  if (PinPanelMetrics.isLandscape(size)) return LockPanelBackground.watermarkMax;
  final keysTop =
      size.height -
      padding.bottom -
      PinPanelMetrics.footerHeight -
      PinPanelMetrics.bottomPadding -
      4.6 * PinPanelMetrics.maxKey;
  final width = (keysTop - LockPanelBackground.watermarkGap - LockPanelBackground.watermarkTop) * LockMark.aspect;
  return width.clamp(0.0, LockPanelBackground.watermarkMax);
}

/// Qulf paneli foni: yon menyudagi ko'k gradient (`AppColors.menuGradient`),
/// chap tepada xira TH qalqoni (suv belgisi — tugmalar ostida emas,
/// [lockWatermarkWidth]), status bar oq.
class LockPanelBackground extends StatelessWidget {
  const LockPanelBackground({super.key, required this.child});

  final Widget child;

  /// Suv belgisi: eng katta eni, joyi (chap tepa) va klaviaturagacha oraliq.
  static const watermarkMax = 300.0;
  static const watermarkTop = -36.0;
  static const watermarkStart = -96.0;
  static const watermarkGap = 16.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = lockWatermarkWidth(MediaQuery.sizeOf(context), MediaQuery.paddingOf(context));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.menuGradient(cs),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (width > 0)
              PositionedDirectional(
                top: watermarkTop,
                start: watermarkStart,
                child: RepaintBoundary(
                  child: ExcludeSemantics(
                    child: Image.asset(
                      LockMark.asset,
                      width: width,
                      color: cs.onPrimary.withValues(alpha: 0.07),
                      colorBlendMode: BlendMode.srcIn,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Panel o'lchamlari: tugma diametri [k], oraliqlar, belgi ko'rinadimi va
/// sarlavha bo'lagi oraliqlari (§9). Joy kam bo'lsa avval oraliqlar qisqaradi,
/// keyin tugmalar (kamida 56 pt), oxirida sarlavha `FittedBox` bilan kichrayadi.
@immutable
class PinPanelMetrics {
  const PinPanelMetrics({
    required this.k,
    required this.gv,
    required this.gh,
    required this.gap,
    required this.titleGap,
    required this.messageGap,
    required this.showMark,
    required this.landscape,
    required this.contentWidth,
  });

  static const maxContentWidth = 400.0;
  static const sidePadding = 24.0;
  static const footerHeight = 48.0;
  static const bottomPadding = 12.0;
  static const statusHeight = 40.0;
  static const markHeight = 52.0;
  static const markLandscape = 40.0;
  static const markGap = 20.0;
  static const minKey = 56.0;
  static const maxKey = 80.0;

  /// Sarlavha (yoki belgi) status bar ostiga yopishib qolmasin — eng kam tepa
  /// oraliq (tepa qator — yopish/orqaga — bo'lsa, u o'zi oraliq: 0).
  static const minTop = 16.0;

  /// Tugma diametri.
  final double k;

  /// Qatorlar va ustunlar orasi.
  final double gv;
  final double gh;

  /// Sarlavha va klaviatura orasi.
  final double gap;

  /// Sarlavha → nuqtalar, nuqtalar → xabar.
  final double titleGap;
  final double messageGap;
  final bool showMark;
  final bool landscape;

  /// Kontent eni (yon chetlarsiz).
  final double contentWidth;

  double get keypadWidth => 3 * k + 2 * gh;
  double get keypadHeight => 4 * k + 3 * gv;

  /// Yotqizilgan holat: eni bo'yidan katta va bo'yi 560 dan kichik.
  static bool isLandscape(Size size) => size.width > size.height && size.height < 560;

  /// [headerFor] — berilgan oraliqlar bilan sarlavha bo'lagining eng kichik balandligi.
  static PinPanelMetrics compute({
    required Size size,
    required EdgeInsets padding,
    required double topBar,
    required double banner,
    required double Function(double titleGap, double messageGap, double width) headerFor,
    bool footer = true,
    double minTop = PinPanelMetrics.minTop,
  }) {
    final safeW = size.width - padding.left - padding.right;
    final safeH = size.height - padding.top - padding.bottom;
    if (isLandscape(size)) {
      final k = ((safeH - topBar - banner - 24) / 4.6).clamp(minKey, maxKey);
      final width = math.min(safeW, maxContentWidth * 2) / 2 - sidePadding - 16;
      return PinPanelMetrics(
        k: k,
        gv: 0.2 * k,
        gh: (0.4 * k).clamp(16, 32),
        gap: 0,
        titleGap: 16,
        messageGap: 8,
        showMark: safeH >= 420,
        landscape: true,
        contentWidth: math.max(120, width),
      );
    }
    final width = math.min(safeW, maxContentWidth) - 2 * sidePadding;
    final gh0 = (0.4 * width / 3.8).clamp(16.0, 32.0);
    final kW = (width - 2 * gh0) / 3;
    // Tepada kamida [minTop] — tugmalar shu joysiz hisoblanadi.
    final avail = safeH - topBar - banner - (footer ? footerHeight : 0) - bottomPadding - minTop;
    var titleGap = 28.0;
    var messageGap = 12.0;
    var gap = 24.0;
    var hh = headerFor(titleGap, messageGap, width);
    if (avail - hh - gap - 4.6 * minKey < 0) {
      titleGap = 16;
      messageGap = 8;
      gap = 12;
      hh = headerFor(titleGap, messageGap, width);
    }
    final kH = (avail - hh - gap) / 4.6;
    final k = math.min(kW, kH).clamp(minKey, maxKey);
    final showMark = avail - hh - gap - 4.6 * maxKey >= markHeight + markGap;
    return PinPanelMetrics(
      k: k,
      gv: 0.2 * k,
      gh: (0.4 * k).clamp(16, 32),
      gap: gap,
      titleGap: titleGap,
      messageGap: messageGap,
      showMark: showMark,
      landscape: false,
      contentWidth: width,
    );
  }
}

/// "PIN-kod" kabi chiziqcha bilan yozilgan so'zlar qator oxirida bo'linmasin
/// (ruscha "Введите PIN-/код"): chiziqchadan keyin ko'rinmas "so'z
/// bog'lovchi" (U+2060) qo'yiladi — shrift uni chizmaydi, ekran o'quvchi o'qimaydi.
String keepHyphenated(String s) => s.replaceAllMapped(RegExp(r'(?<=\p{L})-(?=\p{L})', unicode: true), (_) => '-⁠');

/// Sarlavha va matn (ko'k panelda) uchun bitta juftlik — oqimdagi har qadam.
typedef PinHeaderText = ({String title, String? body});

/// Ko'k paneldagi matn uslublari (oq, kamida 86 %).
abstract final class PinPanelText {
  static TextStyle title(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return (t.titleLarge ?? const TextStyle(fontSize: 22)).copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onPrimary,
      height: 1.25,
    );
  }

  static TextStyle body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return (t.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 15,
      height: 1.4,
      color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.86),
    );
  }

  static TextStyle messageStrong(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return (t.bodyMedium ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: Theme.of(context).colorScheme.onPrimary,
    );
  }

  static TextStyle message(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return (t.bodyMedium ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.86),
    );
  }

  /// Sarlavha va matn: matn kattalashuvi 1,6 gacha.
  static TextScaler headerScaler(BuildContext context) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);

  /// Xabar va "unutdingizmi" havolasi: 1,3 gacha.
  static TextScaler messageScaler(BuildContext context) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);

  static double _measure(
    BuildContext context,
    String text,
    TextStyle style,
    TextScaler scaler,
    double width, {
    int? maxLines,
  }) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: maxLines,
      textAlign: TextAlign.center,
    )..layout(maxWidth: math.max(1, width));
    final h = p.height;
    p.dispose();
    return h;
  }

  /// Sarlavha (≤ 2 qator) va izoh bo'lagi balandligi.
  static double titleBlockHeight(BuildContext context, {required String title, String? body, required double width}) {
    final hs = headerScaler(context);
    var h = _measure(context, keepHyphenated(title), PinPanelText.title(context), hs, width, maxLines: 2);
    if (body != null && body.isNotEmpty) {
      h += 8 + _measure(context, keepHyphenated(body), PinPanelText.body(context), hs, width);
    }
    return h;
  }

  /// Oqimdagi eng baland sarlavha bo'lagi — hamma qadamda shu joy ajratiladi
  /// (belgi, nuqtalar va klaviatura qadam almashganda joyidan siljimaydi).
  static double reservedTitleHeight(BuildContext context, List<PinHeaderText> texts, {required double width}) {
    var h = 0.0;
    for (final t in texts) {
      h = math.max(h, titleBlockHeight(context, title: t.title, body: t.body, width: width));
    }
    return h;
  }

  /// Sarlavha bo'lagi balandligi: sarlavha (≤ 2 qator), matn, nuqtalar va
  /// 2 qatorlik xabar zaxirasi. [reserve] berilsa — oqimdagi eng balandi bo'yicha.
  static double headerHeight(
    BuildContext context, {
    required String title,
    String? body,
    required double titleGap,
    required double messageGap,
    required double width,
    List<PinHeaderText>? reserve,
  }) {
    final texts = reserve == null || reserve.isEmpty ? [(title: title, body: body)] : reserve;
    final line = _measure(context, 'A', PinPanelText.message(context), messageScaler(context), width);
    return reservedTitleHeight(context, texts, width: width) +
        titleGap +
        PinPanelMetrics.statusHeight +
        messageGap +
        2 * line;
  }
}

/// [maxWidth] da 2–[maxLines] qatorga o'tadigan matn uchun eng tor kenglik,
/// qatorlar soni o'zgarmaydigan ([BalancedTitle] qoidasi): oxirgi qatorda
/// bitta so'z qolmaydi. Eng uzun so'zdan tor emas — so'z bo'linmaydi.
double balancedTextWidth(
  String text,
  TextStyle style, {
  required TextScaler scaler,
  required TextDirection direction,
  required double maxWidth,
  int maxLines = 3,
}) => balancedSpanWidth(
  TextSpan(text: text, style: style),
  scaler: scaler,
  direction: direction,
  maxWidth: maxWidth,
  maxLines: maxLines,
);

/// [balancedTextWidth] — ichida belgi ([WidgetSpan], o'lchami [placeholders]) bo'lgan matn uchun.
double balancedSpanWidth(
  InlineSpan span, {
  required TextScaler scaler,
  required TextDirection direction,
  required double maxWidth,
  List<PlaceholderDimensions>? placeholders,
  int maxLines = 3,
}) {
  if (!maxWidth.isFinite || maxWidth <= 0) return maxWidth;
  final p = TextPainter(text: span, textDirection: direction, textScaler: scaler, textAlign: TextAlign.center);
  if (placeholders != null) p.setPlaceholderDimensions(placeholders);
  int lines(double w) {
    p.layout(maxWidth: w);
    return p.computeLineMetrics().length;
  }

  try {
    final n = lines(maxWidth);
    if (n < 2 || n > maxLines) return maxWidth;
    p.layout();
    var lo = math.min(maxWidth, p.minIntrinsicWidth);
    var hi = maxWidth;
    for (var i = 0; i < 14; i++) {
      final mid = (lo + hi) / 2;
      if (lines(mid) > n) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return math.min(maxWidth, hi.ceilToDouble() + 1);
  } finally {
    p.dispose();
  }
}

/// Markazlangan matn: 2–3 qatorga o'tsa qatorlar teng bo'linadi (oxirgi
/// qatorda bitta so'z qolmaydi); [minScale] < 1 — eng uzun so'z sig'masa
/// shrift shuncha kichrayadi (so'z o'rtasidan bo'linmaydi, [FitText]).
/// Hisob natijasi saqlanadi (panel animatsiyada har kadr qayta quriladi).
class BalancedText extends StatefulWidget {
  const BalancedText(this.text, {super.key, required this.style, this.minScale = 1, this.leading, this.leadingSize});

  final String text;
  final TextStyle style;
  final double minScale;

  /// Matn boshidagi belgi (masalan, ogohlantirish) — birinchi qatorda, [leadingSize] joyda.
  final Widget? leading;
  final Size? leadingSize;

  @override
  State<BalancedText> createState() => _BalancedTextState();
}

class _BalancedTextState extends State<BalancedText> {
  Object? _key;
  ({double scale, double width})? _fit;

  ({double scale, double width}) _compute(TextStyle style, TextScaler scaler, TextDirection direction, double max) {
    final lead = widget.leading == null ? null : widget.leadingSize;
    final key = (widget.text, style, scaler, direction, max, widget.minScale, lead);
    final cached = _fit;
    if (cached != null && key == _key) return cached;
    final k = widget.minScale < 1
        ? FitText.fit(
            widget.text,
            style,
            scaler: scaler,
            direction: direction,
            maxWidth: max,
            minScale: widget.minScale,
          ).scale
        : 1.0;
    final scaled = FitText.scaled(style, k);
    final width = lead == null
        ? balancedTextWidth(widget.text, scaled, scaler: scaler, direction: direction, maxWidth: max)
        : balancedSpanWidth(
            TextSpan(
              style: scaled,
              children: [
                const WidgetSpan(alignment: PlaceholderAlignment.middle, child: SizedBox.shrink()),
                TextSpan(text: widget.text),
              ],
            ),
            placeholders: [PlaceholderDimensions(size: lead, alignment: PlaceholderAlignment.middle)],
            scaler: scaler,
            direction: direction,
            maxWidth: max,
          );
    _key = key;
    return _fit = (scale: k, width: width);
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedWidth) return Text(widget.text, textAlign: TextAlign.center, style: style);
        final fit = _compute(style, scaler, direction, c.maxWidth);
        final scaled = FitText.scaled(style, fit.scale);
        final leading = widget.leading;
        final size = widget.leadingSize;
        return Center(
          heightFactor: 1,
          child: SizedBox(
            width: fit.width,
            child: leading == null || size == null
                ? Text(widget.text, textAlign: TextAlign.center, style: scaled)
                : Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: SizedBox.fromSize(
                            size: size,
                            child: Align(alignment: AlignmentDirectional.centerStart, child: leading),
                          ),
                        ),
                        TextSpan(text: widget.text),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: scaled,
                  ),
          ),
        );
      },
    );
  }
}

/// Sarlavha va izoh (ko'k panelda, o'rtada). Sarlavha 2 qatorgacha, so'z
/// bo'linmaydi (kerak bo'lsa shrift 0,8 gacha kichrayadi); ikki qatorga
/// o'tsa qatorlar teng bo'linadi.
class PinTitleBlock extends StatelessWidget {
  const PinTitleBlock({super.key, required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: BalancedText(keepHyphenated(title), style: PinPanelText.title(context), minScale: 0.8),
          ),
          if (body != null && body!.isNotEmpty) ...[
            const SizedBox(height: 8),
            BalancedText(keepHyphenated(body!), style: PinPanelText.body(context)),
          ],
        ],
      ),
    );
  }
}

/// Kirish animatsiyasi: elementlar navbat bilan paydo bo'ladi (M10/M11).
enum PinSlot { title, status, message, row1, row2, row3, row4, footer }

/// Panel elementlarining navbatli paydo bo'lishi. [progress] null — hammasi joyida.
class PinEntrance extends InheritedWidget {
  const PinEntrance({
    super.key,
    required this.progress,
    required this.delays,
    required this.total,
    required this.item,
    required super.child,
  });

  /// Butun kirish (0..1) — [total] davomida.
  final Animation<double>? progress;

  /// Har element kechikishi.
  final Map<PinSlot, Duration> delays;
  final Duration total;

  /// Bitta element davomiyligi.
  final Duration item;

  /// Sovuq ochilish (M10): +420 ms dan, 40 ms oraliq, 380 ms.
  static Map<PinSlot, Duration> get coldDelays => {
    for (final (i, s) in PinSlot.values.indexed) s: Duration(milliseconds: 420 + 40 * i),
  };

  /// Fondan qaytish (M11).
  static const resumeDelays = {
    PinSlot.title: Duration(milliseconds: 80),
    PinSlot.status: Duration(milliseconds: 120),
    PinSlot.message: Duration(milliseconds: 120),
    PinSlot.row1: Duration(milliseconds: 160),
    PinSlot.row2: Duration(milliseconds: 200),
    PinSlot.row3: Duration(milliseconds: 240),
    PinSlot.row4: Duration(milliseconds: 280),
    PinSlot.footer: Duration(milliseconds: 320),
  };

  static PinEntrance? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PinEntrance>();

  @override
  bool updateShouldNotify(PinEntrance old) =>
      old.progress != progress || old.total != total || old.item != item || old.delays != delays;
}

/// [PinEntrance] bo'yicha paydo bo'luvchi element (12 pt pastdan, shaffoflikdan).
class PinStagger extends StatelessWidget {
  const PinStagger({super.key, required this.slot, required this.child});

  final PinSlot slot;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final e = PinEntrance.maybeOf(context);
    final progress = e?.progress;
    if (e == null || progress == null) return child;
    final total = e.total.inMicroseconds;
    final start = (e.delays[slot] ?? Duration.zero).inMicroseconds / total;
    final end = math.min(1.0, start + e.item.inMicroseconds / total);
    final curve = CurvedAnimation(
      parent: progress,
      curve: Interval(start.clamp(0, 1), end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      child: child,
      builder: (context, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, 12 * (1 - curve.value)), child: child),
      ),
    );
  }
}

/// PIN-kod paneli (qulf ekrani va sozlamadagi PIN-kod sahifasi uchun umumiy):
/// tepada [topBar] (faqat sozlamada) va [banner], belgi joyi, sarlavha,
/// nuqtalar ([status]) va xabar ([message]), klaviatura ([keypad]) va pastda
/// [footer] ("unutdingizmi" havolasi, 48 pt joy doim ajratilgan).
///
/// [view] berilsa (tasdiq, xato, chiqish, "Tayyor") — sarlavha, klaviatura va
/// pastki qism o'rnida (M16: klaviatura pastga tushib so'nadi, ko'rinish
/// ko'tarilib chiqadi): matn belgi ostidan, tugmalar pastda. [viewHidesMark] —
/// ko'rinishning o'z holat belgisi bor (belgi so'nadi, uning joyini egallaydi).
///
/// Bir oqim ichida (sozlamadagi qadamlar) sarlavha bo'lagi uchun [headerReserve]
/// dagi eng baland matn joyi ajratiladi — belgi, nuqtalar va klaviatura joyidan
/// siljimaydi. [banner] (kiruvchi qo'ng'iroq yozuvi) tugmalar o'lchamiga
/// ta'sir qilmaydi: u chiqqanda faqat sarlavha bo'lagi pastga suriladi.
class PinPanel extends StatelessWidget {
  const PinPanel({
    super.key,
    required this.titleText,
    this.bodyText,
    this.headerReserve,
    this.titleBlock,
    required this.status,
    required this.message,
    required this.keypad,
    this.footer,
    this.view,
    this.viewKey,
    this.viewHidesMark = false,
    this.topBar,
    this.banner,
    this.markKey,
    this.markOpacity = 1,
    this.markSeal = 0,
    this.markScale = 1,
    this.contentOpacity = 1,
    this.background = true,
  });

  final String titleText;
  final String? bodyText;

  /// Oqimdagi hamma qadamlarning sarlavha va matni (joy eng balandi bo'yicha);
  /// null — faqat joriysi.
  final List<PinHeaderText>? headerReserve;

  /// Sarlavha bo'lagi (standart — [PinTitleBlock]); qadam almashishi uchun o'raladi.
  final Widget? titleBlock;
  final Widget status;
  final Widget message;
  final Widget Function(PinPanelMetrics m) keypad;
  final Widget? footer;
  final Widget? view;
  final Object? viewKey;
  final bool viewHidesMark;
  final Widget? topBar;
  final Widget? banner;

  /// Belgi joyi kaliti (suzib keluvchi belgi shu joyga tushadi).
  final GlobalKey? markKey;

  /// Belgi suzib kelayotganda joyidagisi yashirin (0).
  final double markOpacity;
  final double markSeal;

  /// Qulf ochilganda belgi bir lahza kattalashadi (M12).
  final double markScale;

  /// Sarlavha, klaviatura va pastki qism shaffofligi (qulf ochilganda so'nadi).
  final double contentOpacity;

  /// false — fon tashqarida chiziladi (qulf qatlami o'zi chizadi).
  final bool background;

  static const topBarHeight = 56.0;

  /// Ko'rinish matni belgi ostidan shuncha pastda boshlanadi.
  static const viewGap = 30.0;

  /// Tepa qator bo'lsa, sarlavha status bar ostiga yopishmaydi — qo'shimcha oraliq kerak emas.
  double get _minTop => topBar == null ? PinPanelMetrics.minTop : 0;

  List<PinHeaderText> get _reserve {
    final r = headerReserve;
    return r == null || r.isEmpty ? [(title: titleText, body: bodyText)] : r;
  }

  @override
  Widget build(BuildContext context) {
    final landscape = PinPanelMetrics.isLandscape(MediaQuery.sizeOf(context));
    final content = SafeArea(
      child: LayoutBuilder(
        builder: (context, safe) {
          final bar = topBar == null ? 0.0 : topBarHeight;
          // Tik holatda tugmalar [banner] siz hisoblanadi — u chiqqanda
          // klaviatura joyidan siljimaydi (barmoq adashmaydi).
          final full = landscape
              ? null
              : metricsFor(context, Size(safe.maxWidth, safe.maxHeight - bar), landscape: false);
          return Column(
            children: [
              if (topBar != null) SizedBox(height: topBarHeight, child: topBar),
              ?banner,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    if (full == null) {
                      return _landscape(context, metricsFor(context, Size(c.maxWidth, c.maxHeight), landscape: true));
                    }
                    return _portrait(context, full, c.maxHeight);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
    return background ? LockPanelBackground(child: content) : content;
  }

  /// [region] — sarlavha, klaviatura va pastki qism uchun joy (tepa qatordan keyin).
  PinPanelMetrics metricsFor(BuildContext context, Size region, {required bool landscape}) {
    if (landscape) {
      final k = ((region.height - 24) / 4.6).clamp(PinPanelMetrics.minKey, PinPanelMetrics.maxKey);
      final width = math.min(region.width, PinPanelMetrics.maxContentWidth * 2) / 2 - PinPanelMetrics.sidePadding;
      return PinPanelMetrics(
        k: k,
        gv: 0.2 * k,
        gh: (0.4 * k).clamp(16, 32),
        gap: 0,
        titleGap: 16,
        messageGap: 8,
        showMark: MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical >= 420,
        landscape: true,
        contentWidth: math.max(120, width),
      );
    }
    return PinPanelMetrics.compute(
      size: region,
      padding: EdgeInsets.zero,
      topBar: 0,
      banner: 0,
      minTop: _minTop,
      headerFor: (tg, mg, w) => PinPanelText.headerHeight(
        context,
        title: titleText,
        body: bodyText,
        titleGap: tg,
        messageGap: mg,
        width: w,
        reserve: _reserve,
      ),
    );
  }

  Widget _mark(BuildContext context, PinPanelMetrics m) {
    final h = m.landscape ? PinPanelMetrics.markLandscape : PinPanelMetrics.markHeight;
    final hidden = view != null && viewHidesMark;
    return SizedBox(
      key: markKey,
      width: h * LockMark.aspect,
      height: h,
      // Ko'rinishning o'z belgisi bor — panel belgisi so'nadi (ikki katta belgi raqobat qilmasin).
      child: AnimatedOpacity(
        opacity: hidden ? 0 : 1,
        duration: lockDur(context, const Duration(milliseconds: 200)),
        curve: Curves.easeOutCubic,
        child: Opacity(
          opacity: markOpacity.clamp(0, 1),
          child: Transform.scale(
            scale: markScale,
            child: LockMark(height: h, seal: markSeal),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, PinPanelMetrics m, double reserved) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      PinStagger(
        slot: PinSlot.title,
        // Oqimdagi eng baland sarlavha joyi: matn pastga (nuqtalarga) tekislanadi.
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: reserved),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: titleBlock ?? PinTitleBlock(title: titleText, body: bodyText),
          ),
        ),
      ),
      SizedBox(height: m.titleGap),
      PinStagger(
        slot: PinSlot.status,
        child: RepaintBoundary(
          child: SizedBox(
            height: PinPanelMetrics.statusHeight,
            child: Center(child: status),
          ),
        ),
      ),
      SizedBox(height: m.messageGap),
      PinStagger(
        slot: PinSlot.message,
        child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: message),
      ),
    ],
  );

  /// Pastki havola joyi (48 pt doim): havola yo'qolsa yoki paydo bo'lsa — so'nadi (200 ms).
  Widget _footerSlot(BuildContext context) => SizedBox(
    height: PinPanelMetrics.footerHeight,
    child: AnimatedSwitcher(
      duration: lockDur(context, const Duration(milliseconds: 200)),
      child: footer == null
          ? const SizedBox.shrink(key: ValueKey('none'))
          : KeyedSubtree(
              key: const ValueKey('footer'),
              child: PinStagger(
                slot: PinSlot.footer,
                child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Center(child: footer)),
              ),
            ),
    ),
  );

  Widget _portrait(BuildContext context, PinPanelMetrics m, double regionHeight) {
    final markBlock = m.showMark ? PinPanelMetrics.markHeight + PinPanelMetrics.markGap : 0.0;
    final reserved = PinPanelText.reservedTitleHeight(context, _reserve, width: m.contentWidth);
    final hh = PinPanelText.headerHeight(
      context,
      title: titleText,
      body: bodyText,
      titleGap: m.titleGap,
      messageGap: m.messageGap,
      width: m.contentWidth,
      reserve: _reserve,
    );
    final avail = regionHeight - PinPanelMetrics.footerHeight - PinPanelMetrics.bottomPadding;
    final above = math.max(0.0, avail - m.gap - m.keypadHeight);
    final top = math.max(_minTop, (above - markBlock - hh) / 2);
    final keypadArea = Column(
      children: [
        SizedBox(height: top + markBlock),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(width: m.contentWidth, child: _header(context, m, reserved)),
            ),
          ),
        ),
        SizedBox(height: m.gap),
        RepaintBoundary(child: keypad(m)),
        _footerSlot(context),
        const SizedBox(height: PinPanelMetrics.bottomPadding),
      ],
    );
    // Ko'rinish: matn belgi ostidan (yoki belgi o'rnidan), tugmalar pastda.
    final viewTop = viewHidesMark || !m.showMark ? top : top + PinPanelMetrics.markHeight + viewGap;
    final viewArea = Column(
      children: [
        SizedBox(height: viewTop),
        Expanded(child: view ?? const SizedBox.shrink()),
        const SizedBox(height: PinPanelMetrics.bottomPadding),
      ],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PinPanelMetrics.maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PinPanelMetrics.sidePadding),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: contentOpacity.clamp(0, 1),
                  child: PinViewSwitcher(
                    viewKey: view == null ? const ValueKey('keypad') : ValueKey(viewKey ?? 'view'),
                    child: view == null ? keypadArea : viewArea,
                  ),
                ),
              ),
              if (m.showMark)
                Positioned(
                  top: top,
                  left: 0,
                  right: 0,
                  child: Center(child: _mark(context, m)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _landscape(BuildContext context, PinPanelMetrics m) {
    final reserved = PinPanelText.reservedTitleHeight(context, _reserve, width: m.contentWidth);
    final left = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (m.showMark) ...[_mark(context, m), const SizedBox(height: 16)],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: m.contentWidth, child: _header(context, m, reserved)),
          ),
        ),
        _footerSlot(context),
      ],
    );
    final keypadArea = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: left),
        ),
        const SizedBox(width: 32),
        Center(child: RepaintBoundary(child: keypad(m))),
        const SizedBox(width: 24),
      ],
    );
    final viewArea = Row(
      children: [
        if (m.showMark && !viewHidesMark) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(child: _mark(context, m)),
          ),
        ],
        Expanded(child: view ?? const SizedBox.shrink()),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: PinPanelMetrics.bottomPadding),
      child: Opacity(
        opacity: contentOpacity.clamp(0, 1),
        child: PinViewSwitcher(
          viewKey: view == null ? const ValueKey('keypad') : ValueKey(viewKey ?? 'view'),
          child: view == null ? keypadArea : viewArea,
        ),
      ),
    );
  }
}

/// Klaviatura ⇄ ichki ko'rinish (M16): ketayotgani 24 pt pastga tushib
/// so'nadi (220 ms), kelayotgani 80 ms dan keyin 16 pt pastdan ko'tariladi (300 ms).
class PinViewSwitcher extends StatelessWidget {
  const PinViewSwitcher({super.key, required this.viewKey, required this.child});

  final Key viewKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = lockReduceMotion(context);
    final inDur = LockMotion.forgotIn + const Duration(milliseconds: 80);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : inDur,
      reverseDuration: reduce ? Duration.zero : LockMotion.forgotOut,
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final leaving = animation.status == AnimationStatus.reverse || animation.status == AnimationStatus.dismissed;
          if (leaving) {
            final v = Curves.easeInCubic.transform(animation.value);
            return IgnorePointer(
              child: Opacity(
                opacity: v,
                child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: child),
              ),
            );
          }
          final v = const Interval(80 / 380, 1, curve: Curves.easeOutCubic).transform(animation.value);
          return Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child),
          );
        },
      ),
      child: KeyedSubtree(key: viewKey, child: child),
    );
  }
}

/// Xabar qatori (M8): birinchi qator qalin, ikkinchisi (ogohlantirish) 86 %;
/// [strongLine2] — oxirgi urinishlar: ogohlantirish ham qalin, oq va belgi bilan.
/// Jonli hudud — ekran o'quvchi o'qiydi.
class PinMessageLine extends StatelessWidget {
  const PinMessageLine({super.key, this.line1, this.line2, this.verifying, this.strongLine2 = false});

  final String? line1;
  final String? line2;

  /// Faqat ekran o'quvchi uchun ("Tekshirilmoqda").
  final String? verifying;

  /// Ikkinchi qator (hisobdan chiqish ogohlantirishi) urg'uli.
  final bool strongLine2;

  @override
  Widget build(BuildContext context) {
    final reduce = lockReduceMotion(context);
    final key = '${line1 ?? ''}|${line2 ?? ''}|$strongLine2';
    final content = line1 == null && line2 == null
        ? const SizedBox(width: double.infinity)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (line1 != null) BalancedText(keepHyphenated(line1!), style: PinPanelText.messageStrong(context)),
              if (line2 != null) _line2(context, line2!),
            ],
          );
    return Semantics(
      liveRegion: true,
      label: verifying,
      child: AnimatedSwitcher(
        duration: reduce ? Duration.zero : LockMotion.messageIn,
        reverseDuration: reduce ? Duration.zero : LockMotion.messageOut,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: AnimatedBuilder(
            animation: a,
            child: child,
            builder: (context, child) => Transform.translate(offset: Offset(0, 4 * (1 - a.value)), child: child),
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(key),
          child: SizedBox(width: double.infinity, child: content),
        ),
      ),
    );
  }

  Widget _line2(BuildContext context, String text) {
    if (!strongLine2) return BalancedText(keepHyphenated(text), style: PinPanelText.message(context));
    final style = PinPanelText.messageStrong(context);
    final size = (style.fontSize ?? 14) * 1.15;
    return BalancedText(
      keepHyphenated(text),
      style: style,
      leading: Icon(AppIcons.warning, size: size, color: style.color),
      leadingSize: Size(size + 6, size),
    );
  }
}
