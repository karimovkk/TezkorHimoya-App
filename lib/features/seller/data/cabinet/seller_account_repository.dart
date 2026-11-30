import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_account.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_account_api.dart';

/// Hisob yozuvi (ism, e-pochta, rasm) va ommaviy profil.
class SellerAccountRepository {
  const SellerAccountRepository(this._api);

  final SellerAccountApi _api;

  Future<SellerAccount> account() async => SellerAccount.fromJson(dict(await _api.getAccount()));

  /// Faqat berilgan maydonlar yuboriladi ([avatarUrl] '' — rasmni olib
  /// tashlaydi, [email] '' — e-pochtani o'chiradi; web `updateClientProfile`).
  Future<void> updateAccount({String? name, String? email, String? avatarUrl}) async {
    await _api.updateAccount({'name': ?name, 'email': ?email, 'avatar_url': ?avatarUrl});
  }

  /// Ommaviy profil va xizmatlar parallel o'qiladi (web `MarketplacePreview`);
  /// xizmatlar so'rovi bo'sh yoki xato bo'lsa — profil ichidagilari.
  /// Profilning xatosi (404 — hali ro'yxatda yo'q) chaqiruvchiga tashlanadi.
  Future<PublicProfile> publicProfile(String userId) async {
    final services = _api
        .publicServices(userId)
        .then<List<PublicService>>(
          (raw) => mapList(
            listFrom(raw, const ['items', 'services', 'data']),
            PublicService.fromJson,
          ).where((s) => s.id.isNotEmpty).toList(),
        )
        .catchError((Object _) => const <PublicService>[]);
    final profile = dict(await _api.publicProfile(userId));
    final own = await services;
    return PublicProfile.fromJson(profile, services: own.isEmpty ? null : own);
  }
}
