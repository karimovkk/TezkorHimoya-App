import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_account.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_account_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_account_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';

/// Hisob yozuvi va ommaviy profil ombori (yagona `ApiClient` orqali).
final sellerAccountRepositoryProvider = Provider<SellerAccountRepository>(
  (ref) => SellerAccountRepository(SellerAccountApi(ref.watch(apiClientProvider))),
);

/// Sotuvchining hisob yozuvi (`GET /clients/me`): Profil tabidagi rasm va
/// "Profilni tahrirlash"dagi ism (F.I.Sh.), e-pochta va rasm.
final sellerAccountProvider = AsyncNotifierProvider.autoDispose<SellerAccountController, SellerAccount>(
  SellerAccountController.new,
);

class SellerAccountController extends AsyncNotifier<SellerAccount> {
  @override
  Future<SellerAccount> build() {
    // Boshqa foydalanuvchi kirsa, eski yozuv ko'rsatilmasin; chiqish paytida tokensiz so'rov yo'q.
    final uid = ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    if (uid == null) return Completer<SellerAccount>().future;
    return ref.read(sellerAccountRepositoryProvider).account();
  }

  /// `PUT /clients/me` — faqat o'zgargan maydonlar (web `updateClientProfile`:
  /// ism, e-pochta, rasm). Keyin sessiyadagi foydalanuvchi (`/auth/me`) va shu
  /// yozuv qayta o'qiladi. Xato bo'lsa [ApiError] tashlanadi (422 — maydon
  /// xatolari: `name`, `email`, `avatar_url`).
  Future<void> save({String? name, String? email, String? avatarUrl}) async {
    if (name == null && email == null && avatarUrl == null) return;
    final session = ref.read(sessionProvider.notifier);
    await ref.read(sellerAccountRepositoryProvider).updateAccount(name: name, email: email, avatarUrl: avatarUrl);
    try {
      await session.refreshUser();
    } catch (_) {
      // Sessiya keyinroq yangilanadi — saqlash baribir muvaffaqiyatli.
    }
    if (ref.mounted) ref.invalidateSelf();
  }
}

/// "Mijozlar sizni qanday ko'radi" ma'lumoti: [profile] — mijoz ko'radigan
/// karta; [listed] — profil mijozlar ro'yxatida bor (ommaviy javob keldi va
/// tasdiqlangan). Ro'yxatda yo'q bo'lsa (404/403 yoki tasdiqlanmagan) — o'z
/// kasbiy profilidan yasalgan ko'rinish va izoh.
class PublicProfileView {
  const PublicProfileView({required this.profile, required this.listed});

  final PublicProfile profile;
  final bool listed;
}

/// Ommaviy profil (`GET /marketplace/lawyers/{userId}` va `.../services`,
/// web `MarketplacePreview` kabi — foydalanuvchi id si bilan). 404/403 —
/// hali ro'yxatda yo'q: `GET /lawyers/me` dan yasalgan ko'rinish.
final publicProfileProvider = FutureProvider.autoDispose<PublicProfileView>((ref) async {
  final user = ref.watch(sessionProvider.select((s) => s.user));
  if (user == null) return Completer<PublicProfileView>().future;
  try {
    final p = await ref.read(sellerAccountRepositoryProvider).publicProfile(user.id);
    return PublicProfileView(profile: p, listed: p.verified);
  } on ApiError catch (e) {
    if (e.status != 404 && e.status != 403) rethrow;
  }
  final own = await ref.watch(ownProfileProvider.future);
  final cabinet = ref.read(sessionCabinetProvider);
  final name = [
    own.name,
    cabinet?.profile.name ?? '',
    user.name,
  ].firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
  return PublicProfileView(
    profile: PublicProfile.fromOwn(own, name: name.trim(), advocate: user.appRole == AppRole.advocate),
    listed: false,
  );
});
