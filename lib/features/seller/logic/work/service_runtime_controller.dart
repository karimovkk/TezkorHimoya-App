import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';

/// `runtime-configuration` kaliti: xizmat va joy ([OrderTiming.placementOf]).
typedef RuntimeKey = ({String serviceId, String placement});

/// Javob shuncha vaqt xotirada turadi (web `RUNTIME_TTL_MS`): sahifa qayta
/// ochilsa so'rov qaytarilmaydi; xato javob saqlanmaydi.
const serviceRuntimeTtl = Duration(minutes: 5);

/// Xizmatning ish vaqtidagi sozlamasi:
/// `GET /marketplace/services/{id}/runtime-configuration?placement=…` —
/// muddat, hujjat shabloni va ijrochi qoidalari. Olingan
/// paytdan 5 daqiqa saqlanadi.
///
/// Web: `getRuntimeConfig` (`law/lib/services/marketRuntime.ts`).
final serviceRuntimeProvider = FutureProvider.autoDispose.family<ServiceRuntime, RuntimeKey>((ref, key) async {
  final r = await ref.watch(sellerOrdersRepositoryProvider).runtime(key.serviceId, key.placement);
  if (ref.mounted) {
    final link = ref.keepAlive();
    final timer = Timer(serviceRuntimeTtl, link.close);
    ref.onDispose(timer.cancel);
  }
  return r;
});

/// Buyurtma xizmatining sozlamasi — bosqichiga mos joy bilan
/// ([OrderTiming.placementOf]). Xizmat yo'q yoki so'rov xato bersa — null:
/// qoidalar, buyurtma hujjati va "hozir boshlasangiz" taxmini chiqmaydi,
/// sahifa buzilmaydi.
///
/// Web: `useOrderDetail.ts` (`getRuntimeConfig(serviceId, placementOf(phase))`).
final orderRuntimeProvider = FutureProvider.autoDispose.family<ServiceRuntime?, String>((ref, orderId) async {
  final key = await ref.watch(
    sellerOrderProvider(orderId)
        .selectAsync((o) => (serviceId: o.serviceId, placement: OrderTiming.placementOf(marketPhaseOf(o)))),
  );
  if (key.serviceId.isEmpty) return null;
  try {
    return await ref.watch(serviceRuntimeProvider(key).future);
  } catch (_) {
    return null;
  }
});
