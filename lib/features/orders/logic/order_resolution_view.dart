import 'dart:math';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';

/// Mijoz tanlovi: ilovada faqat boshqa mutaxassis.
abstract final class ResolutionChoice {
  static const reassign = 'reassign';
}

/// Operator taklifidagi buyurtmani yopish yo'li (backend so'zi): mijoz tanlagan bo'lsa — buyurtma yopilmoqda.
const _closeChoice = 'refund';

/// Panel ko'rinishi.
enum ResolutionMode { choose, closed, reassign, expired, working }

/// Operator buyurtmani yopayotgan yoki yopgan holatlar.
const resolutionClosingStatuses = {'refund_pending', 'refunded'};

/// Yangi mutaxassis hali qidirilmoqda: buyurtmada avvalgi ijrochi nomi
/// qolgan bo'lishi mumkin, uni yangisi deb ko'rsatmaymiz.
const resolutionAssigningStatuses = {
  'resolution_required',
  'sent_to_seller',
  'seller_selection',
  'awaiting_seller',
  'awaiting_seller_acceptance',
  'pending_assignment',
  'reassigning',
};

/// Taklif yopilgan yoki tanlov allaqachon qilingan: xato emas, buyurtma
/// qayta o'qiladi.
const resolutionClosedCodes = {
  'assignment_escalation_closed',
  'resolution_offer_closed',
  'resolution_already_selected',
};

/// Call-markaz qarori panelining holati (web: `ResolutionPanel`).
class ResolutionView {
  const ResolutionView({
    required this.involved,
    required this.canChoose,
    required this.chosen,
    required this.mode,
    required this.newSeller,
  });

  /// Panel umuman kerakmi.
  final bool involved;

  /// Tanlov tugmasi ko'rsatiladimi.
  final bool canChoose;

  /// Qilingan tanlov ('' — hali yo'q).
  final String chosen;
  final ResolutionMode mode;

  /// Tanlangan yangi mutaxassis (faqat u qabul qilgach; '' — hali yo'q).
  final String newSeller;

  bool get closed => mode == ResolutionMode.closed;

  /// [sent] — shu ekranda yuborilgan tanlov (server tasdiqlaguncha tugma
  /// qaytmaydi); [refused] — server 403 bilan rad etgan.
  factory ResolutionView.of(MarketOrder o, {String sent = '', bool refused = false}) {
    final r = o.resolution;
    final offer = r?.offer;
    final picked = offer?.selectedChoice ?? '';
    final chosen = sent.isNotEmpty ? sent : (picked == ResolutionChoice.reassign ? picked : '');
    final closing = resolutionClosingStatuses.contains(o.status) || (r?.closing ?? false) || picked == _closeChoice;
    final canChoose =
        (r?.canChoose ?? false) &&
        offer != null &&
        offer.options.contains(ResolutionChoice.reassign) &&
        chosen.isEmpty &&
        !closing &&
        !refused;
    final mode = canChoose
        ? ResolutionMode.choose
        : closing
        ? ResolutionMode.closed
        : chosen == ResolutionChoice.reassign
        ? ResolutionMode.reassign
        : offer?.status == 'expired'
        ? ResolutionMode.expired
        : ResolutionMode.working;
    final newSeller =
        chosen == ResolutionChoice.reassign &&
            o.lawyerName.isNotEmpty &&
            !awaitingSeller(o) &&
            !resolutionAssigningStatuses.contains(o.status)
        ? o.lawyerName
        : '';
    return ResolutionView(
      involved: r != null || o.status == 'resolution_required' || closing,
      canChoose: canChoose,
      chosen: chosen,
      mode: mode,
      newSeller: newSeller,
    );
  }
}

/// So'rov serverga yetgan bo'lishi mumkin, javobi yo'qoldi (tarmoq): o'sha
/// so'rov o'sha kalit bilan, o'zgartirilmasdan qayta yuboriladi.
bool isIdempotencyLost(Object? e) => e is ApiError ? e.status == 0 : e != null;

/// Yangi `Idempotency-Key` (UUID v4 ko'rinishida).
String newIdempotencyKey([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
