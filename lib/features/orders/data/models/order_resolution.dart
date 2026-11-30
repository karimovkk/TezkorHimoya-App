import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/order_resolution_offer.dart';

/// Ijrochi rad etgan yoki 30 daqiqada javob bermagan buyurtma bo'yicha
/// call-markaz qarori (`resolution`): mijozga taklif va buyurtmani yopish
/// holati. Tanlov faqat server [canChoose] desa ko'rsatiladi.
///
/// Web: `resolutionOf` (`law/lib/services/resolution.ts`).
class OrderResolution {
  const OrderResolution({required this.offer, required this.closing, required this.canChoose, this.updatedAt});

  final OrderResolutionOffer? offer;

  /// Operator buyurtmani yopmoqda yoki yopdi (backend yozuvi bor).
  final bool closing;
  final bool canChoose;

  /// Yopish yozuvi oxirgi yangilangan vaqt.
  final DateTime? updatedAt;

  /// Bo'sh obyekt yoki taklif, yopish yozuvi va `can_choose` yo'q bo'lsa — null.
  static OrderResolution? tryParse(Object? v) {
    final d = dict(v);
    if (d.isEmpty) return null;
    final offer = OrderResolutionOffer.tryParse(d['offer']);
    final close = dict(d['refund']);
    final closing =
        str(close['status'] ?? close['refund_status']).isNotEmpty || str(close['request_id'] ?? close['id']).isNotEmpty;
    if (offer == null && !closing && d['can_choose'] != true) return null;
    return OrderResolution(
      offer: offer,
      closing: closing,
      canChoose: d['can_choose'] == true,
      updatedAt: closing ? dateOf(close['updated_at']) : null,
    );
  }
}
