import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';

/// "Natijalarim → Umumiy" tahlili (2026-11-25, egasi: "natijalarim pageni to'liq to'g'irla, analytics qo'sh —
/// umumiy buyurtmalar soni, ranglari bilan har xil").
///
/// Manba — "Natijalarim" kartalari bilan bitta ro'yxat (`GET /marketplace/me/orders?role_view=seller`,
/// [watchSellerStatsSource]):
/// - **Yangi** — javob kutayotgani;
/// - **Jarayonda** — ish ketmoqda yoki topshirilgan;
/// - **Yakunlangan** — yakunlangan yoki baholangan;
/// - **Bekor qilingan** — bekor, rad etilgan yoki boshqaga o'tgan.
@immutable
class SellerAnalytics {
  const SellerAnalytics({
    required this.fresh,
    required this.active,
    required this.done,
    required this.cancelled,
    required this.weekly,
    required this.clients,
    this.capped = false,
  });

  final int fresh;
  final int active;
  final int done;
  final int cancelled;

  /// 8 haftadagi yangi buyurtmalar (hammasi, bekor qilinganlar ham).
  final List<int> weekly;
  final int clients;
  final bool capped;

  int get total => fresh + active + done + cancelled;

  /// Bajarilish ulushi (0…1): olingan buyurtmalarning (jarayonda, yakunlangan, bekor) qanchasi yakunlangan.
  /// Yangilari (hali olinmagan) hisobga kirmaydi.
  double get doneRate => done + active + cancelled == 0 ? 0 : done / (done + active + cancelled);

  /// Bajarilish hisoblanadimi (olingan buyurtma bor).
  bool get hasTaken => done + active + cancelled > 0;

  @override
  bool operator ==(Object other) =>
      other is SellerAnalytics &&
      other.fresh == fresh &&
      other.active == active &&
      other.done == done &&
      other.cancelled == cancelled &&
      other.clients == clients &&
      other.capped == capped &&
      listEquals(other.weekly, weekly);

  @override
  int get hashCode => Object.hash(fresh, active, done, cancelled, clients, capped, Object.hashAll(weekly));
}

/// Sof hisob ([viewerId] — joriy advokat; boshqaga o'tgan buyurtma — bekor qilinganlarda).
SellerAnalytics sellerAnalyticsOf(
  Iterable<SellerOrder> orders, {
  required String viewerId,
  required DateTime now,
  bool capped = false,
}) {
  final bounds = sellerStatsWeekBounds(now);
  final weekly = List.filled(sellerStatsWeeks, 0);
  final seen = <String>{};
  final clients = <String>{};
  var fresh = 0, active = 0, done = 0, cancelled = 0;
  for (final o in orders) {
    if (o.id.isNotEmpty && !seen.add(o.id)) continue;
    final created = o.createdAt?.toLocal();
    if (created != null && !created.isBefore(bounds.first)) {
      for (var i = 0; i < sellerStatsWeeks; i++) {
        if (created.isBefore(bounds[i + 1]) || i == sellerStatsWeeks - 1) {
          weekly[i]++;
          break;
        }
      }
    }
    final phase = marketPhaseOf(o);
    final mine = o.lawyerUserId.isEmpty || viewerId.isEmpty || o.lawyerUserId == viewerId;
    if (phase == MarketPhase.cancelled || !mine) {
      cancelled++;
      continue;
    }
    switch (phase) {
      case MarketPhase.pending:
        fresh++;
      case MarketPhase.completed || MarketPhase.rated:
        done++;
        clients.add(sellerStatsClientKey(o));
      default:
        if (o.waitingReplacement) {
          fresh++;
        } else {
          active++;
          clients.add(sellerStatsClientKey(o));
        }
    }
  }
  return SellerAnalytics(
    fresh: fresh,
    active: active,
    done: done,
    cancelled: cancelled,
    weekly: weekly,
    clients: clients.length,
    capped: capped,
  );
}

/// "Umumiy" bo'limi ma'lumoti ("Natijalarim" kartalari va ro'yxatlari bilan bitta manba). Tasdiqlanmagan hisobda —
/// bo'sh, so'rovsiz. Yangilash — `sellerResultsProvider.notifier.refresh()` (manba bir xil).
final sellerAnalyticsProvider = Provider.autoDispose<AsyncValue<SellerAnalytics>>((ref) {
  final gate = ref.watch(sessionProvider.select(sellerStatsGateOf));
  final now = ref.watch(sellerStatsClockProvider)();
  if (!gate.open) return AsyncData(sellerAnalyticsOf(const [], viewerId: gate.viewer, now: now));
  final source = watchSellerStatsSource(ref, gate.viewer);
  final s = source.value;
  if (s == null) {
    return source.hasError ? AsyncError(source.error!, source.stackTrace ?? StackTrace.empty) : const AsyncLoading();
  }
  return AsyncData(sellerAnalyticsOf(s.items, viewerId: gate.viewer, now: now, capped: s.capped));
});
