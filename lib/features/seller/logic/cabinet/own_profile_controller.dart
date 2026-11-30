import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Kasbiy profil (`GET /lawyers/me`). Profil ekrani va tahrirlash ekrani
/// birgalikda ishlatadi.
final ownProfileProvider = AsyncNotifierProvider.autoDispose<OwnProfileController, OwnLawyerProfile>(
  OwnProfileController.new,
);

class OwnProfileController extends AsyncNotifier<OwnLawyerProfile> {
  @override
  Future<OwnLawyerProfile> build() => ref.read(sellerProfileRepositoryProvider).getMe();

  /// `PUT /lawyers/me`, keyin profil va kabinet qayta o'qiladi.
  /// Xato (422, `platform_contact_blocked`) chaqiruvchiga tashlanadi.
  Future<void> save(OwnLawyerInput input) async {
    final repo = ref.read(sellerProfileRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    await repo.save(input);
    if (ref.mounted) ref.invalidateSelf();
    await session.reloadSellerAccess();
  }
}
