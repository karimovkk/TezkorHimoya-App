import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

// Advokat/yurist bosh sahifasining eng pastidagi "Natijalarim" (egasi,
// 2026-11-21: "o'zini mijozlar soni, buyurtmalari, backendda shunga o'xshash
// qanaqa ma'lumot bo'lsa shular chiqishi kerak"; namuna — `design/references/
// image copy 49.png`): uchta karta — Mijozlar, Buyurtmalar, Reyting.
//
// Manbalar (backendda advokat uchun yig'ma son va haftalik qator yo'q):
// - Mijozlar va Buyurtmalar — advokatning marketplace buyurtmalari
//   (`GET /marketplace/me/orders?role_view=seller`): bosh sahifa allaqachon
//   o'qigan ro'yxat to'liq bo'lsa — qo'shimcha so'rov yo'q; uzun bo'lsa — 50
//   tadan, 10 sahifagacha bir marta o'qiladi (keyin faqat tortib yangilashda);
// - Reyting — backendning o'zi hisoblagani (`GET /marketplace/me/rating`);
//   ilova bahoni hech qachon o'zi hisoblamaydi.
// Kabinetdagi `stats.performance` (backendning boshlang'ich qiymatlari) va
// `workload.active_cases` (`lawyer_works` ishlari) ishlatilmaydi. Pul yo'q.
// Tasdiqlanmagan hisobda hech narsa so'ralmaydi.

/// Trend chizig'idagi haftalar soni (bugun bilan tugaydigan 8 hafta).
const sellerStatsWeeks = 8;

/// Uzun ro'yxatni o'qish: sahifa hajmi va eng ko'p sahifalar soni (web
/// `findMarketplaceOrder` chegaralari bilan bir xil).
const sellerStatsPageSize = 50;
const sellerStatsMaxPages = 10;

/// Bitta son va uning 8 haftalik trendi.
@immutable
class SellerStatsCount {
  const SellerStatsCount({required this.value, required this.series, required this.recent});

  static const zero = SellerStatsCount(value: 0, series: [0, 0, 0, 0, 0, 0, 0, 0], recent: 0);

  /// Kartadagi katta son.
  final int value;

  /// [sellerStatsWeeks] ta nuqta, eskisidan yangisiga (oxirgisi — shu hafta).
  final List<int> series;

  /// Shu 8 haftada qo'shilgani (ekran o'quvchi uchun).
  final int recent;

  @override
  bool operator ==(Object other) =>
      other is SellerStatsCount && other.value == value && other.recent == recent && listEquals(other.series, series);

  @override
  int get hashCode => Object.hash(value, recent, Object.hashAll(series));
}

/// Reyting kartasining holati.
enum SellerStatsRatingKind {
  /// Hali o'qilmoqda.
  loading,

  /// Baholangan — [SellerStatsRating.value].
  rated,

  /// Hali baholanmagan ("Yangi") yoki sotuvchi profili yo'q (404).
  unrated,

  /// O'qib bo'lmadi — "—" (boshqa kartalarga ta'sir qilmaydi).
  unknown,
}

/// Backend reytingi (`GET /marketplace/me/rating`): `public_rating` faqat
/// `rating_status` "baholangan" bo'lsa — aks holda formulaning boshlang'ich
/// qiymati, ko'rsatilmaydi (web `RatingCard`).
@immutable
class SellerStatsRating {
  const SellerStatsRating._(this.kind, [this.value = 0, this.reviews = 0]);

  const SellerStatsRating.rated(num value, {int reviews = 0}) : this._(SellerStatsRatingKind.rated, value, reviews);

  static const loading = SellerStatsRating._(SellerStatsRatingKind.loading);
  static const unrated = SellerStatsRating._(SellerStatsRatingKind.unrated);
  static const unknown = SellerStatsRating._(SellerStatsRatingKind.unknown);

  final SellerStatsRatingKind kind;

  /// 0..5 (faqat [SellerStatsRatingKind.rated] da).
  final num value;

  /// Baholar soni (ekran o'quvchi uchun).
  final int reviews;

  /// null — sotuvchi profili yo'q (404): "Yangi".
  factory SellerStatsRating.of(OwnRating? r) {
    final v = r?.publicRating;
    if (r == null || !r.rated || v == null || v <= 0) return unrated;
    return SellerStatsRating.rated(v.clamp(0, 5), reviews: r.reviews);
  }

  /// Provayder holatidan ([sellerOwnRatingProvider]): o'qilmoqda, o'qildi
  /// yoki xato. Yangilash xatosida — o'sha hisobning eski qiymati; boshqa
  /// hisobniki (chiqib, boshqasi bilan kirilgan) hech qachon ko'rsatilmaydi.
  factory SellerStatsRating.fromAsync(AsyncValue<SellerOwnRating> a, {required String viewer}) {
    final v = a.value;
    if (v != null && v.viewer == viewer) return SellerStatsRating.of(v.rating);
    return a.hasError && !a.isLoading ? unknown : loading;
  }

  /// To'ldirilgan yulduzlar, yarimtalik aniqlikda (4,3 → 4,5; 4,2 → 4).
  double get stars => kind == SellerStatsRatingKind.rated ? (value.clamp(0, 5) * 2).round() / 2 : 0;

  @override
  bool operator ==(Object other) =>
      other is SellerStatsRating && other.kind == kind && other.value == value && other.reviews == reviews;

  @override
  int get hashCode => Object.hash(kind, value, reviews);
}

/// "Natijalarim" kartalari uchun hamma ma'lumot.
@immutable
class SellerStats {
  const SellerStats({required this.clients, required this.orders, required this.rating, this.capped = false});

  /// Yangi advokat (yoki tasdiqlanmagan hisob — so'rovsiz).
  static const empty = SellerStats(
    clients: SellerStatsCount.zero,
    orders: SellerStatsCount.zero,
    rating: SellerStatsRating.unrated,
  );

  /// Turli mijozlar soni; trend — har hafta oxiridagi jami (o'sish), oxirgi
  /// nuqtasi aynan [SellerStatsCount.value].
  final SellerStatsCount clients;

  /// Olingan buyurtmalar (faol va yakunlangan); trend — har haftadagi yangilari.
  final SellerStatsCount orders;
  final SellerStatsRating rating;

  /// Ro'yxat [sellerStatsMaxPages] sahifada to'xtatilgan — sonlar kamida
  /// shuncha ("500+").
  final bool capped;

  /// Hali hech narsa yo'q: buyurtma ham, baho ham.
  bool get isEmpty => clients.value == 0 && orders.value == 0 && rating.kind != SellerStatsRatingKind.rated;

  SellerStats copyWith({SellerStatsRating? rating}) =>
      SellerStats(clients: clients, orders: orders, rating: rating ?? this.rating, capped: capped);

  @override
  bool operator ==(Object other) =>
      other is SellerStats &&
      other.clients == clients &&
      other.orders == orders &&
      other.rating == rating &&
      other.capped == capped;

  @override
  int get hashCode => Object.hash(clients, orders, rating, capped);
}

/// Buyurtma advokatning "olingan" buyurtmasi: u qabul qilgan (javob
/// kutayotgani emas), bekor qilinmagan (`cancelled`, `declined` …), boshqa
/// advokatga o'tkazilmagan.
bool sellerStatsTaken(SellerOrder o, String viewerId) {
  final phase = marketPhaseOf(o);
  if (phase == MarketPhase.pending || phase == MarketPhase.cancelled) return false;
  if (o.waitingReplacement) return false;
  return o.lawyerUserId.isEmpty || viewerId.isEmpty || o.lawyerUserId == viewerId;
}

/// Haftalar chegaralari (mahalliy kalendar kunlari, yozgi vaqtga bog'liq
/// emas): [sellerStatsWeeks] + 1 ta — 8 hafta boshi, oxirgisi ertangi 00:00
/// (shu kun ham kiradi). Hafta `[bounds[i], bounds[i + 1])`.
List<DateTime> sellerStatsWeekBounds(DateTime now) {
  final t = now.toLocal();
  return [
    for (var i = 0; i <= sellerStatsWeeks; i++) DateTime(t.year, t.month, t.day + 1 - 7 * (sellerStatsWeeks - i)),
  ];
}

/// Sananing haftasi: -1 — 8 haftadan oldin yoki noma'lum (null); kelajak
/// (soat farqi) — shu hafta.
int _weekOf(DateTime? at, List<DateTime> bounds) {
  if (at == null) return -1;
  final t = at.toLocal();
  if (t.isBefore(bounds.first)) return -1;
  for (var i = 0; i < sellerStatsWeeks; i++) {
    if (t.isBefore(bounds[i + 1])) return i;
  }
  return sellerStatsWeeks - 1;
}

/// Mijozni tanish kaliti: `client_user_id`; bo'lmasa ism (kichik harflarda);
/// u ham bo'lmasa — buyurtmaning o'zi (noma'lum mijoz alohida sanaladi:
/// mijozlar buyurtmalardan ko'p bo'lmaydi, 0 ham chiqmaydi). "Natijalarim"
/// sahifasidagi mijozlar ro'yxati ham shu kalit bilan yig'iladi.
String sellerStatsClientKey(SellerOrder o) {
  final id = o.clientUserId.trim();
  if (id.isNotEmpty) return 'u:$id';
  final name = o.clientName.trim().toLowerCase();
  if (name.isNotEmpty) return 'n:$name';
  return 'o:${o.id}';
}

/// Ma'lumotdan kartalar ([orders] — advokatning marketplace buyurtmalari,
/// [viewerId] — joriy foydalanuvchi, [now] — hozir). Sof funksiya.
SellerStats sellerStatsOf(
  Iterable<SellerOrder> orders, {
  required String viewerId,
  required DateTime now,
  SellerStatsRating rating = SellerStatsRating.loading,
  bool capped = false,
}) {
  final bounds = sellerStatsWeekBounds(now);
  final seen = <String>{};
  final weekly = List.filled(sellerStatsWeeks, 0);
  var taken = 0;
  // Mijozning birinchi buyurtmasi haftasi (-1 — 8 haftadan oldin).
  final firstWeek = <String, int>{};
  for (final o in orders) {
    if (o.id.isNotEmpty && !seen.add(o.id)) continue;
    if (!sellerStatsTaken(o, viewerId)) continue;
    taken++;
    final week = _weekOf(o.createdAt, bounds);
    if (week >= 0) weekly[week]++;
    final key = sellerStatsClientKey(o);
    final had = firstWeek[key];
    if (had == null || week < had) firstWeek[key] = week;
  }
  final growth = [for (var i = 0; i < sellerStatsWeeks; i++) firstWeek.values.where((w) => w <= i).length];
  return SellerStats(
    clients: SellerStatsCount(
      value: firstWeek.length,
      series: growth,
      recent: firstWeek.values.where((w) => w >= 0).length,
    ),
    orders: SellerStatsCount(value: taken, series: weekly, recent: weekly.fold(0, (a, b) => a + b)),
    rating: rating,
    capped: capped,
  );
}

/// Eski (to'liq o'qilgan) ro'yxat ustiga yangisi: bir xil id — yangisi.
List<SellerOrder> mergeSellerOrders(List<SellerOrder> older, List<SellerOrder> fresh) {
  final byId = <String, SellerOrder>{for (final o in older) o.id: o};
  for (final o in fresh) {
    byId[o.id] = o;
  }
  return byId.values.toList();
}

/// Butun ro'yxat: [sellerStatsPageSize] tadan, [sellerStatsMaxPages]
/// sahifagacha; qisqa sahifa yoki takrorlangan id da to'xtaydi. Javobdagi
/// `count` umumiy son deb olinmaydi. [capped] — oxirgi sahifa ham to'la edi.
Future<({List<SellerOrder> items, bool capped})> readAllSellerOrders(SellerOrdersRepository repo) async {
  final seen = <String>{};
  final items = <SellerOrder>[];
  for (var p = 0; p < sellerStatsMaxPages; p++) {
    final page = await repo.page(offset: p * sellerStatsPageSize, limit: sellerStatsPageSize);
    var repeated = false;
    for (final o in page.items) {
      if (seen.add(o.id)) {
        items.add(o);
      } else {
        repeated = true;
      }
    }
    if (page.items.length < sellerStatsPageSize || repeated) return (items: items, capped: false);
  }
  return (items: items, capped: true);
}

/// Hozirgi vaqt (testlarda almashtiriladi).
final sellerStatsClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Ochiqmi (tasdiqlangan advokat/yurist) va kim.
({bool open, String viewer}) sellerStatsGateOf(SessionState s) =>
    (open: s.isSeller && !s.sellerLimited, viewer: s.user?.id ?? '');

/// Reyting va u qaysi hisobniki ([viewer] — foydalanuvchi id).
typedef SellerOwnRating = ({String viewer, OwnRating? rating});

/// To'liq o'qilgan ro'yxat va u qaysi hisobniki.
typedef SellerStatsPages = ({String viewer, List<SellerOrder> items, bool capped});

/// Advokatning o'z reytingi (`GET /marketplace/me/rating`; 404 — null).
/// Sahifa pastga-tepaga surilganda qayta so'ralmasin — avtomatik yopilmaydi;
/// hisob almashsa (yoki chiqilsa) qaytadan, tasdiqlanmagan hisobda so'rovsiz.
/// Qiymat hisob id si bilan: boshqa hisobniki ko'rsatilmaydi. Yangilash —
/// tortib yangilashda ([SellerStatsController.refresh]).
final sellerOwnRatingProvider = FutureProvider<SellerOwnRating>((ref) async {
  final gate = ref.watch(sessionProvider.select(sellerStatsGateOf));
  if (!gate.open) return (viewer: gate.viewer, rating: null);
  // Tushuntirish (`breakdown`, `rules_text`) ilova tilida (MD 2026-11-26 §7). Til sozlamasi o'qilmasa
  // (sozlamalar ombori ulanmagan muhit) — o'zbekcha: reyting baribir o'qiladi.
  String code;
  try {
    code = ref.watch(langCodeProvider);
  } catch (_) {
    code = 'uz';
  }
  final lang = switch (code) {
    'ru' => 'ru',
    'en' => 'en',
    _ => 'uz',
  };
  return (viewer: gate.viewer, rating: await ref.watch(experienceRepositoryProvider).myRating(lang: lang));
});

/// Bosh sahifa ro'yxatidan uzun ro'yxat — bir marta to'liq o'qiladi (faqat
/// kerak bo'lganda yaratiladi; avtomatik yopilmaydi). Yangi o'zgarishlar
/// bosh sahifaning jonli ro'yxatidan ustiga qo'yiladi. Hisob id si bilan.
final sellerStatsPagesProvider = FutureProvider<SellerStatsPages>((ref) async {
  final gate = ref.watch(sessionProvider.select(sellerStatsGateOf));
  if (!gate.open) return (viewer: gate.viewer, items: const <SellerOrder>[], capped: false);
  final all = await readAllSellerOrders(ref.watch(sellerOrdersRepositoryProvider));
  return (viewer: gate.viewer, items: all.items, capped: all.capped);
});

/// Hisoblanadigan buyurtmalar ro'yxati va u to'liq o'qilmaganmi ("500+").
typedef SellerStatsSource = ({List<SellerOrder> items, bool capped});

/// Bosh sahifa ro'yxati ([sellerOrdersProvider]) to'liq bo'lsa — o'zi
/// (qo'shimcha so'rovsiz, jonli); uzun bo'lsa — to'liq o'qilgan ro'yxat
/// ([sellerStatsPagesProvider]) ustiga jonli birinchi sahifa. Boshqa hisobning
/// (chiqib, boshqasi bilan kirilgan) eski ro'yxati qo'shilmaydi. "Natijalarim"
/// kartalari ([sellerStatsProvider]) va sahifasi (`sellerResultsProvider`)
/// bitta manbani o'qiydi — son ham, ro'yxat ham bir xil.
AsyncValue<SellerStatsSource> watchSellerStatsSource(Ref ref, String viewer) {
  final head = ref.watch(sellerOrdersProvider);
  final h = head.value;
  if (h == null) {
    return head.hasError ? AsyncError(head.error!, head.stackTrace ?? StackTrace.empty) : const AsyncLoading();
  }
  if (!h.hasMore) return AsyncData((items: h.items, capped: false));
  final pages = ref.watch(sellerStatsPagesProvider);
  final p = pages.value;
  if (p == null || p.viewer != viewer) {
    return pages.hasError && !pages.isLoading
        ? AsyncError(pages.error!, pages.stackTrace ?? StackTrace.empty)
        : const AsyncLoading();
  }
  return AsyncData((items: mergeSellerOrders(p.items, h.items), capped: p.capped));
}

/// Uzun ro'yxat rejimi (bosh sahifa ro'yxatida keyingi sahifa bor).
bool sellerStatsPaged(Ref ref) => ref.read(sellerOrdersProvider).value?.hasMore ?? false;

/// "Natijalarim" ma'lumoti — [SellerStatsSection] ga shu beriladi:
///
/// ```dart
/// SellerStatsSection(
///   stats: ref.watch(sellerStatsProvider),
///   onRetry: ref.read(sellerStatsProvider.notifier).retry,
/// )
/// // tortib yangilashda: ref.read(sellerStatsProvider.notifier).refresh()
/// ```
///
/// Bosh sahifa ro'yxati ([sellerOrdersProvider]) to'liq bo'lsa — undan,
/// qo'shimcha so'rovsiz va jonli (hodisalar bilan yangilanadi). Uzun bo'lsa
/// — to'liq o'qilgan ro'yxat ([sellerStatsPagesProvider]) ustiga jonli
/// birinchi sahifa. Reyting alohida: o'qilmoqda / xato — faqat o'z kartasida.
/// Ma'lumot bor bo'lsa, yangilash xatosida ham o'sha ko'rinadi.
/// Tasdiqlanmagan hisob — [SellerStats.empty], so'rovsiz.
final sellerStatsProvider = NotifierProvider.autoDispose<SellerStatsController, AsyncValue<SellerStats>>(
  SellerStatsController.new,
);

class SellerStatsController extends Notifier<AsyncValue<SellerStats>> {
  @override
  AsyncValue<SellerStats> build() {
    final gate = ref.watch(sessionProvider.select(sellerStatsGateOf));
    if (!gate.open) return const AsyncData(SellerStats.empty);
    final source = watchSellerStatsSource(ref, gate.viewer);
    final rating = SellerStatsRating.fromAsync(ref.watch(sellerOwnRatingProvider), viewer: gate.viewer);
    final now = ref.watch(sellerStatsClockProvider)();
    final s = source.value;
    if (s == null) {
      return source.hasError ? AsyncError(source.error!, source.stackTrace ?? StackTrace.empty) : const AsyncLoading();
    }
    return AsyncData(sellerStatsOf(s.items, viewerId: gate.viewer, now: now, rating: rating, capped: s.capped));
  }

  /// Uzun ro'yxat rejimi (bosh sahifa ro'yxatida keyingi sahifa bor).
  bool get _paged => sellerStatsPaged(ref);

  /// Tortib yangilash (bosh sahifa ro'yxatini sahifaning o'zi yangilaydi):
  /// reyting va (uzun ro'yxatda) to'liq ro'yxat qayta o'qiladi. Ro'yxat
  /// xatosi tashlanadi (eski sonlar qoladi); reyting xatosi — faqat "—".
  Future<void> refresh() async {
    if (!sellerStatsGateOf(ref.read(sessionProvider)).open) return;
    ref.invalidate(sellerOwnRatingProvider);
    final rating = ref.read(sellerOwnRatingProvider.future).then<void>((_) {}, onError: (Object _) {});
    if (!_paged) return rating;
    ref.invalidate(sellerStatsPagesProvider);
    await Future.wait([ref.read(sellerStatsPagesProvider.future), rating]);
  }

  /// Xato kartasidagi "Qayta urinish": nima o'qilmagan bo'lsa — o'sha.
  void retry() {
    if (!ref.read(sellerOrdersProvider).hasValue) {
      ref.invalidate(sellerOrdersProvider);
      return;
    }
    ref.invalidate(sellerOwnRatingProvider);
    if (_paged) ref.invalidate(sellerStatsPagesProvider);
  }
}
