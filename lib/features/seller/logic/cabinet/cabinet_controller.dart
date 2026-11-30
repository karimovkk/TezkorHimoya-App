import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';

/// Kabinet ekrani ma'lumoti. Manba — sessiyadagi `GET /lawyers/me/cabinet`
/// (pastki menyu ham shuni yangilaydi), shuning uchun sessiya yangilansa,
/// ekran ham yangilanadi.
final cabinetProvider = AsyncNotifierProvider.autoDispose<CabinetController, CabinetData>(CabinetController.new);

/// Sessiyadagi kabinet (so'rovsiz). Profil bo'limi tasdiq holatini kabinet
/// bilan bir xil o'qishi uchun (`profile.*` zaxira kalitlari bilan).
/// Kabinet hali yuklanmagan bo'lsa — null.
final sessionCabinetProvider = Provider.autoDispose<CabinetData?>((ref) {
  final seller = ref.watch(sessionProvider.select((s) => s.seller));
  return seller == null ? null : CabinetData.fromJson(seller.raw);
});

class CabinetController extends AsyncNotifier<CabinetData> {
  @override
  Future<CabinetData> build() async {
    final seller = ref.watch(sessionProvider.select((s) => s.seller));
    if (seller != null) return CabinetData.fromJson(seller.raw);
    // Haqiqiy xato (500, 403, tarmoq...) ekranga yetib boradi.
    final fresh = await ref.read(sessionProvider.notifier).reloadSellerAccess(throwOnError: true);
    // null — sessiyada sotuvchi yo'q (chiqilgan yoki boshqa rol).
    if (fresh == null) throw StateError('seller session missing');
    return CabinetData.fromJson(fresh.raw);
  }

  /// Serverdan qayta o'qiydi (pull-to-refresh, ekran ochilganda).
  /// Xato chaqiruvchiga tashlanadi (eskirgan kabinet jim qolmasin).
  Future<void> refresh() async {
    await ref.read(sessionProvider.notifier).reloadSellerAccess(throwOnError: true);
  }
}
