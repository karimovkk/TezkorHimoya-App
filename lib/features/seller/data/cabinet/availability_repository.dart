import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/availability_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_availability.dart';

/// Ish vaqti: o'qish va saqlash.
class AvailabilityRepository {
  const AvailabilityRepository(this._api);

  final AvailabilityApi _api;

  Future<SellerAvailability> get() async => SellerAvailability.fromJson(dict(await _api.get()));

  /// Saqlangan holat (javob GET bilan bir xil shaklda).
  Future<SellerAvailability> save(SellerAvailability value) async =>
      SellerAvailability.fromJson(dict(await _api.put(value.toJson())));
}
