import '../network/json_read.dart';

/// Ilovadagi rol. Backend `role` → [roleFromBackend].
enum AppRole { client, lawyer, advocate, staff }

/// `client` → mijoz, `yurist` → yurist, `advokat`/`advokat_tashkiloti` →
/// advokat, boshqa hammasi (admin, call_center, ...) → xodim (`/use-web`).
AppRole roleFromBackend(String role) {
  switch (role.trim().toLowerCase()) {
    case 'client':
      return AppRole.client;
    case 'yurist':
      return AppRole.lawyer;
    case 'advokat':
    case 'advokat_tashkiloti':
      return AppRole.advocate;
    default:
      return AppRole.staff;
  }
}

/// Bu rollar uchun 2FA majburiy (o'chirib bo'lmaydi, TOTP'ga almashtirsa bo'ladi).
bool isTwoFactorMandatoryRole(String role) {
  final r = role.trim().toLowerCase();
  if (r.isEmpty || r == 'client') return false;
  return true; // yurist, advokat, advokat_tashkiloti va barcha xodimlar
}

/// `GET /auth/me` foydalanuvchisi. Login/2FA/register javobida `user` ichida
/// (yoki top-level'da) keladi.
class AppUser {
  const AppUser({
    required this.id,
    required this.lexgoId,
    required this.role,
    required this.roles,
    required this.permissions,
    required this.name,
    required this.phone,
    required this.region,
    required this.accountStatus,
    required this.twoFactorEnabled,
    required this.twoFactorMethod,
    required this.twoFactorRequired,
    required this.telegramLinked,
    required this.raw,
  });

  final String id;
  final String lexgoId;

  /// Backend asosiy roli (`client`, `yurist`, `advokat`, `advokat_tashkiloti`, ...).
  final String role;
  final List<String> roles;
  final List<String> permissions;
  final String name;

  /// E.164: `+998901234567`. Ekranda faqat egasiga to'liq ko'rinadi.
  final String phone;
  final String region;

  /// `active` (standart) yoki `pending` (tasdiqlanmagan advokat/yurist).
  final String accountStatus;
  final bool twoFactorEnabled;

  /// `telegram` | `sms` | `totp` | ''.
  final String twoFactorMethod;
  final bool twoFactorRequired;
  final bool telegramLinked;

  /// Asl JSON (keshlash uchun).
  final Map<String, dynamic> raw;

  AppRole get appRole => roleFromBackend(role);
  bool get isClient => appRole == AppRole.client;
  bool get isSeller => appRole == AppRole.lawyer || appRole == AppRole.advocate;
  bool get isPending => accountStatus == 'pending';

  /// Yopilgan hisob holatlari (himoya ro'yxati, shartnoma emas).
  bool get isClosed => const {
        'deleted', 'suspended', 'blocked', 'disabled', 'deactivated', 'banned', 'rejected', 'archived',
      }.contains(accountStatus);

  /// 2FA majburiymi: faqat rollarga qaraladi (web `requiresTwoFactor`).
  /// `two_factor_required` ma'nosi tasdiqlanmagan, shuning uchun ishlatilmaydi.
  bool get twoFactorMandatory =>
      isTwoFactorMandatoryRole(role) || roles.any(isTwoFactorMandatoryRole);

  /// `*` — barcha ruxsatlar.
  bool can(String permission) => permissions.contains('*') || permissions.contains(permission);

  factory AppUser.fromJson(Map<String, dynamic> j) {
    final tf = dict(j['two_factor']);
    final tg = dict(j['telegram']);
    return AppUser(
      id: str(pick(j, const ['id', 'user_id'])),
      lexgoId: str(pick(j, const ['lexgo_id', 'lexgoId'])),
      role: str(j['role']).trim().toLowerCase(),
      roles: strList(j['roles']),
      permissions: strList(j['permissions']),
      name: str(j['name']).trim(),
      phone: str(j['phone']).trim(),
      region: str(j['region']).trim(),
      accountStatus: (strOrNull(pick(j, const ['account_status', 'status'])) ?? 'active').toLowerCase(),
      twoFactorEnabled: boolOf(pick(j, const ['two_factor_enabled', 'twofa_enabled']) ?? tf['enabled']),
      twoFactorMethod: str(pick(j, const ['two_factor_method']) ?? tf['method']).toLowerCase(),
      twoFactorRequired: boolOf(
        pick(j, const ['two_factor_required', 'two_factor_mandatory']) ?? pick(tf, const ['required', 'mandatory']),
      ),
      telegramLinked: boolOf(pick(j, const ['telegram_linked', 'is_telegram_linked', 'telegram_connected'])) ||
          strOrNull(j['telegram_chat_id']) != null ||
          boolOf(tg['linked']) ||
          strOrNull(tg['chat_id']) != null,
      raw: j,
    );
  }
}
