import '../network/json_read.dart';

/// Advokat/yurist kabineti holati: `GET /lawyers/me/cabinet`.
///
/// Tasdiqlanmagan (pending) sotuvchi bloklanmaydi: kabinet 200 va
/// `limited_access: true` qaytaradi. Cheklangan rejimda faqat kabinet
/// (onboarding), profil, bildirishnomalar, sozlamalar va (faqat yurist
/// uchun) xizmatlar ochiq.
class SellerAccess {
  const SellerAccess({
    required this.limitedAccess,
    required this.limitedReason,
    required this.acceptOrders,
    required this.secureChat,
    required this.calls,
    required this.raw,
  });

  final bool limitedAccess;
  final String limitedReason;

  /// `available_actions.accept_orders` — yangi buyurtmalarni olish.
  final bool acceptOrders;

  /// `available_actions.secure_chat` — xabarlar.
  final bool secureChat;

  /// `available_actions.calls` — qo'ng'iroqlar.
  final bool calls;

  // Tasdiqlash holatini kabinet ekrani o'zi o'qiydi (`profile.*` zaxira
  // kalitlari bilan) — bu yerda faqat kirish huquqlari.

  /// To'liq kabinet javobi (statistika, profil, yangi buyurtmalar).
  final Map<String, dynamic> raw;

  factory SellerAccess.fromJson(Map<String, dynamic> j) {
    final actions = dict(j['available_actions']);
    final limited = boolOf(j['limited_access']);
    // Amal ko'rsatilmagan bo'lsa, umumiy ruxsat darajasiga qaraladi.
    bool action(String key) => actions.containsKey(key) ? boolOf(actions[key]) : !limited;
    return SellerAccess(
      limitedAccess: limited,
      limitedReason: str(j['limited_reason']),
      acceptOrders: action('accept_orders'),
      secureChat: action('secure_chat'),
      calls: action('calls'),
      raw: j,
    );
  }

  /// Javob kutayotgan yangi buyurtmalar soni — "Buyurtmalar" tabi nishoni
  /// (2026-11-20; navbat yuklanguncha shu son). 2026-11-23 dan kabinetning o'z
  /// `new_orders_count` i (`sent_to_seller`, muddati o'tmaganlar) bo'lsa — u.
  /// Bo'lmasa (eski backend) kabinetdagi `new_orders` (yoki uning
  /// `orders|items|data` ro'yxati), sotuvchiga hali yuborilmagan marketplace
  /// buyurtmalarisiz ([notSentToSeller]). Tasdiqlanmagan hisobda 0 (tab qulf).
  int get pendingAnswerCount {
    if (limitedAccess) return 0;
    final server = newOrdersCount;
    if (server != null) return server;
    var n = 0;
    for (final row in listFrom(raw['new_orders'], const ['orders', 'items', 'data'])) {
      if (row is! Map) continue;
      if (!notSentToSeller(dict(row))) n++;
    }
    return n;
  }

  /// `new_orders_count` (2026-11-23): `sent_to_seller` holatidagi, javob
  /// muddati o'tmagan buyurtmalar. null — kabinetda yo'q (eski backend).
  int? get newOrdersCount {
    final v = raw['new_orders_count'];
    if (v is num) return v < 0 ? 0 : v.toInt();
    if (v is String) {
      final n = int.tryParse(v.trim());
      if (n != null) return n < 0 ? 0 : n;
    }
    return null;
  }

  /// Kabinetdagi yangi buyurtma sotuvchiga hali yuborilmaganmi (ko'rsatilmaydi):
  /// `source` (yoki `details.marketplace`) marketplace va holati mijoz
  /// tomonida hali rasmiylashtirilmagan.
  static bool notSentToSeller(Map<String, dynamic> order) {
    final details = dict(order['details']);
    final source = order['source'] ?? (details['marketplace'] == true ? 'marketplace' : null);
    return str(source) == 'marketplace' && str(order['status']).toLowerCase() == 'pending_payment';
  }
}
