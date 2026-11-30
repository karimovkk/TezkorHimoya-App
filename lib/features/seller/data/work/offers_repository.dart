import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_api.dart';

final offersRepositoryProvider = Provider<OffersRepository>(
  (ref) => OffersRepository(OffersApi(ref.read(apiClientProvider))),
);

/// Takliflar: `GET /orders` → ochiq takliflar, qabul va rad etish.
///
/// Web: `listOpenOrders` (`law/lib/services/backend.ts`).
class OffersRepository {
  OffersRepository(this._api);

  final OffersApi _api;

  /// Boshqasi olgan yoki yopilgan buyurtmalar (taklif emas).
  static const takenStatuses = {
    'accepted',
    'declined',
    'rejected',
    'paid',
    'started',
    'in_progress',
    'result_ready',
    'quality_check',
    'delivered',
    'client_confirmation',
    'completed',
    'rated',
    'lost',
    'cancelled',
    'canceled',
    'closed',
    'done',
  };

  /// Hamma qatorlar (`orders|items|data`).
  Future<List<OpenOffer>> all() async =>
      mapList(listFrom(await _api.list(), const ['orders', 'items', 'data']), OpenOffer.fromJson);

  /// Ochiq takliflar: olingan/yopilganlar va hali rasmiylashtirilayotgan
  /// marketplace buyurtmalari ([preparingStatus]) tashlanadi;
  /// javob muddati bo'yicha tartiblanadi ([byDeadline]).
  Future<List<OpenOffer>> open() async => byDeadline((await all()).where(isOpen));

  /// Javob muddati yaqini oldin, muddatsizlari oxirida; teng bo'lsa server
  /// tartibi saqlanadi (web `SellerHome`: `confirmationDeadlineAt || "9"`).
  static List<OpenOffer> byDeadline(Iterable<OpenOffer> offers) {
    final rows = offers.indexed.toList()
      ..sort((a, b) {
        final x = a.$2.deadlineAt;
        final y = b.$2.deadlineAt;
        final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, o) in rows) o];
  }

  /// Backend holati: marketplace buyurtmasi hali rasmiylashtirilmoqda.
  static const preparingStatus = 'pending_payment';

  static bool isOpen(OpenOffer o) {
    final status = o.status.toLowerCase();
    final preparing = o.isMarketplace && status == preparingStatus;
    return !takenStatuses.contains(status) && !preparing;
  }

  Future<void> accept(String orderId) => _api.accept(orderId);

  /// Rad etish: kod + ixtiyoriy izoh (`other` uchun izoh majburiy — UI tekshiradi).
  Future<void> decline(String orderId, {required String reasonCode, String note = ''}) {
    final text = note.trim();
    return _api.decline(orderId, {
      'reason_code': reasonCode,
      if (text.isNotEmpty) 'reason_text': text,
      'reason': text.isNotEmpty ? text : reasonCode,
      if (text.isNotEmpty) 'note': text,
    });
  }
}
