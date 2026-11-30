import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_profile_api.dart';

/// Kasbiy profil: o'qish va saqlash.
class SellerProfileRepository {
  const SellerProfileRepository(this._api);

  final SellerProfileApi _api;

  Future<OwnLawyerProfile> getMe() async => OwnLawyerProfile.fromJson(dict(await _api.getMe()));

  /// Javob e'tiborsiz (web ham o'qimaydi).
  Future<void> save(OwnLawyerInput input) async {
    await _api.putMe(input.toJson());
  }
}
