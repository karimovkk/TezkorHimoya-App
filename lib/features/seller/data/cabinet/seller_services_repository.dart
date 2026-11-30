import 'dart:io' show Platform;

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_api.dart';

/// Sotuvchi xizmatlari: ro'yxat, holat va o'chirish (o'zi yoki egasi
/// rejimida a'zo — [ServiceScope]), marketplace sozlamasining `enabled`
/// kaliti, qoidalar va buyurtma qabul qilish.
class SellerServicesRepository {
  const SellerServicesRepository(this._api);

  final SellerServicesApi _api;

  Future<ManagedServices> listManaged({ServiceScope scope = ServiceScope.me}) async =>
      ManagedServices.fromJson(dict(await _api.listManaged(scope: scope)));

  Future<ManagedService> setStatus(String serviceId, String status, {ServiceScope scope = ServiceScope.me}) async =>
      ManagedService.fromJson(dict(await _api.setStatus(serviceId, status, scope: scope)));

  Future<void> remove(String serviceId, {ServiceScope scope = ServiceScope.me}) async {
    await _api.removeManaged(serviceId, scope: scope);
  }

  /// Marketplace sozlamasini yoqadi yoki o'chiradi (`{enabled}`). Backendda
  /// bu yo'l yo'q bo'lsa (405, 501 yoki kodsiz 404 — web
  /// `isConfigUnsupported`) null; boshqa xato tashlanadi.
  Future<ServiceConfig?> updateConfig(String serviceId, {required bool enabled}) async {
    try {
      final body = await _api.updateConfig(serviceId, {'enabled': enabled});
      return ServiceConfig.fromJson(dict(body), serviceId: serviceId);
    } on ApiError catch (e) {
      if (e.isRouteMissing && e.errorCode.isEmpty) return null;
      rethrow;
    }
  }

  /// Buyurtma qabul qilinyaptimi (`GET /lawyers/me/accepting-orders`):
  /// `enabled`, zaxirasi `accepting_orders`. Backendda bu yo'l bo'lmasa yoki
  /// javobda qiymat kelmasa — null (kalit ko'rsatilmaydi).
  Future<bool?> acceptingOrders() async {
    try {
      return acceptingOf(await _api.acceptingOrders());
    } on ApiError catch (e) {
      if (e.isRouteMissing && e.errorCode.isEmpty) return null;
      rethrow;
    }
  }

  /// Buyurtma qabul qilishni yoqadi yoki pauzaga qo'yadi (`PUT … {enabled}`).
  /// Javobdagi qiymat (kelmasa — so'ralgani) qaytadi.
  Future<bool> setAcceptingOrders(bool enabled) async => acceptingOf(await _api.setAcceptingOrders(enabled)) ?? enabled;

  /// Javobdan `enabled` (zaxirasi `accepting_orders`); bool bo'lmasa — null.
  static bool? acceptingOf(Object? body) {
    final d = dict(body);
    final v = d['enabled'] ?? d['accepting_orders'];
    return v is bool ? v : null;
  }

  /// Shu xizmatning qoidalari (`GET /marketplace/service-rules?service_id=`);
  /// bo'sh [serviceId] — umumiy darvoza ro'yxati (`service_id` siz).
  Future<ServiceRules> serviceRules(String serviceId) async =>
      ServiceRules.fromJson(await _api.serviceRules(serviceId: serviceId.trim()));

  /// Qoidani qabul qiladi (`POST /marketplace/service-rules/{id}/accept`,
  /// `{device}`). [device] berilmasa — [ruleDevice].
  Future<RuleAcceptance> acceptRule(String ruleId, {String? device}) async {
    final id = ruleId.trim();
    final label = (device ?? ruleDevice()).trim();
    final body = await _api.acceptServiceRule(id, device: label.isEmpty ? 'mobile' : label);
    return RuleAcceptance.fromJson(body, requestedId: id);
  }

  /// Qabul yoziladigan qurilma nomi — web'dagi "brauzer / tizim" o'rnida
  /// ilova va tizim (shaxsiy ma'lumotsiz): `Tezkor Himoya 1.0.0 / iOS`.
  static String ruleDevice() {
    final os = Platform.isIOS
        ? 'iOS'
        : Platform.isAndroid
        ? 'Android'
        : Platform.operatingSystem;
    return 'Tezkor Himoya ${Env.appVersion} / $os';
  }
}
