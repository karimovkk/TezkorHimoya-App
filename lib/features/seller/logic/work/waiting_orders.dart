import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Buyurtmaga javob yuborilgach (server uni qabul qilmasa ham — masalan,
/// muddat o'tgan yoki boshqasi olgan) yoki javob kutayotganlar o'zgargani
/// haqida hodisa kelganda kabinet qayta o'qiladi: "Yangi buyurtmalar",
/// "Buyurtmalar" nishoni va javob muddati Live Activity'si darhol yangilanadi.
/// Xato jim — keyingi yangilash tuzatadi.
///
/// Alohida faylda: javob kontrolleri ham, Live Activity kuzatuvchisi ham
/// chaqiradi (import aylanasi bo'lmasin).
void refreshWaitingOrders(Ref ref) {
  if (!ref.mounted) return;
  ref.read(sessionProvider.notifier).reloadSellerAccess().ignore();
}
