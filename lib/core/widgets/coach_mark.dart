import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../utils/reduce_motion.dart';
import 'fit_text.dart';
import 'hand_drawn_arrow.dart';

/// Ko'rsatkich natijasi: keyingi qadam, oldingi qadam yoki tanishtiruvni to'xtatish.
enum CoachMarkResult { next, back, skip }

/// Ko'rsatkichdagi yo'ldosh (masalan, nishonni qo'li bilan ko'rsatib turgan
/// robot): matnning chap tomonida turadi, strelka uning [tip] idan chiziladi.
abstract class CoachCompanion {
  const CoachCompanion();

  /// Egallaydigan joy.
  Size get size;

  /// [aim] — nishon nuqtasi (yo'ldosh qutisiga nisbatan): yo'ldosh unga qaraydi
  /// va ko'rsatadi. [appear] — kirish animatsiyasi 0→1.
  Widget build(BuildContext context, {required Offset aim, required double appear});

  /// Strelka boshlanadigan nuqta (masalan, barmoq uchi) — qutiga nisbatan.
  Offset tip(Offset aim);

  /// Strelka [tip] dan qaysi tomonga chiqadi (birlik vektor); null — tepaga.
  Offset? leave(Offset aim) => null;
}

/// Ko'rsatkich (coach mark; foydalanuvchi namunasi 2026-11-17 — avval oyna,
/// keyin "shu yerda" ko'rsatkichi):
/// - ekran xiralashadi, [target] (ekran koordinatalarida) atrofidagi "teshik"
///   kattadan nishonga torayib boradi va keyin bir maromda "nafas oladi";
/// - ostida [companion] (masalan, qo'li bilan nishonni ko'rsatib turgan robot)
///   va [text]; uning barmog'idan nishonga qo'lda chizilgandek strelka
///   **chiziladi** (rasm emas);
/// - pastda [action] (oq tugma), [step]/[steps] nuqtalari, ixtiyoriy [back]
///   ("Orqaga") va [skip]. "Orqaga" qo'shimcha qator olmaydi — matn joyi
///   qisqarmasin: [skip] yonida (ikkalasi bir qatorga sig'sa) yoki, [skip]
///   yo'q bo'lsa, uning o'rnida; [backButton] false bo'lsa (yoki sig'masa) —
///   tugma yo'q, oldingi qadamga faqat surib o'tiladi.
///
/// Matn va tugmalar bitta ustunda joylashadi (bir-birini to'smaydi): joy
/// kam bo'lsa matn shrifti kichrayadi, yo'ldosh sig'masa — ko'rsatilmaydi.
/// Nishon ekranning pastki qismida bo'lsa (yoki ostida joy yetmasa), matn
/// uning ustiga joylashadi (strelka pastga, yo'ldoshsiz). [bottomInset] —
/// ekran pastidagi band joy (iOS 26+ tizim menyusi xira qatlam ostida ham
/// ko'rinadi): tugmalar undan yuqorida. Ekranning qolgan qismi bosilmaydi;
/// tizim "orqaga"si (Android tugmasi yoki ekran chetidan surish) — "Orqaga"
/// kabi: [back] berilgan bo'lsa [CoachMarkResult.back], birinchi qadamda —
/// [CoachMarkResult.skip]. Teshik [CoachMarkView.breaths]
/// marta "nafas oladi", yo'ldosh robot ~5 s dan keyin tinchlanadi — so'ng
/// ko'rsatkich tinch turadi, kadr so'ralmaydi (2026-11-21, unumdorlik).
///
/// Barmoq bilan yonga surish (2026-11-21, egasi: "qo'l bilan surib orqaga
/// qaytara oladigan"): o'ngga — oldingi qadam ([CoachMarkResult.back],
/// [back] berilgan bo'lsa), chapga — keyingisi ([CoachMarkResult.next],
/// oxirgi qadamdan tashqari). Surilayotganda matn, tugmalar va robot barmoqqa
/// ergashadi; yo'q tomonga — "rezina" (biroz ergashib, joyiga qaytadi);
/// qo'yib yuborishda barmoq ortga qaytayotgan bo'lsa — qadam almashmaydi.
/// "Harakatni kamaytirish"da (iOS va Android) hammasi darhol, nafas,
/// titrash va ergashishsiz.
Future<CoachMarkResult> showCoachMark(
  BuildContext context, {
  required Rect target,
  required String text,
  required String action,
  String? skip,
  String? back,
  bool backButton = true,
  double? secondaryScale,
  int step = 0,
  int steps = 1,
  CoachCompanion? companion,
  double radius = 20,
  double bottomInset = 0,
}) async {
  final reduce = reduceMotionOf(context);
  final result = await showGeneralDialog<CoachMarkResult>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 240),
    pageBuilder: (_, _, _) => CoachMarkView(
      target: target,
      text: text,
      action: action,
      skip: skip,
      back: back,
      backButton: backButton,
      secondaryScale: secondaryScale,
      step: step,
      steps: steps,
      companion: companion,
      radius: radius,
      bottomInset: bottomInset,
    ),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      // Kirish o'zining animatsiyasi bilan; chiqishda butun qatlam so'nadi.
      opacity: animation.status == AnimationStatus.reverse ? animation : const AlwaysStoppedAnimation(1),
      child: child,
    ),
  );
  return result ?? CoachMarkResult.skip;
}

/// Ko'rsatkich bo'laklarining o'lchamlari (joriy tema va matn kattaligi bilan
/// o'lchanadi): ko'rsatkichning o'zi ham, sahifani nishonga surish ham
/// ([roomBelow]) shundan foydalanadi — ikkalasi bir xil hisoblaydi.
class CoachMarkMetrics {
  CoachMarkMetrics._({
    required this.media,
    required this.left,
    required this.right,
    required this.bottom,
    required this.controls,
    required this.split,
    required this.showBack,
    required this.secondaryScale,
    required this.measure,
  });

  /// [context] — tema va yo'nalish; [media] — butun ekran (ildiz navigator)
  /// o'lchami, chetlari va matn kattaligi.
  factory CoachMarkMetrics.of(
    BuildContext context, {
    required MediaQueryData media,
    required String text,
    required String action,
    String? skip,
    String? back,
    bool backButton = true,
    double? secondaryScale,
    int steps = 1,
    double bottomInset = 0,
  }) {
    final theme = Theme.of(context);
    final direction = Directionality.of(context);
    final size = media.size;
    final pad = media.padding;
    final scaler = media.textScaler;
    final side = math.max(0.0, (size.width - CoachMarkView.maxContentWidth) / 2);
    final left = math.max(pad.left + CoachMarkView.side, side);
    final right = math.max(pad.right + CoachMarkView.side, side);
    final width = math.max(0.0, size.width - left - right);
    final row = _Row(context, width: width, scaler: scaler);

    // Nuqtalar, oq tugma va uning ostidagi qator ("Keyin ko'raman" va/yoki "Orqaga") — bo'yi yozuviga qarab o'sadi.
    var controls = steps > 1 ? CoachMarkView.dotsHeight : 0.0;
    controls += math.max(CoachMarkView.actionHeight, row.height(action, CoachMarkView.actionStyle(theme), width - 32));
    // "Orqaga" qo'shimcha qator olmaydi: "Keyin ko'raman" yonida (ikkalasi bir qatorga sig'sa) yoki — u yo'q
    // bo'lsa (oxirgi qadam) — uning o'rnida. Aks holda tugma yo'q: oldingi qadamga — o'ngga surish.
    final wanted = back != null && backButton;
    final beside = wanted && skip != null ? row.beside(back, skip) : null;
    final alone = wanted && skip == null && row.fits(back, row.full, back: true);
    // Tanishtiruv bitta koeffitsient bersa ([secondaryScale]) — hamma qadamda shu: yozuvlar o'lchami qadamdan qadamga
    // sakramaydi (yonma-yon kichraygan "Orqaga" oxirgi qadamda yolg'iz qolganda ham, "Keyin ko'raman" — birinchisida).
    final scale = secondaryScale ?? beside ?? 1.0;
    if (beside != null) {
      controls += math.max(row.secondary(back!, row.half, scale, back: true), row.secondary(skip!, row.half, scale));
    } else if (skip != null) {
      controls += row.secondary(skip, row.full, scale);
    } else if (alone) {
      controls += row.secondary(back, row.full, scale, back: true);
    }
    row.dispose();
    final textStyle = CoachMarkView.textStyle(theme, text);
    return CoachMarkMetrics._(
      media: media,
      left: left,
      right: right,
      bottom: [pad.bottom, media.viewInsets.bottom, bottomInset].reduce(math.max) + CoachMarkView.bottomGap,
      controls: controls,
      split: beside != null,
      showBack: beside != null || alone,
      secondaryScale: scale,
      measure: (w) => FitText.fit(text, textStyle, scaler: scaler, direction: direction, maxWidth: w).height,
    );
  }

  /// "Orqaga" [skip] ("Keyin ko'raman") yonida bir qatorga sig'adimi (kerak bo'lsa
  /// ikkalasining shrifti [CoachMarkView.secondaryMinScale] gacha kichrayib) —
  /// tanishtiruv buni bir marta so'raydi: sig'masa (tor ekran va katta matn)
  /// "Orqaga" hech bir qadamda chizilmaydi (oxirgisida ham), faqat surish.
  static bool backFitsBeside(
    BuildContext context, {
    required MediaQueryData media,
    required String back,
    required String skip,
  }) => besideScale(context, media: media, back: back, skip: skip) != null;

  /// "Orqaga" va [skip] yonma-yon sig'adigan shrift koeffitsienti
  /// ([CoachMarkView.secondaryMinScale]..1); sig'masa — null. Tanishtiruv uni
  /// hamma qadamga beradi ([showCoachMark] `secondaryScale`) — yozuvlar
  /// o'lchami bir xil.
  static double? besideScale(
    BuildContext context, {
    required MediaQueryData media,
    required String back,
    required String skip,
  }) {
    final size = media.size;
    final pad = media.padding;
    final side = math.max(0.0, (size.width - CoachMarkView.maxContentWidth) / 2);
    final left = math.max(pad.left + CoachMarkView.side, side);
    final right = math.max(pad.right + CoachMarkView.side, side);
    final row = _Row(context, width: math.max(0.0, size.width - left - right), scaler: media.textScaler);
    final k = row.beside(back, skip);
    row.dispose();
    return k;
  }

  final MediaQueryData media;

  /// Matn va tugmalar ustunining chap va o'ng chetlari (ekran chetidan).
  final double left;
  final double right;

  /// Tugmalar tagidan ekran pastigacha (chet, klaviatura yoki menyu va oraliq).
  final double bottom;

  /// Nuqtalar va tugmalar bo'yi.
  final double controls;

  /// "Orqaga" va "Keyin ko'raman" bir qatorda (yonma-yon).
  final bool split;

  /// "Orqaga" tugmasi chiziladi (yonma-yon yoki, oxirgi qadamda, yolg'iz).
  final bool showBack;

  /// "Orqaga" va "Keyin ko'raman" yozuvlarining shrift koeffitsienti: berilgani
  /// (tanishtiruv — hamma qadamda bir xil), bo'lmasa yonma-yon turganda
  /// ([CoachMarkView.secondaryMinScale]..1), aks holda 1.
  final double secondaryScale;

  /// Matn bo'yini o'lchaydi (eni bo'yicha).
  final double Function(double width) measure;

  double get width => math.max(0, media.size.width - left - right);

  /// Matnning to'liq shriftdagi bo'yi (eng uzun so'z sig'adigan qilib) [w] enida.
  double textHeight(double w) => measure(w);

  /// Yo'ldosh va uning o'ng tomonidagi matn bloki bo'yi.
  double companionBlock(Size c) =>
      math.max(c.height, c.height * CoachMarkView.textDrop + textHeight(width - c.width - CoachMarkView.companionGap));

  /// Nishon ostidagi blok (yo'ldosh sig'sa u bilan, bo'lmasa matnning o'zi).
  double blockBelow(CoachCompanion? companion) =>
      companion == null ? textHeight(width) : companionBlock(companion.size);

  /// Teshik tagidan ekran pastigacha kerak bo'lgan joy: strelka, blok, oraliq,
  /// tugmalar va pastdagi chet.
  double roomBelow(CoachCompanion? companion) =>
      CoachMarkView.arrowRoom + blockBelow(companion) + CoachMarkView.gap + controls + bottom;
}

/// Oq tugma ostidagi qator ("Keyin ko'raman", "Orqaga") o'lchovlari ([width] —
/// matn va tugmalar ustunining eni).
class _Row {
  _Row(BuildContext context, {required this.width, required this.scaler})
    : _style = CoachMarkView.secondaryStyle(Theme.of(context)),
      _painter = TextPainter(textDirection: Directionality.of(context), textScaler: scaler);

  final double width;
  final TextScaler scaler;
  final TextStyle _style;
  final TextPainter _painter;

  /// Yozuv uchun en: qatorda yolg'iz ([full]) yoki yonma-yon ([half]) — tugmaning ichki chetlarisiz.
  double get full => width - 2 * CoachMarkView.secondaryPadH;
  double get half => (width - CoachMarkView.secondaryGap) / 2 - 2 * CoachMarkView.secondaryPadH;

  /// [s] ning [style] dagi bo'yi [inner] enida.
  double height(String s, TextStyle? style, double inner) {
    _painter
      ..text = TextSpan(text: s, style: style)
      ..layout(maxWidth: math.max(0, inner));
    return _painter.height;
  }

  /// Bir qatordagi eni [k] koeffitsientda ("Orqaga" — belgisi bilan).
  double _line(String s, double k, {bool back = false}) {
    _painter
      ..text = TextSpan(text: s, style: FitText.scaled(_style, k))
      ..layout();
    return _painter.width + (back ? CoachMarkView.backIconRoom(scaler, k) : 0);
  }

  /// [s] [inner] enida bir qatorga sig'adimi.
  bool fits(String s, double inner, {bool back = false}) => _line(s, 1, back: back) <= inner;

  /// "Orqaga" va "Keyin ko'raman" yonma-yon (har biri o'z yarmida, bir qatorda)
  /// sig'adigan shrift koeffitsienti — 1 dan [CoachMarkView.secondaryMinScale]
  /// gacha; sig'masa — null. Harflar orasi chiziqli kichraymaydi — qayta o'lchanadi.
  double? beside(String back, String skip) {
    double widest(double k) => math.max(_line(back, k, back: true), _line(skip, k));
    var k = 1.0;
    for (var pass = 0; pass < 4; pass++) {
      final w = widest(k);
      if (w <= half) return k;
      if (k <= CoachMarkView.secondaryMinScale) return null;
      k = math.max(CoachMarkView.secondaryMinScale, k * half / w * 0.99);
    }
    return widest(k) <= half ? k : null;
  }

  /// Tugma bo'yi [k] koeffitsientda: kamida 48 pt (tegish maydoni), yozuvi ichki chetlari bilan.
  double secondary(String s, double inner, double k, {bool back = false}) => math.max(
    CoachMarkView.skipHeight,
    height(s, FitText.scaled(_style, k), inner - (back ? CoachMarkView.backIconRoom(scaler, k) : 0)) +
        2 * CoachMarkView.secondaryPadV,
  );

  void dispose() => _painter.dispose();
}

/// Ko'rsatkichning o'zi ([showCoachMark] ichida; testlar va ko'rinish uchun ochiq).
class CoachMarkView extends StatefulWidget {
  const CoachMarkView({
    super.key,
    required this.target,
    required this.text,
    required this.action,
    this.skip,
    this.back,
    this.backButton = true,
    this.secondaryScale,
    this.step = 0,
    this.steps = 1,
    this.companion,
    this.radius = 20,
    this.bottomInset = 0,
  });

  final Rect target;
  final String text;
  final String action;
  final String? skip;

  /// "Orqaga" tugmasi yozuvi (2-qadamdan): bosilsa yoki ko'rsatkich o'ngga
  /// surilsa — [CoachMarkResult.back]; null — oldingi qadam yo'q.
  final String? back;

  /// false — "Orqaga" tugmasi chizilmaydi (tor ekran va katta matn: matn joyi
  /// qisqarmasin), oldingi qadamga faqat o'ngga surib o'tiladi.
  final bool backButton;

  /// "Orqaga" va "Keyin ko'raman" yozuvlarining shrift koeffitsienti — hamma
  /// qadamda bir xil ([CoachMarkMetrics.besideScale]); null — o'zi hisoblaydi.
  final double? secondaryScale;
  final int step;
  final int steps;
  final CoachCompanion? companion;
  final double radius;

  /// Ekran pastidagi band joy (masalan, iOS 26+ tizim menyusi) — tugmalar undan yuqorida.
  final double bottomInset;

  /// Strelka uchun nishon ostida (yoki ustida) qoldiriladigan joy.
  static const arrowRoom = 86.0;

  /// Ekran chetidan oraliq va ustunning eng katta eni (planshet, yotiq ekran).
  static const side = 20.0;
  static const maxContentWidth = 520.0;

  /// Matn va tugmalar orasi, tugmalar tagidagi oraliq.
  static const gap = 16.0;
  static const bottomGap = 12.0;

  /// Nuqtalar (7 + 14), oq tugma va "Orqaga" / "Keyin ko'raman" tugmasining
  /// eng kichik bo'yi (tegish maydoni — 48 pt).
  static const dotsHeight = 21.0;
  static const actionHeight = 54.0;
  static const skipHeight = 48.0;

  /// "Orqaga" va "Keyin ko'raman" tugmalari: ichki chetlari, yonma-yon
  /// turganda orasi, "Orqaga" belgisi va undan keyingi oraliq.
  static const secondaryPadH = 8.0;
  static const secondaryPadV = 8.0;
  static const secondaryGap = 8.0;
  static const backIcon = 18.0;
  static const backIconGap = 4.0;

  /// Yonma-yon sig'ishi uchun ikkala yozuv shrifti shungacha kichrayishi mumkin.
  static const secondaryMinScale = 0.85;

  /// "Orqaga" belgisi egallaydigan en (matn bilan birga kattalashadi; [k] — yozuv koeffitsienti).
  static double backIconRoom(TextScaler scaler, [double k = 1]) => scaler.scale(backIcon) * k + backIconGap;

  /// Surish: shuncha (pt) surilsa yoki shu tezlikda (pt/s, kamida
  /// [swipeFlick] pt) "otilsa" — qadam almashadi; yo'nalish yotiqroq bo'lishi
  /// kerak — yotiq siljish tik siljishdan kamida [swipeSlant] marta katta (tik
  /// surish va oddiy bosish qadamni almashtirmaydi). Qo'yib yuborishdan oldin
  /// barmoq eng uzoq nuqtasidan kamida [swipeReturn] pt ortga qaytgan bo'lsa
  /// (yoki ortga "otilsa") — almashmaydi: fikridan qaytdi.
  static const swipeDistance = 72.0;
  static const swipeVelocity = 650.0;
  static const swipeFlick = 24.0;
  static const swipeSlant = 1.4;
  static const swipeReturn = 24.0;

  /// Shundan kam yonga siljish (barmoq titrashi, bosish) ko'rsatkichni qimirlatmaydi.
  static const swipeSlop = 18.0;

  /// Yo'q tomonga surilganda matn ko'pi bilan shuncha ergashadi ("rezina").
  static const rubber = 24.0;

  /// Yo'ldosh bilan: matn yo'ldosh bo'yining shu qismidan pastroqdan boshlanadi
  /// (strelka uni kesib o'tmasin); matn yo'ldoshdan shuncha o'ngda.
  static const textDrop = 0.4;
  static const companionGap = 10.0;

  /// Ko'rsatkich matni.
  static TextStyle textStyle(ThemeData theme, [String text = '']) =>
      (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
        color: theme.colorScheme.onPrimary,
        fontSize: text.length > longText ? 17 : 20,
        fontWeight: text.length > longText ? FontWeight.w600 : FontWeight.w700,
        height: text.length > longText ? 1.32 : 1.28,
      );

  /// Shundan uzun matn (2026-11-20: tanishtiruvdagi hujjat matnlari — to'liq
  /// gaplar) biroz kichikroq va yengilroq shriftda: yo'ldosh (robot) yonida
  /// sig'adi va qalin xatboshi og'ir ko'rinmaydi.
  static const longText = 120;

  /// Teshik atrofidagi "nafas" halqasining bir nafasi va necha marta
  /// (cheksiz emas: oxirgisidan keyin halqa ko'rinmaydi, kadr so'ralmaydi).
  static const breath = Duration(milliseconds: 1900);
  static const breaths = 3;

  /// Oq tugma yozuvi.
  static TextStyle? actionStyle(ThemeData theme) =>
      theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 17);

  /// "Orqaga" va "Keyin ko'raman" yozuvi.
  static TextStyle secondaryStyle(ThemeData theme) => theme.textTheme.labelLarge ?? const TextStyle(fontSize: 14);

  @override
  State<CoachMarkView> createState() => _CoachMarkViewState();
}

class _CoachMarkViewState extends State<CoachMarkView> with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  /// Hamma nafaslar birga (0 → 1 = [CoachMarkView.breaths] ta nafas).
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: CoachMarkView.breath * CoachMarkView.breaths,
  );

  /// Matn, tugmalar va robotning yonga siljishi (pt; barmoqqa ergashadi).
  late final AnimationController _drag = AnimationController.unbounded(vsync: this);
  bool _started = false;
  bool _reduce = false;

  /// Barmoq tekkan joy (ekranda) va ko'rsatkich ergashadigan boshlang'ich
  /// nuqta (x; barmoq yonga [CoachMarkView.swipeSlop] dan ko'p siljigach);
  /// null — surilmayapti / hali ergashmayapti.
  Offset? _down;
  double? _from;

  /// Barmoq tekkan joydan o'ngga va chapga eng uzoq siljishi (pt) — ortga qaytganini bilish uchun.
  double _farRight = 0;
  double _farLeft = 0;

  /// Natija berildi (tugma, surish yoki tizim "orqaga"si): boshqa bosish, surish va "orqaga" qabul qilinmaydi.
  bool _closing = false;

  /// Ko'rsatkichning o'z yo'li (ildiz navigatorda): kechiktirilgan yopilish faqat shu yo'lni yopadi.
  ModalRoute<Object?>? _route;

  bool get _canBack => widget.back != null;
  bool get _canNext => widget.step < widget.steps - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_started) return;
    _started = true;
    _reduce = reduceMotionOf(context);
    if (_reduce) {
      _in.value = 1;
    } else {
      HapticFeedback.selectionClick();
      _in.forward();
      _breath.forward();
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _breath.dispose();
    _drag.dispose();
    super.dispose();
  }

  /// [_in] ning [a]..[b] oralig'i 0→1 ga (egri chiziq bilan).
  double _span(double a, double b, [Curve curve = Curves.linear]) => _spanOf(_in.value, a, b, curve);

  static double _spanOf(double v, double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  /// Natija bir marta: tugma, surish yoki tizim "orqaga"si. Surilgan bo'lsa
  /// matn o'sha tomonga ketib so'nadi, keyin yopiladi ("Harakatni
  /// kamaytirish"da — darhol).
  ///
  /// Yopilish faqat shu ko'rsatkichning yo'lini yopadi: u hali eng ustida
  /// bo'lsa — natija bilan; shu orada ustiga boshqa yo'l ochilgan bo'lsa
  /// (masalan, qo'ng'iroq ekrani) — jim olib tashlanadi (natija yo'q —
  /// tanishtiruv to'xtaydi), o'sha yo'l va ostidagi sahifa tegilmaydi; allaqachon
  /// yopilgan bo'lsa — hech narsa (aks holda `pop` boshqa yo'lni, masalan,
  /// sahifaning o'zini yopib yuborardi).
  void _close(CoachMarkResult r, {double away = 0}) {
    if (_closing) return;
    _closing = true;
    HapticFeedback.lightImpact();
    void pop() {
      final route = _route;
      if (!mounted || route == null || !route.isActive) return;
      final navigator = Navigator.of(context);
      if (route.isCurrent) {
        navigator.pop(r);
      } else {
        navigator.removeRoute(route);
      }
    }

    if (away == 0 || _reduce) {
      _drag.stop();
      pop();
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    _drag
        .animateTo(away.sign * width, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic)
        .whenCompleteOrCancel(pop);
  }

  /// Yo'q tomonga: barmoqqa biroz ergashadi, [CoachMarkView.rubber] dan oshmaydi.
  static double _rubber(double dx) =>
      dx.sign * CoachMarkView.rubber * (1 - math.exp(-dx.abs() / (2 * CoachMarkView.rubber)));

  void _onDown(DragDownDetails d) {
    if (_closing) return;
    _down = d.globalPosition;
    _farRight = _farLeft = 0;
  }

  void _onStart(DragStartDetails d) {
    if (_closing) return;
    _down ??= d.globalPosition;
    _from = null;
  }

  void _onUpdate(DragUpdateDetails d) {
    final down = _down;
    if (down == null || _closing) return;
    final moved = d.globalPosition - down;
    _farRight = math.max(_farRight, moved.dx);
    _farLeft = math.max(_farLeft, -moved.dx);
    if (_reduce) return;
    var from = _from;
    if (from == null) {
      // Barmoq titrashi yoki tik surish ko'rsatkichni qimirlatmaydi: yonga yetarli siljigach
      // ergashadi — o'sha chegaradan boshlab (sakrashsiz).
      if (moved.dx.abs() < CoachMarkView.swipeSlop || moved.dx.abs() < moved.dy.abs()) return;
      _drag.stop();
      from = _from = down.dx + moved.dx.sign * CoachMarkView.swipeSlop - _drag.value;
    }
    final dx = d.globalPosition.dx - from;
    final open = dx > 0 ? _canBack : _canNext;
    _drag.value = open ? dx : _rubber(dx);
  }

  void _onEnd(DragEndDetails d) {
    final down = _down;
    _down = null;
    _from = null;
    if (down == null || _closing) return;
    final moved = d.globalPosition - down;
    final dx = moved.dx;
    final vx = d.primaryVelocity ?? d.velocity.pixelsPerSecond.dx;
    final sideways = dx.abs() >= moved.dy.abs() * CoachMarkView.swipeSlant;
    final far = dx.abs() >= CoachMarkView.swipeDistance;
    final flick = vx.abs() >= CoachMarkView.swipeVelocity && dx.abs() >= CoachMarkView.swipeFlick && vx.sign == dx.sign;
    // Surib borib, qo'yib yuborishdan oldin ortga qaytargan (yoki ortga otgan) barmoq — fikridan qaytdi.
    final returned = (dx > 0 ? _farRight : _farLeft) - dx.abs();
    final reversing =
        returned >= CoachMarkView.swipeReturn || (vx.sign == -dx.sign && vx.abs() >= CoachMarkView.swipeVelocity);
    final result = dx > 0
        ? (_canBack ? CoachMarkResult.back : null)
        : (dx < 0 && _canNext ? CoachMarkResult.next : null);
    if (result != null && sideways && !reversing && (far || flick)) {
      _close(result, away: dx);
    } else {
      _settle();
    }
  }

  void _onCancel() {
    _down = null;
    _from = null;
    if (!_closing) _settle();
  }

  /// Qo'yib yuborildi, lekin qadam almashmaydi — joyiga silliq qaytadi.
  void _settle() {
    if (_drag.value == 0) return;
    if (_reduce) {
      _drag.value = 0;
    } else {
      _drag.animateTo(0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    }
  }

  /// [child] [a]..[b] oralig'ida pastdan chiqib keladi (o'zi qayta qurilmaydi).
  Widget _appear(double a, double b, double rise, Widget child) => AnimatedBuilder(
    animation: _in,
    child: child,
    builder: (_, child) {
      final v = _span(a, b, Curves.easeOutCubic);
      return Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * rise), child: child),
      );
    },
  );

  /// Barmoq bilan surilayotgan qism (matn, tugmalar, robot): yonga siljiydi va
  /// so'nadi; o'z qatlamida — surilganda qayta chizilmaydi.
  Widget _slide(Widget child) => AnimatedBuilder(
    animation: _drag,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final dx = _drag.value;
      final width = math.max(1.0, MediaQuery.sizeOf(context).width);
      return Opacity(
        opacity: (1 - dx.abs() / (width * 0.75)).clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(dx, 0), child: child),
      );
    },
  );

  /// Oq tugma ostidagi yozuv ortidagi dog': quyuq yadro yozuvning o'zini qoplaydi,
  /// chetlari so'nadi — sahifa matni ortidan ko'rinmaydi.
  Widget _labelSpot(ColorScheme cs, Widget child) => _Spot(
    color: AppColors.coachScrim(cs),
    out: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    core: 0.62,
    alpha: 0.9,
    fit: StackFit.passthrough,
    child: child,
  );

  /// "Orqaga" yoki "Keyin ko'raman" — oq tugma ostidagi xira matnli tugma
  /// ([k] — yozuv va belgining shrift koeffitsienti, [CoachMarkMetrics.secondaryScale]).
  Widget _secondary(
    String label,
    CoachMarkResult r, {
    required Color color,
    required TextStyle style,
    required TextScaler scaler,
    required double k,
  }) {
    final back = r == CoachMarkResult.back;
    final text = Text(label, textAlign: TextAlign.center);
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: color,
        textStyle: FitText.scaled(style, k),
        minimumSize: const Size.fromHeight(CoachMarkView.skipHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: CoachMarkView.secondaryPadH,
          vertical: CoachMarkView.secondaryPadV,
        ),
      ),
      onPressed: () => _close(r),
      child: back
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.chevronLeft, size: scaler.scale(CoachMarkView.backIcon) * k),
                const SizedBox(width: CoachMarkView.backIconGap),
                Flexible(child: text),
              ],
            )
          : text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final media = MediaQuery.of(context);
    final size = media.size;
    final m = CoachMarkMetrics.of(
      context,
      media: media,
      text: widget.text,
      action: widget.action,
      skip: widget.skip,
      back: widget.back,
      backButton: widget.backButton,
      secondaryScale: widget.secondaryScale,
      steps: widget.steps,
      bottomInset: widget.bottomInset,
    );
    final hole = widget.target.inflate(8);

    // Joylashuv: nishon ostida (odatda) yoki ustida (nishon pastda yoki ostida joy yetmasa).
    final belowTop = hole.bottom + CoachMarkView.arrowRoom;
    final belowRoom = size.height - m.bottom - m.controls - CoachMarkView.gap - belowTop;
    final aboveBottom = hole.top - CoachMarkView.arrowRoom;
    final topEdge = media.padding.top + 12;
    final aboveRoom = aboveBottom - topEdge - m.controls - CoachMarkView.gap;
    final fullText = m.textHeight(m.width);
    final c = widget.companion;
    final companionFits = c != null && m.companionBlock(c.size) <= belowRoom;
    final bool below;
    if (hole.center.dy < size.height * 0.56 && (companionFits || fullText <= belowRoom)) {
      below = true;
    } else if (fullText <= aboveRoom) {
      below = false;
    } else {
      below = belowRoom >= aboveRoom;
    }
    final companion = below && companionFits ? c : null;
    final cSize = companion?.size ?? Size.zero;

    // Strelka: yo'ldosh barmog'idan (bo'lmasa matn tepasidan) nishon chetiga.
    final origin = Offset(m.left, belowTop);
    final x = hole.center.dx.clamp(hole.left + 28, math.max(hole.left + 28, hole.right - 28)).toDouble();
    final cx = m.left + m.width / 2;
    Offset? leave;
    final Offset from;
    final Offset to;
    var aim = Offset.zero;
    if (below) {
      to = Offset(x, hole.bottom + 12);
      aim = to - origin;
      from = companion != null ? origin + companion.tip(aim) : Offset(cx, belowTop - 8);
      leave = companion?.leave(aim);
    } else {
      from = Offset(cx - 30, aboveBottom + 8);
      to = Offset(x, hole.top - 12);
    }
    // Yoy avval tik ko'tariladi (tushadi), keyin nishonga buriladi: nishon
    // o'ngda bo'lsa chapga bo'rtadi, chapda bo'lsa — o'ngga.
    final bend = (to.dx >= from.dx ? -0.3 : 0.3) * (below ? 1 : -1);

    final textStyle = CoachMarkView.textStyle(theme, widget.text);
    // Matn ortida yumshoq qorong'i dog' (quti emas): sahifa yozuvlari oq matn bilan tortishmasin.
    final text = _Spot(
      color: AppColors.coachScrim(cs),
      child: Semantics(
        liveRegion: true,
        child: _CoachText(
          widget.text,
          style: textStyle,
          textAlign: companion == null ? TextAlign.center : TextAlign.start,
        ),
      ),
    );

    final block = _appear(
      0.48,
      0.8,
      12,
      companion == null
          ? Align(alignment: below ? Alignment.topCenter : Alignment.bottomCenter, child: text)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: cSize.width + CoachMarkView.companionGap),
                Expanded(
                  // Matn barmoq chizig'idan pastroqdan boshlanadi — strelka uni kesib o'tmaydi.
                  child: Padding(
                    padding: EdgeInsets.only(top: cSize.height * CoachMarkView.textDrop),
                    child: text,
                  ),
                ),
              ],
            ),
    );

    // Oq tugma ostidagi bitta qator: "Orqaga" (chapda) va "Keyin ko'raman" (o'ngda) yonma-yon, yoki ulardan
    // biri yolg'iz; "Orqaga" sig'masa — yo'q (surish qoladi).
    final dim = on.withValues(alpha: 0.78);
    final scaler = media.textScaler;
    final style = CoachMarkView.secondaryStyle(theme);
    final k = m.secondaryScale;
    final backButton = m.showBack
        ? _secondary(widget.back!, CoachMarkResult.back, color: dim, style: style, scaler: scaler, k: k)
        : null;
    final skipButton = widget.skip == null
        ? null
        : _secondary(widget.skip!, CoachMarkResult.skip, color: dim, style: style, scaler: scaler, k: k);

    final controls = _appear(
      0.62,
      0.96,
      16,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.steps > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.steps; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == widget.step ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: on.withValues(alpha: i == widget.step ? 1 : 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: CoachMarkView.dotsHeight - 7),
          ],
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: on,
              foregroundColor: AppColors.brandInk,
              minimumSize: const Size.fromHeight(CoachMarkView.actionHeight),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              textStyle: CoachMarkView.actionStyle(theme),
            ),
            onPressed: () => _close(CoachMarkResult.next),
            child: Text(widget.action, textAlign: TextAlign.center),
          ),
          // Har yozuv ortida o'z yumshoq dog'i, markazi aynan yozuvda (2026-11-21: bitta keng dog'
          // chetlarida siyrak bo'lib, "Orqaga" ortidan sahifa matni ko'rinib qolardi).
          if (backButton != null || skipButton != null)
            m.split
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _labelSpot(cs, backButton!)),
                      const SizedBox(width: CoachMarkView.secondaryGap),
                      Expanded(child: _labelSpot(cs, skipButton!)),
                    ],
                  )
                : _labelSpot(cs, (backButton ?? skipButton)!),
        ],
      ),
    );

    // Matn va tugmalar bitta ustunda: tugmalar o'z joyini oladi, matn qolganiga
    // sig'adi (kerak bo'lsa shrifti kichrayadi) — bir-birini hech qachon to'smaydi.
    // Ustun hech bo'lmaganda tugmalarga yetadigan bo'yda (juda tor holatda ham xato yo'q).
    final minColumn = m.controls + CoachMarkView.gap + 24;
    final Widget content;
    if (below) {
      final bottomY = size.height - m.bottom;
      content = Positioned(
        left: m.left,
        right: m.right,
        top: math.min(belowTop, bottomY - minColumn),
        bottom: m.bottom,
        child: _slide(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: block),
              const SizedBox(height: CoachMarkView.gap),
              controls,
            ],
          ),
        ),
      );
    } else {
      final top = math.min(topEdge, aboveBottom - minColumn);
      content = Positioned(
        left: m.left,
        right: m.right,
        top: top,
        bottom: size.height - math.max(aboveBottom, top + minColumn),
        child: _slide(
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(child: block),
              const SizedBox(height: CoachMarkView.gap),
              controls,
            ],
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope<CoachMarkResult>(
        // Tizim "orqaga"si (Android tugmasi, ekran chetidan surish) yo'lni o'zi yopmaydi: "Orqaga" kabi — oldingi
        // qadam, birinchisida — tanishtiruv to'xtaydi. Natija berilib bo'lgan bo'lsa (surilgan ko'rsatkich chiqib
        // ketyapti) — hech narsa: ikkinchi natija ham, boshqa yo'lni yopish ham yo'q.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close(_canBack ? CoachMarkResult.back : CoachMarkResult.skip);
        },
        child: Material(
          type: MaterialType.transparency,
          // Yonga surish — qadamlar orasida (ekran o'quvchida — uch barmoq bilan surish).
          child: Semantics(
            container: true,
            onScrollLeft: _canNext ? () => _close(CoachMarkResult.next) : null,
            onScrollRight: _canBack ? () => _close(CoachMarkResult.back) : null,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              // Ekran o'quvchi uchun yuqoridagi aniq amallar (aks holda u surishni taqlid qiladi).
              excludeFromSemantics: true,
              onHorizontalDragDown: _onDown,
              onHorizontalDragStart: _onStart,
              onHorizontalDragUpdate: _onUpdate,
              onHorizontalDragEnd: _onEnd,
              onHorizontalDragCancel: _onCancel,
              child: Stack(
                children: [
                  // Xira qatlam va teshik (nishon bosilmaydi — tanishtiruv paytida
                  // sahifa harakatsiz). O'z qatlamida: nafas faqat uni qayta chizadi.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _ScrimPainter(
                            enter: _in,
                            breath: _reduce ? null : _breath,
                            breaths: CoachMarkView.breaths,
                            target: widget.target,
                            hole: hole,
                            radius: widget.radius,
                            color: AppColors.coachScrim(cs),
                            ringColor: on,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Strelka (kod bilan chiziladi); ko'rsatkich surilganda so'nadi.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_in, _drag]),
                          builder: (_, _) => CustomPaint(
                            painter: HandDrawnArrowPainter(
                              from: from,
                              to: to,
                              progress: _span(0.4, 0.86, Curves.easeInOutCubic),
                              color: on.withValues(
                                alpha: on.a * (1 - _drag.value.abs() / CoachMarkView.swipeDistance).clamp(0.0, 1.0),
                              ),
                              bend: bend,
                              // Barmoqdan (ko'rsatgan tomonga yoki tepaga) chiqib, nishonga
                              // pastdan tik kiradi (va aksincha).
                              leave: leave ?? Offset(0, below ? -1 : 1),
                              arrive: Offset(0, below ? -1 : 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  content,
                  if (companion != null)
                    Positioned(
                      left: origin.dx,
                      top: origin.dy,
                      width: cSize.width,
                      height: cSize.height,
                      child: IgnorePointer(
                        child: _slide(
                          AnimatedBuilder(
                            animation: _in,
                            builder: (context, _) =>
                                companion.build(context, aim: aim, appear: _span(0.24, 0.56, Curves.easeOutBack)),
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
}

/// Ko'rsatkich matni: joyiga sig'guncha shrifti kichrayadi ([FitText] kabi —
/// eng uzun so'z ham, butun matn ham; eng kami [minScale]); shunda ham
/// sig'masa (eng kichik ekran va juda katta matn, masalan 320 pt × 2) — matn
/// kesilmaydi: o'z joyida suriladi, pastki cheti so'nib boradi (davomi bor).
class _CoachText extends StatelessWidget {
  const _CoachText(this.text, {required this.style, required this.textAlign});

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  static const minScale = 0.45;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, c) {
        final fit = FitText.fit(
          text,
          effective,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: c.maxWidth,
          maxHeight: c.maxHeight,
          minScale: minScale,
        );
        final label = Text(text, textAlign: textAlign, style: FitText.scaled(effective, fit.scale));
        if (!c.hasBoundedHeight || fit.height <= c.maxHeight + 0.5) return label;
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black, Colors.black, Colors.transparent],
            stops: [0, 0.8, 1],
          ).createShader(r),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(bottom: MediaQuery.textScalerOf(context).scale(16)),
            child: SizedBox(width: c.hasBoundedWidth ? c.maxWidth : null, child: label),
          ),
        );
      },
    );
  }
}

/// [child] ortidagi yumshoq qorong'i oval dog' (quti emas; [out] — [child] dan
/// qanchaga chiqadi): ostidagi sahifa yozuvlari oq matn bilan tortishmasin.
class _Spot extends StatelessWidget {
  const _Spot({
    required this.color,
    required this.child,
    this.out = const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
    this.fit = StackFit.loose,
    this.core = 0.35,
    this.alpha = 0.75,
  });

  final Color color;
  final Widget child;
  final EdgeInsets out;
  final StackFit fit;

  /// Markazdagi to'liq quyuq qism (radius ulushi) va uning shaffofligi.
  final double core;
  final double alpha;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    fit: fit,
    children: [
      Positioned(
        left: -out.left,
        right: -out.right,
        top: -out.top,
        bottom: -out.bottom,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: alpha),
                  color.withValues(alpha: 0),
                ],
                stops: [core, 1],
                transform: const _Oval(),
              ),
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

/// Radial gradientni qutiga cho'zadi (doira emas — oval dog').
class _Oval extends GradientTransform {
  const _Oval();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final c = bounds.center;
    final sx = bounds.width / math.max(1, bounds.height);
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(sx, 1, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

/// Xira qatlam, nishon atrofida yumaloq burchakli teshik va uning "nafasi".
///
/// Teshikli qatlam juda qalin chiziq (stroke) bilan chiziladi — teshik uning
/// ichki cheti. Even-odd yo'l ishlatilmaydi: Impeller'da u alohida shader
/// talab qiladi va birinchi ko'rsatkichda ~1 s qotish bo'lardi.
class _ScrimPainter extends CustomPainter {
  _ScrimPainter({
    required this.enter,
    required this.breath,
    required this.breaths,
    required this.target,
    required this.hole,
    required this.radius,
    required this.color,
    required this.ringColor,
  }) : super(repaint: Listenable.merge([enter, ?breath]));

  /// Kirish (teshik torayadi, qatlam paydo bo'ladi) va nafas (null — yo'q):
  /// [breath] 0 → 1 davomida [breaths] ta nafas, 1 da — halqa yo'q.
  final Animation<double> enter;
  final Animation<double>? breath;
  final int breaths;
  final Rect target;
  final Rect hole;
  final double radius;
  final Color color;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final e = enter.value;
    final opacity = _CoachMarkViewState._spanOf(e, 0, 0.2);
    if (opacity <= 0) return;
    final close = _CoachMarkViewState._spanOf(e, 0, 0.4, Curves.easeOutCubic);
    final rect = Rect.lerp(target.inflate(80), hole, close)!;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius + 8 * (1 - close)));
    // Ekranning istalgan burchagigacha yetadigan qalinlik.
    final reach = size.width + size.height + rect.longestSide;
    canvas.drawRRect(
      rrect.inflate(reach / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = reach
        ..color = color.withValues(alpha: color.a * opacity),
    );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ringColor.withValues(alpha: 0.85 * opacity);
    canvas.drawRRect(rrect, edge);
    final b = breath?.value;
    if (b != null && b < 1) {
      final r = (b * breaths) % 1.0;
      canvas.drawRRect(
        rrect.inflate(2 + 12 * r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ringColor.withValues(alpha: (1 - r) * 0.5 * opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.enter != enter ||
      old.breath != breath ||
      old.breaths != breaths ||
      old.target != target ||
      old.hole != hole ||
      old.radius != radius ||
      old.color != color ||
      old.ringColor != ringColor;
}
