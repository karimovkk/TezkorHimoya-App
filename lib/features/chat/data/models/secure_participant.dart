import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'peer_presence.dart';

/// Xona ishtirokchisi (`GET /secure-chats` qatoridagi `participants[]`).
///
/// Telefon raqami chatda hech qayerda ko'rsatilmaydi, shuning uchun
/// saqlanmaydi. Web: `normSecureParticipants` (backend.ts).
class SecureParticipant {
  const SecureParticipant({
    required this.userId,
    required this.role,
    required this.name,
    required this.accountStatus,
    this.presence,
  });

  final String userId;

  /// Backend so'zi: `client`, `seller`, `advokat`, `yurist`, `call_center`, ...
  final String role;
  final String name;
  final String accountStatus;

  /// Onlayn holat (MD 2026-11-26 §9); null — backend bermagan (ruxsat yo'q).
  final PeerPresence? presence;

  factory SecureParticipant.fromJson(Map<String, dynamic> j) => SecureParticipant(
    userId: str(pickDefined(j, const ['user_id', 'userId', 'id'])),
    role: str(j['role']),
    name: str(pickDefined(j, const ['name', 'full_name'])),
    accountStatus: str(j['account_status']),
    presence: PeerPresence.tryParse(j),
  );

  /// Ro'yxat: id ham, ism ham bo'lmagan yozuvlar tashlanadi.
  static List<SecureParticipant> listFrom(Object? v) =>
      mapList(v, SecureParticipant.fromJson).where((p) => p.userId.isNotEmpty || p.name.isNotEmpty).toList();
}
