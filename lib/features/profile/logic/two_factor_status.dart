import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// 2FA holati: yoqilganmi va usul (`totp`, aks holda bir martalik kod).
typedef TwoFactorStatus = ({bool enabled, String method});

/// Ekrandagi 2FA holati (profil tabi va Xavfsizlik ekrani): sessiyadagi
/// foydalanuvchi (`/auth/me`), uning ustidan esa hali qayta o'qilmagan lokal
/// o'zgarish ([twoFactorPatchProvider]). Kirilmagan bo'lsa — null.
final twoFactorStatusProvider = Provider.autoDispose<TwoFactorStatus?>((ref) {
  final user = ref.watch(sessionProvider.select((s) => s.user));
  if (user == null) return null;
  return ref.watch(twoFactorPatchProvider) ?? (enabled: user.twoFactorEnabled, method: user.twoFactorMethod);
});

/// Serverda bajarilgan, lekin `/auth/me` hali qaytarmagan 2FA o'zgarishi
/// (web ham sessiyani lokal yangilaydi: `update({twoFactorEnabled, twoFactorMethod})`).
/// keepAlive: Xavfsizlik ekrani yopilgach ham (`/auth/me` o'qilmagan bo'lsa)
/// profil tabi yangi holatni ko'rsatadi. Sessiyadagi foydalanuvchi almashganda
/// (`/auth/me` muvaffaqiyatli qayta o'qildi, chiqish yoki kirish) tashlanadi —
/// keyin server qiymati ko'rsatiladi.
final twoFactorPatchProvider =
    NotifierProvider<TwoFactorPatchController, TwoFactorStatus?>(TwoFactorPatchController.new);

class TwoFactorPatchController extends Notifier<TwoFactorStatus?> {
  @override
  TwoFactorStatus? build() {
    ref.listen(sessionProvider.select((s) => s.user), (_, _) => state = null);
    return null;
  }

  /// Joriy foydalanuvchi uchun yangi holat (amal serverda bajarilgandan keyin).
  void apply({required bool enabled, required String method}) {
    if (ref.read(sessionProvider).user == null) return;
    state = (enabled: enabled, method: method);
    // Sessiya va keshdagi foydalanuvchini ham yangilaymiz: ilova qayta
    // ochilganda ham yangi holat ko'rinsin (`/auth/me` o'qilmaguncha).
    ref.read(sessionProvider.notifier).patchUser({
      'two_factor_enabled': enabled,
      'two_factor_method': enabled ? method : '',
    });
  }
}
