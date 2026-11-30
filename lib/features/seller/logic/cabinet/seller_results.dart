import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

// "Natijalarim" sahifasi (egasi, 2026-11-21: "Natijalarim kartalari ustiga
// bosilganda ichiga kirishi kerak, ma'lumotlarni ko'rish uchun"): bosh
// sahifadagi uchta karta — Mijozlar, Buyurtmalar, Reyting — bosilganda shu
// sahifaning o'sha bo'limi ochiladi. Ma'lumot — kartalarniki bilan BITTA
// manba ([watchSellerStatsSource]): son, trend va ro'yxat doim mos keladi.
// Yangi so'rov yo'q (sharhlar — ommaviy profildan, sahifaning o'zida).
// Faqat o'qish; ilova hech narsa o'ylab topmaydi (ism, telefon — backend
// bergan ko'rinishda).

/// Sahifa bo'limlari (havola: `/s/results?tab=clients|orders|rating`).
enum SellerResultsTab {
  /// Umumiy tahlil (2026-11-25): yon menyudan va havolasiz ochilganda.
  overview,
  clients,
  orders,
  rating;

  /// Havoladagi qiymat; noma'lum yoki bo'sh — [overview].
  static SellerResultsTab of(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return overview;
  }
}

/// Bitta mijoz — advokatning olingan buyurtmalaridan ([sellerStatsTaken])
/// yig'iladi ([sellerStatsClientKey] — kartadagi son bilan bir xil qoida).
@immutable
class SellerResultClient {
  const SellerResultClient({
    required this.key,
    required this.name,
    required this.phone,
    required this.orders,
    required this.lastAt,
    required this.lastOrderId,
    required this.lastWorkId,
  });

  /// Tanish kaliti ([sellerStatsClientKey]).
  final String key;

  /// Backend bergan ism (eng yangi buyurtmadagisi; '' — ism yo'q, ekranda
  /// "Mijoz" deb yoziladi — o'ylab topilmaydi).
  final String name;

  /// Server ochgan raqam ('' — yo'q yoki yashirin); ekranda faqat
  /// yashirilgan ko'rinishda (`maskUzPhone`).
  final String phone;

  /// Olingan buyurtmalari soni.
  final int orders;

  /// Eng yangi buyurtmasi sanasi (null — noma'lum).
  final DateTime? lastAt;

  /// Eng yangi buyurtmasi — bosilganda shu ochiladi.
  final String lastOrderId;

  /// Eng yangi buyurtmasi raqami (`MP-…`, '' — yo'q).
  final String lastWorkId;

  @override
  bool operator ==(Object other) =>
      other is SellerResultClient &&
      other.key == key &&
      other.name == name &&
      other.phone == phone &&
      other.orders == orders &&
      other.lastAt == lastAt &&
      other.lastOrderId == lastOrderId &&
      other.lastWorkId == lastWorkId;

  @override
  int get hashCode => Object.hash(key, name, phone, orders, lastAt, lastOrderId, lastWorkId);
}

/// Sahifa ma'lumoti: kartalardagi sonlar ([stats]) va ular tayangan ro'yxatlar.
@immutable
class SellerResults {
  const SellerResults({required this.stats, required this.orders, required this.clients});

  /// Yangi advokat (yoki tasdiqlanmagan hisob — so'rovsiz).
  static const empty = SellerResults(stats: SellerStats.empty, orders: [], clients: []);

  final SellerStats stats;

  /// Olingan buyurtmalar ([sellerStatsTaken]) — eng yangisi birinchi, sanasi
  /// noma'lumlari oxirida; soni — [SellerStats.orders] ning qiymati.
  final List<SellerOrder> orders;

  /// Mijozlar — eng yaqinda buyurtma berganlari birinchi; soni —
  /// [SellerStats.clients] ning qiymati.
  final List<SellerResultClient> clients;

  SellerResults copyWith({SellerStats? stats}) =>
      SellerResults(stats: stats ?? this.stats, orders: orders, clients: clients);

  /// Buyurtmalar — obyektlarning o'zi bilan (holati o'zgargan buyurtma yangi
  /// obyekt bo'lib keladi — sahifa yangilanadi; Riverpod `==` bilan tekshiradi).
  @override
  bool operator ==(Object other) =>
      other is SellerResults &&
      other.stats == stats &&
      listEquals(other.clients, clients) &&
      listEquals(other.orders, orders);

  @override
  int get hashCode => Object.hash(stats, Object.hashAll(clients), Object.hashAll(orders));
}

/// Eng yangisi birinchi; sanasi yo'qlari oxirida; teng bo'lsa — server tartibi.
int _newestFirst((int, SellerOrder) a, (int, SellerOrder) b) {
  final x = a.$2.createdAt;
  final y = b.$2.createdAt;
  final d = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : y.compareTo(x));
  return d != 0 ? d : a.$1.compareTo(b.$1);
}

/// Ma'lumotdan sahifa ([orders] — advokatning marketplace buyurtmalari,
/// [viewerId] — joriy foydalanuvchi, [now] — hozir). Sonlar — aynan
/// [sellerStatsOf] (bosh sahifa kartalari bilan bir xil). Sof funksiya.
SellerResults sellerResultsOf(
  Iterable<SellerOrder> orders, {
  required String viewerId,
  required DateTime now,
  SellerStatsRating rating = SellerStatsRating.loading,
  bool capped = false,
}) {
  final stats = sellerStatsOf(orders, viewerId: viewerId, now: now, rating: rating, capped: capped);
  final seen = <String>{};
  final taken = <(int, SellerOrder)>[];
  for (final o in orders) {
    if (o.id.isNotEmpty && !seen.add(o.id)) continue;
    if (sellerStatsTaken(o, viewerId)) taken.add((taken.length, o));
  }
  taken.sort(_newestFirst);
  final list = [for (final (_, o) in taken) o];
  // Eng yangi buyurtmadan boshlab: birinchi uchragani — mijozning so'nggi buyurtmasi.
  final groups = <String, List<SellerOrder>>{};
  for (final o in list) {
    (groups[sellerStatsClientKey(o)] ??= []).add(o);
  }
  final clients = [
    for (final MapEntry(:key, value: own) in groups.entries)
      SellerResultClient(
        key: key,
        name: own.map((o) => o.clientName.trim()).firstWhere((n) => n.isNotEmpty, orElse: () => ''),
        phone: own
            .where((o) => !o.clientPhoneGate.hidden)
            .map((o) => o.clientPhone.trim())
            .firstWhere((p) => p.isNotEmpty, orElse: () => ''),
        orders: own.length,
        lastAt: own.first.createdAt,
        lastOrderId: own.first.id,
        lastWorkId: own.first.workId.trim(),
      ),
  ];
  return SellerResults(stats: stats, orders: list, clients: clients);
}

/// "Natijalarim" sahifasining ma'lumoti:
///
/// ```dart
/// final results = ref.watch(sellerResultsProvider);
/// // tortib yangilash: ref.read(sellerResultsProvider.notifier).refresh()
/// ```
///
/// Manba va qoidalar — [sellerStatsProvider] bilan bir xil (bosh sahifa
/// ro'yxati, uzun bo'lsa — to'liq o'qilgani; reyting — backendniki).
/// Tasdiqlanmagan hisob — [SellerResults.empty], so'rovsiz (router ham bosh
/// sahifaga qaytaradi).
final sellerResultsProvider = NotifierProvider.autoDispose<SellerResultsController, AsyncValue<SellerResults>>(
  SellerResultsController.new,
);

class SellerResultsController extends Notifier<AsyncValue<SellerResults>> {
  @override
  AsyncValue<SellerResults> build() {
    final gate = ref.watch(sessionProvider.select(sellerStatsGateOf));
    if (!gate.open) return const AsyncData(SellerResults.empty);
    final source = watchSellerStatsSource(ref, gate.viewer);
    final rating = SellerStatsRating.fromAsync(ref.watch(sellerOwnRatingProvider), viewer: gate.viewer);
    final now = ref.watch(sellerStatsClockProvider)();
    final s = source.value;
    if (s == null) {
      return source.hasError ? AsyncError(source.error!, source.stackTrace ?? StackTrace.empty) : const AsyncLoading();
    }
    return AsyncData(sellerResultsOf(s.items, viewerId: gate.viewer, now: now, rating: rating, capped: s.capped));
  }

  /// Tortib yangilash: buyurtmalar ro'yxati, reyting va (uzun ro'yxatda) to'liq
  /// ro'yxat qayta o'qiladi. Ro'yxat xatosi chaqiruvchiga tashlanadi (eski
  /// ma'lumot qoladi — sahifa qisqa xabar ko'rsatadi); reyting xatosi — faqat
  /// "—".
  Future<void> refresh() async {
    if (!sellerStatsGateOf(ref.read(sessionProvider)).open) return;
    final head = ref.read(sellerOrdersProvider.notifier).refresh();
    ref.invalidate(sellerOwnRatingProvider);
    final rating = ref.read(sellerOwnRatingProvider.future).then<void>((_) {}, onError: (Object _) {});
    if (!sellerStatsPaged(ref)) {
      await Future.wait([head, rating]);
      return;
    }
    ref.invalidate(sellerStatsPagesProvider);
    await Future.wait([head, ref.read(sellerStatsPagesProvider.future), rating]);
  }

  /// Xato holatidagi "Qayta urinish": nima o'qilmagan bo'lsa — o'sha.
  void retry() {
    if (!ref.read(sellerOrdersProvider).hasValue) {
      ref.invalidate(sellerOrdersProvider);
      return;
    }
    ref.invalidate(sellerOwnRatingProvider);
    if (sellerStatsPaged(ref)) ref.invalidate(sellerStatsPagesProvider);
  }

  /// Reyting o'qilmagan bo'lsa — faqat u qayta so'raladi.
  void retryRating() => ref.invalidate(sellerOwnRatingProvider);
}

/// Mijoz baholari taqsimoti — 5, 4, 3, 2, 1 yulduzli baholar soni (shu
/// tartibda; web `RatingCard`: sharhlar ro'yxatidan, yaxlitlangan baho).
/// Bahosiz (0) sharh sanalmaydi.
List<int> ratingDistributionOf(Iterable<num> ratings) {
  final counts = List.filled(5, 0);
  for (final r in ratings) {
    final s = r.round();
    if (s >= 1 && s <= 5) counts[5 - s]++;
  }
  return counts;
}

/// O'rtacha javob vaqti ko'rinishi (web `fmtWait`): bir soatdan kam —
/// daqiqa (kamida 1), aks holda soat, o'ndan bir aniqlikda (1,5 soat).
({int? minutes, num? hours}) responseTimeOf(num seconds) {
  final m = (seconds / 60).round();
  if (m < 60) return (minutes: m < 1 ? 1 : m, hours: null);
  return (minutes: null, hours: (m / 60 * 10).round() / 10);
}
