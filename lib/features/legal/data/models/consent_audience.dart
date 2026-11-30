import 'package:tezkor_himoya_app/core/session/app_user.dart';

/// Hujjat kim uchun: mijoz, yurist, advokat yoki xodim.
///
/// Web manbasi: `ConsentAudience` (`law/lib/services/backend.ts`).
enum ConsentAudience {
  client,
  lawyer,
  advocate,
  staff;

  /// Kirgan foydalanuvchi uchun. Xodimlar ilovadan foydalanmaydi (`/use-web`),
  /// shuning uchun ular uchun null.
  static ConsentAudience? ofUser(AppUser user) => switch (user.appRole) {
        AppRole.client => ConsentAudience.client,
        AppRole.lawyer => ConsentAudience.lawyer,
        AppRole.advocate => ConsentAudience.advocate,
        AppRole.staff => null,
      };
}
