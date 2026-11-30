/// Haqiqiy taymerlar (debounce, "biroz kutib qayta o'qish") ishi tugashini
/// kutadi: [wait] — kuzatuvchi taymeridan biroz uzun.
///
/// Oddiy `Future.delayed(wait)` jarayon sekinlashganda noto'g'ri erta tugaydi
/// (2026-11-21: to'liq to'plam Android build bilan parallel yurganda —
/// xotira tanqisligida jarayon yuzlab ms to'xtab qoladi — tasodifiy tushardi):
/// 1. kutish taymeri socket hodisasi kuzatuvchiga yetib borib, u o'z taymerini
///    qo'yishidan OLDIN qo'yiladi — oradagi to'xtalish kuzatuvchi taymerini
///    kutishdan keyinga surib yuboradi;
/// 2. jarayon kech uyg'onsa, muddati o'tgan taymerlar bitta partiyada uradi,
///    Flutter esa mikrotasklarni taymerlar orasida emas, butun partiyadan keyin
///    bajaradi — kutish kuzatuvchining o'qish zanjiri tugamasdan tugaydi.
///
/// Shuning uchun: avval bitta bo'sh aylanish (hodisa yetib boradi, taymerlar
/// qo'yiladi), keyin [wait], oxirida yana bitta bo'sh aylanish (bir partiyada
/// boshlangan zanjir mikrotasklarda tugaydi). Tekshiruvlar o'zgarmaydi — faqat
/// kutish vaqt hisobiga emas, tartibga tayanadi.
Future<void> waitTimers(Duration wait) async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(wait);
  await Future<void>.delayed(Duration.zero);
}
