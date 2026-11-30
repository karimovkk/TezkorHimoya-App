import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';

/// `GET /urgent-advokat/requests/{id}` kaliti: holat o'zgarsa qayta so'raladi.
typedef UrgentRemoteKey = ({String id, String status});

/// Bitta yozuv serverdan. Mijoz uchun ishonchsiz (report urgent-9), shuning
/// uchun xatosi ekranga chiqmaydi — faqat ro'yxatda yo'q yozuv uchun.
final urgentRequestRemoteProvider =
    AsyncNotifierProvider.autoDispose.family<UrgentRequestRemoteController, UrgentRequest, UrgentRemoteKey>(
  UrgentRequestRemoteController.new,
);

class UrgentRequestRemoteController extends AsyncNotifier<UrgentRequest> {
  UrgentRequestRemoteController(this.key);

  final UrgentRemoteKey key;

  @override
  Future<UrgentRequest> build() => ref.read(urgentRepositoryProvider).request(key.id);
}

/// So'rov tafsiloti. Asos — `/me` ro'yxatidagi qator (to'liq yozuv); unda
/// `lifecycle` yoki `rating` bo'lmasa, `GET /{id}` dan to'ldiriladi.
/// Qator ro'yxatda bo'lmasa — `GET /{id}` (404 → "topilmadi").
final urgentRequestProvider =
    NotifierProvider.autoDispose.family<UrgentRequestController, AsyncValue<UrgentRequest>, String>(
  UrgentRequestController.new,
);

class UrgentRequestController extends Notifier<AsyncValue<UrgentRequest>> {
  UrgentRequestController(this.requestId);

  final String requestId;

  @override
  AsyncValue<UrgentRequest> build() {
    final list = ref.watch(myUrgentRequestsProvider);
    final rows = list.value;
    UrgentRequest? row;
    for (final r in rows ?? const <UrgentRequest>[]) {
      if (r.id == requestId) row = r;
    }
    if (row != null) {
      final fresh = ref.watch(urgentRequestRemoteProvider((id: requestId, status: row.status))).value;
      return AsyncData(fresh == null ? row : row.withDetailsFrom(fresh));
    }
    if (rows == null) {
      final error = list.error;
      if (error != null) return AsyncError(error, list.stackTrace ?? StackTrace.current);
      return const AsyncLoading();
    }
    return ref.watch(urgentRequestRemoteProvider((id: requestId, status: '')));
  }

  /// Tortib yangilash / "Qayta urinish".
  Future<void> refresh() async {
    ref.invalidate(urgentRequestRemoteProvider);
    await ref.read(myUrgentRequestsProvider.notifier).refresh();
  }
}
