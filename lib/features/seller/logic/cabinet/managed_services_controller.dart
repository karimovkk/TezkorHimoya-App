import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/config_sync.dart';

/// Tasdiqlangan sotuvchining xizmatlari (`/lawyers/me/services/manage`).
/// Amallar xatoni chaqiruvchiga tashlaydi (UI `ServiceError.of` bilan o'qiydi).
///
/// Xizmatning marketplace sozlamasidagi `enabled` alohida kalit: har holat
/// o'zgarishida u ham moslanadi (web `ServiceManager.changeStatus`). Backendda
/// bu sozlama bo'lmasa — o'tkazib yuboriladi.
final managedServicesProvider = AsyncNotifierProvider.autoDispose<ManagedServicesController, ManagedServices>(
  ManagedServicesController.new,
);

/// Tashkilot egasi rejimida a'zoning xizmatlari (web `ServiceManager scope={org}`,
/// `/organizations/{org}/members/{m}/services/*`). Sozlama va qoidalar bu
/// rejimda yo'q: ularni a'zo o'zi qabul qiladi (web `self`).
final memberServicesProvider = AsyncNotifierProvider.autoDispose
    .family<ManagedServicesController, ManagedServices, ServiceScope>(ManagedServicesController.new);

/// [scope] bo'yicha provayder: o'zimniki — [managedServicesProvider], a'zoniki —
/// [memberServicesProvider].
AsyncNotifierProvider<ManagedServicesController, ManagedServices> servicesProviderFor(ServiceScope scope) =>
    scope.isMe ? managedServicesProvider : memberServicesProvider(scope);

class ManagedServicesController extends AsyncNotifier<ManagedServices> {
  ManagedServicesController([this.scope = ServiceScope.me]);

  final ServiceScope scope;

  /// Sozlama va qoidalar faqat sotuvchining o'zida.
  bool get _self => scope.isMe;

  @override
  Future<ManagedServices> build() => ref.read(sellerServicesRepositoryProvider).listManaged(scope: scope);

  void _apply(ManagedServices Function(ManagedServices current) change) {
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(change(current));
  }

  /// Holatni o'zgartiradi. Yoqishdan oldin sozlama yoqiladi (qoidalar qabul
  /// qilinmagan bo'lsa server rad etadi va holat o'zgarmaydi); pauza yoki
  /// o'chirishdan keyin sozlama o'chiriladi. Egasi rejimida — faqat holat.
  Future<ConfigSync> setStatus(String serviceId, String status) async {
    final repo = ref.read(sellerServicesRepositoryProvider);
    if (!_self) {
      final item = await repo.setStatus(serviceId, status, scope: scope);
      _apply((s) => s.replace(item));
      return ConfigSync.ok;
    }
    if (status == ServiceStatuses.active) {
      final cfg = await repo.updateConfig(serviceId, enabled: true);
      if (cfg != null && cfg.rulesPending) return ConfigSync.rulesRequired;
      try {
        final item = await repo.setStatus(serviceId, status);
        _apply((s) => s.replace(item));
      } catch (_) {
        // Holat saqlanmadi — yoqilgan sozlama ham qaytariladi.
        if (cfg != null) repo.updateConfig(serviceId, enabled: false).ignore();
        rethrow;
      }
      return ConfigSync.ok;
    }
    final item = await repo.setStatus(serviceId, status);
    _apply((s) => s.replace(item));
    try {
      await repo.updateConfig(serviceId, enabled: false);
      return ConfigSync.ok;
    } catch (e) {
      return ConfigSync(ConfigSyncStatus.failed, e);
    }
  }

  Future<void> remove(String serviceId) async {
    await ref.read(sellerServicesRepositoryProvider).remove(serviceId, scope: scope);
    _apply((s) => s.remove(serviceId));
  }

  /// Xizmat qoidalari qabul qilingach (2026-11-21, ilovada qabul qilish):
  /// ro'yxat serverdan qayta o'qiladi — backend qoidalar qabul qilingach avval
  /// faol bo'lgan xizmatlarni o'zi tiklaydi (web `rulesGate.ts`). Yuqoridagi
  /// holat zanjiriga tegmaydi.
  Future<void> rulesAccepted() async {
    if (!ref.mounted) return;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Xato holatini ro'yxatning o'zi ko'rsatadi.
    }
  }
}
