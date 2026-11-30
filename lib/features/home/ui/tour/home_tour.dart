import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/robot_companion.dart';
import 'package:tezkor_himoya_app/features/home/ui/tour/tour_intro_sheet.dart';

/// Ko'rsatkichning bitta qadami: nishon ([key] — vidjetning o'zi, masalan
/// bitta karta) va matn ([text]).
class HomeTourStep {
  const HomeTourStep(this.key, this.text);

  final GlobalKey key;
  final String text;

  /// Nishon sahifada bormi (rol siyosati yopmagan).
  bool get available => key.currentContext != null;

  /// Nishonning ekrandagi o'rni (o'lchab bo'lmasa — null).
  Rect? measure() {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

/// Bosh sahifa tanishtiruvi (foydalanuvchi namunasi 2026-11-17 — "ketma-ketlikka
/// ahamiyat ber"; 2026-11-20 — "Срочно топшириқлар" hujjatidagi eng muhim
/// narsalar, matnlari hujjatdagidek): avval robotli oyna ("Mazkur ilova haqida
/// sizga qisqacha ma'lumot beraman"), "Qani, ko'rsating" bosilsa —
/// ko'rsatkichlar: AI maydoni ([ai]), "Xizmatlar" kartasi ([services] —
/// 2026-11-21, egasi: "faqat xizmatlar cardini o'zini fokus qilsin", avval
/// sarlavha va birinchi qator), "Avtoavariya (YTH)" kartasi ([traffic],
/// 2026-11-21 — "YTH ni ham AI tushuntirib ketishi kerak"), "Tezkor navbatchi
/// advokat" kartasi ([urgent]) va "Shoshilinch yordam" (SOS) kartasi ([sos]).
/// Nishon ekranda to'liq ko'rinmasa sahifa unga suriladi; nishon yo'q bo'lsa
/// (rol siyosati yopgan) — o'sha qadam o'tkazib yuboriladi. 2-qadamdan
/// o'ngga surish va tizim "orqaga"si (Android) — oldingi qadam (sahifa yana
/// unga suriladi; birinchi qadamda tizim "orqaga"si tanishtiruvni to'xtatadi),
/// chapga surish yoki "Keyingisi" — keyingisi (2026-11-21, egasi: "qo'l bilan
/// surib orqaga qaytara oladigan"). Ko'rsatkich ostida faqat oq "Keyingisi" /
/// "Tushunarli": "Orqaga" va "Keyin ko'raman" tugmalari egasi talabi bilan
/// olib tashlangan ("kerak emas, dizaynni buzyapti"). Qadamlar orasida sahifa
/// yopilsa (boshqa tab, ustida boshqa ekran) — tanishtiruv to'xtaydi. Tugagach
/// sahifa yana boshiga qaytadi.
///
/// Mijoz oynaga javob bersa ("Qani, ko'rsating", ×, oyna tashqarisi yoki
/// "orqaga") — [onAnswer] (bir marta ko'rsatilganini saqlash) va true. Oyna
/// javobsiz olib tashlansa (masalan, yo'naltirish — rozilik darvozasi yoki
/// chiqish) — false: tanishtiruv ko'rilmagan.
Future<bool> runHomeTour(
  BuildContext context, {
  required GlobalKey ai,
  required GlobalKey services,
  required GlobalKey traffic,
  required GlobalKey urgent,
  required GlobalKey sos,
  Future<void> Function()? onAnswer,
}) async {
  final go = await showTourIntroSheet(context);
  if (go == null) return false;
  await onAnswer?.call();
  if (!go || !context.mounted) return true;
  final l = AppLocalizations.of(context);
  // "Harakatni kamaytirish" (iOS va Android): sahifa nishonga darhol o'tadi.
  final reduce = reduceMotionOf(context);
  // iOS 26+ da sahifa tizim menyusi ostidan o'tadi va uning bo'yini pastki
  // chet (padding) sifatida oladi; menyu xira qatlam ostida ham ko'rinadi —
  // tugmalar undan yuqorida turadi. Android va eski iOS'da bu 0.
  final bottomInset = MediaQuery.paddingOf(context).bottom;
  // 2026-11-21, egasi: ko'rsatkich ostidagi "Orqaga" va "Keyin ko'raman" tugmalari olib tashlandi ("kerak emas,
  // dizaynni buzyapti"). Oldingi qadamga — o'ngga surib, keyingisiga — chapga surib yoki "Keyingisi" bilan.
  const double? secondaryScale = null;
  const backButton = false;
  // Sahifa pastga surilgan bo'lsa — avval boshiga: dangasa ro'yxat ekrandan
  // uzoqdagi nishonni (AI maydoni) olib tashlagan bo'lishi mumkin.
  final page = _pagePosition(context, [ai, services, traffic, urgent, sos]);
  if (page != null && page.hasPixels && page.pixels > page.minScrollExtent + 0.5) {
    await _scrollTo(page, page.minScrollExtent, reduce);
    await SchedulerBinding.instance.endOfFrame;
    if (!context.mounted) return true;
  }
  final steps = [
    HomeTourStep(ai, l.homeTourAiText),
    HomeTourStep(services, l.homeTourServicesText),
    HomeTourStep(traffic, l.homeTourTrafficText),
    HomeTourStep(urgent, l.homeTourUrgentText),
    HomeTourStep(sos, l.homeTourSosText),
  ].where((s) => s.available).toList();
  ScrollPosition? scroll;
  // Har qadam ko'rsatilgan surilish: oldingi qadamga qaytilganda (yoki yana oldinga) sahifa
  // aynan o'sha ko'rinishga qaytadi — teshik, robot va matn ham o'sha joyda.
  final seen = <int, double>{};
  var i = 0;
  while (i >= 0 && i < steps.length) {
    final step = steps[i];
    final last = i == steps.length - 1;
    final action = last ? l.homeTourDone : l.homeTourNext;
    const String? skip = null;
    // Birinchi qadamda oldingisi yo'q: o'ngga surish ham yo'q (tugma umuman yo'q — faqat surish).
    final back = i > 0 ? l.commonBack : null;
    const companion = RobotCompanion();
    final pos = scroll ?? page;
    final was = seen[i];
    if (pos != null && was != null && pos.hasPixels && (pos.pixels - was).abs() > 1) {
      await _scrollTo(pos, was.clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble(), reduce);
      if (!context.mounted) break;
    }
    final rect = await _reveal(
      step,
      reduce: reduce,
      onScroll: (s) => scroll ??= s,
      room: (ctx, media) => CoachMarkMetrics.of(
        ctx,
        media: media,
        text: step.text,
        action: action,
        skip: skip,
        back: back,
        backButton: backButton,
        secondaryScale: secondaryScale,
        steps: steps.length,
        bottomInset: bottomInset,
      ).roomBelow(companion),
    );
    if (rect == null || !context.mounted) break;
    // Qadamlar orasidagi lahzada sahifa yopilgan bo'lsa (boshqa tab yoki ustida boshqa ekran) — tanishtiruv to'xtaydi:
    // ko'rsatkich o'sha ekran ustida, sahifaning eski o'rnida chizilmasin.
    if (!TickerMode.getValuesNotifier(context).value.enabled) break;
    if ((scroll ?? page) case final now? when now.hasPixels) seen[i] = now.pixels;
    final r = await showCoachMark(
      context,
      target: rect,
      text: step.text,
      action: action,
      skip: skip,
      back: back,
      backButton: backButton,
      secondaryScale: secondaryScale,
      step: i,
      steps: steps.length,
      companion: companion,
      bottomInset: bottomInset,
    );
    if (!context.mounted) break;
    switch (r) {
      case CoachMarkResult.next:
        i++;
      case CoachMarkResult.back:
        i--;
      case CoachMarkResult.skip:
        i = -1;
    }
  }
  final end = scroll ?? page;
  if (end != null && end.hasPixels && end.pixels > end.minScrollExtent) {
    await _scrollTo(end, end.minScrollExtent, reduce);
  }
  return true;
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

/// "Harakatni kamaytirish"da — darhol.
Future<void> _scrollTo(ScrollPosition p, double to, bool reduce) async {
  if (reduce) {
    p.jumpTo(to);
  } else {
    await p.animateTo(to, duration: const Duration(milliseconds: 460), curve: Curves.easeInOutCubic);
  }
}

/// Nishonni ekranga chiqaradi (ostida strelka, robot va matn, tugmalar uchun
/// joy — [room], haqiqiy matn bo'yi bilan o'lchanadi — qoladigan qilib) va
/// uning ekrandagi o'rnini qaytaradi. Oldingi qadamga qaytilganda ham shu:
/// sahifa yana o'sha nishonga (yuqoriga yoki pastga) suriladi.
Future<Rect?> _reveal(
  HomeTourStep step, {
  required bool reduce,
  required void Function(ScrollPosition) onScroll,
  required double Function(BuildContext context, MediaQueryData media) room,
}) async {
  final ctx = step.key.currentContext;
  if (ctx == null) return null;
  // O'lchov oxirgi joylashuvdan: oldingi oyna yopilib, sahifa qayta chizilsin.
  await SchedulerBinding.instance.endOfFrame;
  if (!ctx.mounted) return null;
  var rect = step.measure();
  if (rect == null) return null;
  final scrollable = Scrollable.maybeOf(ctx);
  if (scrollable == null) return rect;
  final pos = scrollable.position;
  onScroll(pos);
  final media = _rootMedia(ctx);
  final top = media.padding.top + 16;
  // Nishon (teshik — 8 pt kengroq) ostida: strelka, robot va matn, nuqtalar va tugmalar.
  // +2 pt zaxira: joy "aynan teng" bo'lib qolmasin (yaxlitlashda robot sig'may qolardi).
  final need = 8 + room(ctx, media) + 2;
  var delta = 0.0;
  if (rect.bottom + need > media.size.height) delta = rect.bottom + need - media.size.height;
  if (rect.top - delta < top) delta = rect.top - top;
  final to = (pos.pixels + delta).clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble();
  if ((to - pos.pixels).abs() > 1) {
    await _scrollTo(pos, to, reduce);
    // Surilishning oxirgi kadri joylashib bo'lgach o'lchanadi (aks holda teshik siljiydi).
    await SchedulerBinding.instance.endOfFrame;
    rect = step.measure();
  }
  return rect;
}
