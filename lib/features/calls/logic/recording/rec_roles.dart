import 'dart:convert';

import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';

/// Kim yozib olishga ruxsat beradi (web `CallRoom.tsx`: `isApprover`).
///
/// LiveKit token metama'lumotida backend roli bor (`{"role": "advokat"}`):
/// bo'sh bo'lmasa — u hal qiladi (`client` emas → ruxsat beruvchi). Ilovada
/// mijoz ko'pincha qo'ng'iroqni o'zi boshlaydi (tashkilotchi), shuning uchun
/// rol bor bo'lsa tashkilotchi qoidasidan ustun. Rol yo'q bo'lsa — o'zini
/// e'lon qilgan (`{t:'role'}`) yoki tashkilotchi.
class RecRoles {
  final announced = <String>{};
  String? hostId;

  /// Metama'lumotdagi rol ('' — yo'q yoki o'qib bo'lmadi).
  static String roleOf(String? metadata) {
    final m = metadata?.trim() ?? '';
    if (m.isEmpty || !m.startsWith('{')) return '';
    try {
      final v = jsonDecode(m);
      if (v is! Map) return '';
      final role = v['role'];
      return role is String ? role.trim().toLowerCase() : '';
    } catch (_) {
      return '';
    }
  }

  bool isApprover(RecPeer p) {
    final role = roleOf(p.metadata);
    if (role.isNotEmpty) return role != 'client';
    final host = hostId;
    return announced.contains(p.identity) || (host != null && host.isNotEmpty && p.identity == host);
  }

  bool isClient(RecPeer p) => !isApprover(p);

  /// Advokat yozib olsa, kimdan rozilik so'raladi: rol `client`; rol
  /// bo'lmasa — o'zini advokat deb e'lon qilmagan HAR KIM (tashkilotchi
  /// qoidasi bu yerda ishlatilmaydi: qo'ng'iroqni ko'pincha mijozning o'zi
  /// boshlaydi — metama'lumot kelmasa, u rozilik so'ralmay yozilib qolardi).
  /// Veb-saytdagi advokat o'zini `{t:'role'}` bilan e'lon qiladi.
  bool needsConsent(RecPeer p) {
    final role = roleOf(p.metadata);
    if (role.isNotEmpty) return role == 'client';
    return !announced.contains(p.identity);
  }
}
