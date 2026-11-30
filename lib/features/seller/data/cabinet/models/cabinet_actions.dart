import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kabinetdagi `available_actions`. Backend sanamagan amal umumiy ruxsat
/// darajasiga ergashadi (`!limited_access`).
class CabinetActions {
  const CabinetActions({required this.acceptOrders, required this.secureChat, required this.calls});

  /// Yangi buyurtmalarni qabul qilish.
  final bool acceptOrders;

  /// Maxfiy chat (xabarlar).
  final bool secureChat;

  /// Qo'ng'iroqlar.
  final bool calls;

  factory CabinetActions.fromJson(Object? raw, {required bool limited}) {
    final a = dict(raw);
    bool allowed(String key) => a[key] == null ? !limited : boolOf(a[key]);
    return CabinetActions(
      acceptOrders: allowed('accept_orders'),
      secureChat: allowed('secure_chat'),
      calls: allowed('calls'),
    );
  }

  /// Yopiq amallar (backend kalitlari): `accept_orders`, `secure_chat`, `calls`.
  List<String> get blocked => [if (!acceptOrders) 'accept_orders', if (!secureChat) 'secure_chat', if (!calls) 'calls'];
}
