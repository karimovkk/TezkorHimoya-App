import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/home/data/home_repository.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_order_events.dart';

/// "Jarayondagi ishlar": yakunlanmagan marketplace buyurtmalari (yangisi birinchi).
///
/// Bosh sahifa tabda doim tirik turadi, shuning uchun ro'yxat buyurtma
/// hodisalarida (socket) va sahifa yana ko'ringanda (`HomeScreen`) qayta
/// o'qiladi — web uni har ochilishda o'qiydi.
final homeActiveOrdersProvider = FutureProvider.autoDispose<List<HomeOrder>>((ref) {
  refreshOnHomeOrderEvents(ref);
  return ref.read(homeRepositoryProvider).activeOrders();
});

// 4 qadamli chiziq uchun qadam — `HomeOrder.step` (Buyurtmalar bilan bitta jadval:
// `core/utils/case_step.dart`, 2026-11-20).
