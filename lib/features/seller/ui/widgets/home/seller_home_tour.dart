import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_tab_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/tour/seller_tour_robot.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/tour/seller_tour_sheet.dart';

/// Bosh sahifa tanishtiruvining nishonlari (bosh sahifa bloklarni shu
/// kalitlar bilan o'raydi): tasdiqdan o'tish kartasi, TH AI maydoni,
/// "Bo'limlar" va kalendar.
class SellerTourKeys {
  final verify = GlobalKey(debugLabel: 'seller-tour-verify');
  final ai = GlobalKey(debugLabel: 'seller-tour-ai');
  final sections = GlobalKey(debugLabel: 'seller-tour-sections');
  final calendar = GlobalKey(debugLabel: 'seller-tour-calendar');

  /// Sahifadagi bloklar (bosh sahifa har qurilishda yozadi). Ro'yxat dangasa:
  /// ekrandan uzoqdagi blok hali qurilmagan bo'lishi mumkin — u bor-yo'qligi
  /// shu yerdan bilinadi, tanishtiruv unga yetganda sahifani surib quradi.
  Set<SellerTourSpot> present = const {};

  GlobalKey keyOf(SellerTourSpot spot) => switch (spot) {
    SellerTourSpot.verify => verify,
    SellerTourSpot.ai => ai,
    SellerTourSpot.sections => sections,
    SellerTourSpot.calendar => calendar,
    SellerTourSpot.tabs ||
    SellerTourSpot.ordersTab ||
    SellerTourSpot.servicesTab => throw ArgumentError.value(spot, 'spot', 'the tab bar has no key'),
  };

  List<GlobalKey> get all => [verify, ai, sections, calendar];
}

/// Tanishtiruv qadamining joyi.
enum SellerTourSpot { verify, ai, sections, calendar, tabs, ordersTab, servicesTab }

/// Ko'rsatkichning bitta qadami: nishon va matn ([text] — bu nima va
/// advokatga nima beradi).
///
/// Nishon — sahifadagi blok ([SellerTourStep.block]: kalitli vidjetning o'zi;
/// [SellerTourStep.block] `body: true` — blok sarlavhasi ostidagi qismi, ya'ni
/// to'r yoki kalendar kartasining o'zi) yoki sahifa bilan surilmaydigan joy
/// ([SellerTourStep.fixed]: pastki menyu).
class SellerTourStep {
  SellerTourStep.block(this.spot, this.text, GlobalKey key, {this.body = false}) : _key = key, _fixed = null;

  SellerTourStep.fixed(this.spot, this.text, Rect? Function() measure) : _key = null, body = false, _fixed = measure;

  final SellerTourSpot spot;
  final String text;

  /// Nishon — blok sarlavhasi ostidagi qismi (to'r, kalendar kartasi).
  final bool body;
  final GlobalKey? _key;
  final Rect? Function()? _fixed;

  /// Sahifa bilan surilmaydigan nishon (pastki menyu).
  bool get fixed => _fixed != null;

  /// Sahifadagi blokning konteksti (surish uchun); sobit nishonda yoki blok
  /// hali qurilmagan bo'lsa — null.
  BuildContext? get context => _key?.currentContext;

  /// Nishonning ekrandagi o'rni (o'lchab bo'lmasa — null).
  Rect? measure() {
    final fixed = _fixed;
    if (fixed != null) return fixed();
    final key = _key;
    return key == null ? null : _measureBlock(key, body: body);
  }
}

/// Tanishtiruv qadamlari sahifadagi tartibda (tepadan pastga — sahifa bir
/// yo'nalishda suriladi):
///
/// 2026-11-24 (egasi: "eng muhim narsani — 1-AI, keyin pastki menyudan bitta, umumiy 4 ta; matnlari oson,
/// sodda tushuntirsin"):
/// - tasdiqlangan hisob: TH AI maydoni → pastki menyudagi «Buyurtmalar» → «Bo'limlar»;
/// - tasdiqlanmagan hisob ([limited]): tasdiqdan o'tish kartasi → pastki menyudagi «Xizmatlarim» →
///   tayyorgarlik bo'limlari (TH AI va Buyurtmalar hali yopiq).
///
/// [tab] — pastki menyudagi i-bandning o'rni (qobiqsiz sahifada yoki menyu chizilmagan bo'lsa null — qadam
/// tuzilmaydi). Sahifada yo'q blok ([SellerTourKeys.present] da yo'q: rol siyosati yopgan, TH AI rad etilgan)
/// qadami ham tuzilmaydi.
List<SellerTourStep> sellerTourSteps(
  AppLocalizations l,
  SellerTourKeys keys, {
  required bool limited,
  Rect? Function(int index)? tab,
}) {
  SellerTourStep? block(SellerTourSpot spot, String text, {bool body = false}) =>
      keys.present.contains(spot) ? SellerTourStep.block(spot, text, keys.keyOf(spot), body: body) : null;
  SellerTourStep? tabItem(SellerTourSpot spot, int index, String text) {
    final measure = tab;
    if (measure == null || measure(index) == null) return null;
    return SellerTourStep.fixed(spot, text, () => measure(index));
  }

  return [
    if (limited) ...[
      block(SellerTourSpot.verify, l.sellerTourVerifyText),
      tabItem(SellerTourSpot.servicesTab, sellerTabIndexServices, l.sellerTourServicesTabText),
      block(SellerTourSpot.sections, l.sellerTourPrepText, body: true),
    ] else ...[
      block(SellerTourSpot.ai, l.sellerTourAiText),
      tabItem(SellerTourSpot.ordersTab, sellerTabIndexOrders, l.sellerTourOrdersTabText),
      block(SellerTourSpot.sections, l.sellerTourSectionsText, body: true),
    ],
  ].nonNulls.toList();
}

/// Pastki menyudagi bandlar tartibi (`Routes.sellerTabs`: Bosh sahifa, Buyurtmalar, AI, Xizmatlarim, Profil).
const sellerTabIndexOrders = 1;
const sellerTabIndexServices = 3;
const _sellerTabCount = 5;

/// Advokat/yurist bosh sahifasi tanishtiruvi (2026-11-24, egasi: "xuddi mijoz
/// rolidagi AI instruktori advokat va yurist rollariga ham qilish kerak") —
/// mijoz tanishtiruvining o'zi: avval robotli oyna ([SellerTourSheet]),
/// "Qani, ko'rsating" bosilsa — robot qo'li va qo'lda chizilgan strelka bilan
/// ko'rsatkichlar ([sellerTourSteps] tartibida).
///
/// Nishon ekranda to'liq ko'rinmasa sahifa unga suriladi; baland nishon
/// (kalendar yoki tasdiq kartasi) ostiga robot va matn sig'masa — u sahifaning
/// pastiga olinadi va matn ustida chiqadi, u ham sig'masa — nishonning tepa
/// qismi ko'rsatiladi (tugma doim ekranda; `_reveal`). Qadamlar orasida
/// yo'qolgan blok — o'tkazib yuboriladi (tanishtiruv to'xtamaydi). O'ngga surish va tizim "orqaga"si — oldingi qadam
/// (sahifa o'sha ko'rinishga qaytadi; birinchi qadamda tizim "orqaga"si
/// tanishtiruvni to'xtatadi), chapga surish yoki "Keyingisi" — keyingisi.
/// Ko'rsatkich ostida faqat oq "Keyingisi" / "Tushunarli" (mijozdagidek —
/// egasi: "Orqaga" va "Keyin ko'raman" dizaynni buzadi). Qadamlar orasida
/// sahifa yopilsa (boshqa tab, ustida boshqa ekran) — tanishtiruv to'xtaydi.
/// Tugagach sahifa boshiga qaytadi.
///
/// Advokat oynaga javob bersa — [onAnswer] (shu ochilishda boshqa
/// ko'rsatilmaydi) va true; oyna javobsiz olib tashlansa (yo'naltirish,
/// chiqish) — false.
Future<bool> runSellerHomeTour(
  BuildContext context, {
  required SellerTourKeys keys,
  required bool limited,
  Future<void> Function()? onAnswer,
}) async {
  final go = await showSellerTourSheet(context, limited: limited);
  if (go == null) return false;
  await onAnswer?.call();
  if (!go || !context.mounted) return true;
  final l = AppLocalizations.of(context);
  // "Harakatni kamaytirish" (iOS va Android): sahifa nishonga darhol o'tadi.
  final reduce = reduceMotionOf(context);
  // iOS 26+ da sahifa tizim menyusi ostidan o'tadi va uning bo'yini pastki chet sifatida oladi: tugmalar undan
  // yuqorida turadi. Android va eski iOS'da bu 0.
  final bottomInset = MediaQuery.paddingOf(context).bottom;
  // Sahifa pastga surilgan bo'lsa — avval boshiga.
  final page = _pagePosition(context, keys.all);
  if (page != null && page.hasPixels && page.pixels > page.minScrollExtent + 0.5) {
    await _scrollTo(page, page.minScrollExtent, reduce);
    await SchedulerBinding.instance.endOfFrame;
    if (!context.mounted) return true;
  }
  final steps = sellerTourSteps(
    l,
    keys,
    limited: limited,
    tab: (i) => context.mounted ? sellerTabItemRect(context, i) : null,
  );
  ScrollPosition? scroll;
  // Har qadam ko'rsatilgan surilish: oldingi qadamga qaytilganda sahifa aynan o'sha ko'rinishga qaytadi.
  final seen = <SellerTourSpot, double>{};
  var i = 0;
  var forward = true;
  while (i >= 0 && i < steps.length) {
    final step = steps[i];
    final action = i == steps.length - 1 ? l.sellerTourDone : l.sellerTourNext;
    // Birinchi qadamda oldingisi yo'q (o'ngga surish ham yo'q). "Orqaga" tugmasi chizilmaydi — faqat surish.
    final back = i > 0 ? l.commonBack : null;
    const companion = SellerTourRobot();
    final pos = scroll ?? page;
    final was = seen[step.spot];
    if (pos != null && was != null && pos.hasPixels && (pos.pixels - was).abs() > 1) {
      await _scrollTo(pos, was.clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble(), reduce);
      if (!context.mounted) break;
    }
    final count = steps.length;
    final rect = await _reveal(
      step,
      page: scroll ?? page,
      reduce: reduce,
      onScroll: (s) => scroll ??= s,
      companion: companion,
      metrics: (ctx, media) => CoachMarkMetrics.of(
        ctx,
        media: media,
        text: step.text,
        action: action,
        back: back,
        backButton: false,
        steps: count,
        bottomInset: bottomInset,
      ),
    );
    if (!context.mounted) break;
    if (rect == null) {
      // Blok shu orada yo'qoldi (masalan, TH AI ruxsati yopildi): qadami tashlanadi, tanishtiruv davom etadi.
      steps.removeAt(i);
      if (!forward) i--;
      if (i < 0) i = 0;
      continue;
    }
    // Sahifa yopilgan bo'lsa (boshqa tab yoki ustida boshqa ekran) — to'xtaydi: ko'rsatkich o'sha ekran ustida chizilmasin.
    if (!TickerMode.getValuesNotifier(context).value.enabled) break;
    if ((scroll ?? page) case final now? when now.hasPixels) seen[step.spot] = now.pixels;
    final r = await showCoachMark(
      context,
      target: rect,
      text: step.text,
      action: action,
      back: back,
      backButton: false,
      step: i,
      steps: count,
      companion: companion,
      bottomInset: bottomInset,
    );
    if (!context.mounted) break;
    switch (r) {
      case CoachMarkResult.next:
        i++;
        forward = true;
      case CoachMarkResult.back:
        i--;
        forward = false;
      case CoachMarkResult.skip:
        i = -1;
    }
  }
  final end = scroll ?? page;
  if (context.mounted && end != null && end.hasPixels && end.pixels > end.minScrollExtent) {
    await _scrollTo(end, end.minScrollExtent, reduce);
  }
  return true;
}

/// Pastki menyuning ekrandagi o'rni: sahifani o'rab turgan qobiq `Scaffold`
/// ining `bottomNavigationBar` i (advokat qobig'i — `SellerShell`). Uy chizig'i
/// joyi kirmaydi — teshik belgilar va nomlar atrofida. Sahifa qobiqsiz bo'lsa
/// (masalan, testda) yoki menyu chizilmagan bo'lsa — null: qadam o'tkaziladi.
Rect? sellerTabBarRect(BuildContext page) {
  final shell = Scaffold.maybeOf(page);
  final bar = shell?.widget.bottomNavigationBar;
  if (shell == null || bar == null) return null;
  final body = shell.widget.body;
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    if (identical(e.widget, bar)) {
      found = e;
      return;
    }
    // Qobiq tanasi (sahifalar) ichida qidirilmaydi.
    if (body != null && identical(e.widget, body)) return;
    e.visitChildElements(visit);
  }

  shell.context.visitChildElements(visit);
  final box = found?.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) return null;
  final r = box.localToGlobal(Offset.zero) & box.size;
  final inset = _rootMedia(page).padding.bottom;
  return Rect.fromLTRB(r.left, r.top, r.right, math.max(r.top + math.min(r.height, 48), r.bottom - inset));
}

/// Pastki menyudagi [index]-bandning o'rni: menyu teng [count] ustunga bo'linadi (Material menyu ham, iOS 26
/// shisha menyusi ham bandlarni teng joylaydi). Menyu yo'q bo'lsa — null.
Rect? sellerTabItemRect(BuildContext page, int index, {int count = _sellerTabCount}) {
  final bar = sellerTabBarRect(page);
  if (bar == null || index < 0 || index >= count) return null;
  // iOS 26+ shisha menyusi to'liq enda emas: bandlar ekran chetlaridan ichkarida (qurilmada o'lchangan — har
  // chetdan eni ~10,7 %). Material menyuda bandlar butun en bo'ylab teng.
  final inset = AppTabBar.native ? bar.width * 0.107 : 0.0;
  final w = (bar.width - 2 * inset) / count;
  return Rect.fromLTWH(bar.left + inset + w * index, bar.top, w, bar.height);
}

/// Kalitli blokning ekrandagi o'rni; [body] — blok sarlavhasi ([SellerHomeHeader]) ostidagi qismi.
Rect? _measureBlock(GlobalKey key, {required bool body}) {
  final ctx = key.currentContext;
  final box = ctx?.findRenderObject();
  if (ctx == null || box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) return null;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  if (!body) return rect;
  final header = _headerIn(ctx);
  if (header == null) return rect;
  final h = header.localToGlobal(Offset.zero) & header.size;
  // Sarlavha blokning tepasida bo'lsagina kesiladi (ostida mazmun qolsin).
  if ((h.top - rect.top).abs() > 1 || h.bottom >= rect.bottom - 24) return rect;
  return Rect.fromLTRB(rect.left, h.bottom, rect.right, rect.bottom);
}

/// Blok ichidagi birinchi sarlavha.
RenderBox? _headerIn(BuildContext block) {
  RenderBox? found;
  void visit(Element e) {
    if (found != null) return;
    if (e.widget is SellerHomeHeader) {
      final r = e.findRenderObject();
      if (r is RenderBox && r.attached && r.hasSize) found = r;
      return;
    }
    e.visitChildElements(visit);
  }

  block.visitChildElements(visit);
  return found;
}

/// Sahifa ro'yxatining surilishi: nishonlardan biri orqali, ular hali
/// qurilmagan bo'lsa — sahifaning asosiy (primary) surilishi.
ScrollPosition? _pagePosition(BuildContext page, List<GlobalKey> keys) {
  for (final k in keys) {
    final c = k.currentContext;
    final s = c == null ? null : Scrollable.maybeOf(c);
    if (s != null) return s.position;
  }
  final primary = page.getInheritedWidgetOfExactType<PrimaryScrollController>()?.controller;
  return primary != null && primary.positions.length == 1 ? primary.position : null;
}

/// Butun ekran o'lchami, chetlari va matn kattaligi — ko'rsatkich ochiladigan
/// ildiz navigatordan (nishon sahifaning SafeArea'si ichida: u yerda tepa cheti 0).
MediaQueryData _rootMedia(BuildContext context) {
  final root = Navigator.of(context, rootNavigator: true).context;
  return root.getInheritedWidgetOfExactType<MediaQuery>()?.data ?? MediaQueryData.fromView(View.of(context));
}

/// Sahifa ko'rsatadigan joy (ekranda): ro'yxat oynasi, pastidagi band joysiz
/// (iOS 26+ da shisha menyu ro'yxat ustida turadi — u ro'yxatning pastki cheti).
Rect _visible(ScrollableState scrollable, MediaQueryData root) {
  final box = scrollable.context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return Offset.zero & root.size;
  final r = box.localToGlobal(Offset.zero) & box.size;
  final pad = scrollable.context.getInheritedWidgetOfExactType<MediaQuery>()?.data.padding.bottom ?? 0;
  return Rect.fromLTRB(r.left, r.top, r.right, r.bottom - pad);
}

/// "Harakatni kamaytirish"da — darhol.
Future<void> _scrollTo(ScrollPosition p, double to, bool reduce) async {
  if (reduce) {
    p.jumpTo(to);
  } else {
    await p.animateTo(to, duration: const Duration(milliseconds: 460), curve: Curves.easeInOutCubic);
  }
}

/// Baland nishondan ko'rsatiladigan eng kichik qism (bir qator karta ko'rinsin).
const _minHole = 96.0;

/// Nishonni ekranga chiqaradi va uning ekrandagi o'rnini qaytaradi.
///
/// Blok hali qurilmagan bo'lsa (dangasa ro'yxat — ekrandan uzoqda) sahifa u
/// qurilguncha pastga suriladi ([page]; qadamlar tepadan pastga). Joylashuv
/// ([metrics] — ko'rsatkichning haqiqiy matn bo'yi bilan o'lchovlari):
///
/// 1. nishon ostiga strelka, robot, matn va tugmalar sig'adi — sahifa shunday
///    suriladi (odatdagi holat);
/// 2. sig'maydi, lekin ustiga matn va tugmalar sig'adi (kalendar kartasi) —
///    nishon sahifa ko'rsatadigan joyning pastiga olinadi, ko'rsatkich ustida;
/// 3. ikkalasi ham sig'maydi (kichik telefon, katta matn, to'r ekrandan
///    baland) — nishonning tepa qismi olinadi (kamida [_minHole]), u ekran
///    tepasiga suriladi: tugma doim ekranda qoladi.
///
/// Sobit nishon (pastki menyu) surilmaydi.
Future<Rect?> _reveal(
  SellerTourStep step, {
  required ScrollPosition? page,
  required bool reduce,
  required void Function(ScrollPosition) onScroll,
  required CoachCompanion companion,
  required CoachMarkMetrics Function(BuildContext context, MediaQueryData media) metrics,
}) async {
  // O'lchov oxirgi joylashuvdan: oldingi oyna yopilib, sahifa qayta chizilsin.
  await SchedulerBinding.instance.endOfFrame;
  if (step.fixed) return step.measure();
  for (var n = 0; n < 8 && step.context == null && page != null && page.hasPixels; n++) {
    if (page.pixels >= page.maxScrollExtent - 0.5) break;
    await _scrollTo(page, math.min(page.maxScrollExtent, page.pixels + page.viewportDimension * 0.75), reduce);
    await SchedulerBinding.instance.endOfFrame;
  }
  final ctx = step.context;
  if (ctx == null || !ctx.mounted) return null;
  var rect = step.measure();
  if (rect == null) return null;
  final scrollable = Scrollable.maybeOf(ctx);
  if (scrollable == null) return rect;
  final pos = scrollable.position;
  onScroll(pos);
  final media = _rootMedia(ctx);
  final top = media.padding.top + 16;
  final view = _visible(scrollable, media);
  final m = metrics(ctx, media);
  // Teshik 8 pt kengroq; +2 pt zaxira (yaxlitlashda sig'may qolmasin).
  // Ostida: strelka, robot va matn, nuqtalar, tugmalar va pastki chet.
  final below = 8 + m.roomBelow(companion) + 2;
  // Ustida (yo'ldoshsiz): strelka, butun enli matn, oraliq, nuqtalar va tugmalar.
  final above = 8 + CoachMarkView.arrowRoom + m.textHeight(m.width) + CoachMarkView.gap + m.controls + 2;
  double? clip;
  var delta = 0.0;
  if (rect.height + below <= media.size.height - top) {
    if (rect.bottom + below > media.size.height) delta = rect.bottom + below - media.size.height;
  } else if (rect.height + above <= view.bottom - 12 - (media.padding.top + 12)) {
    delta = rect.bottom + 12 - view.bottom;
  } else {
    clip = math.min(rect.height, math.max(_minHole, media.size.height - top - below));
    delta = rect.top - top;
  }
  if (rect.top - delta < top) delta = rect.top - top;
  final to = (pos.pixels + delta).clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble();
  if ((to - pos.pixels).abs() > 1) {
    await _scrollTo(pos, to, reduce);
    // Surilishning oxirgi kadri joylashib bo'lgach o'lchanadi (aks holda teshik siljiydi).
    await SchedulerBinding.instance.endOfFrame;
    rect = step.measure();
  }
  if (rect != null && clip != null) {
    // Tepa qismi, sahifa ko'rsatadigan joy ichida.
    final bottom = math.min(rect.top + clip, view.bottom - 8);
    if (bottom > rect.top + 24) rect = Rect.fromLTRB(rect.left, rect.top, rect.right, bottom);
  }
  return rect;
}
