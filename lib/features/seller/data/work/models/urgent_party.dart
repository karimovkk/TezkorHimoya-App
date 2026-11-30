import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';

/// Tezkor advokat yozuvidagi odam: mijoz, operator, biriktirilgan advokat.
///
/// Web: `normPerson` (`law/lib/services/backend.ts`).
class UrgentParty {
  const UrgentParty({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.gate,
  });

  final String id;
  final String name;

  /// Faqat [gate] ruxsat bersa (ekranda yashirilgan ko'rinishda).
  final String phone;
  final String role;
  final PhoneGate gate;

  /// `id`/`user_id` bo'lmasa — null.
  static UrgentParty? tryParse(Object? v) {
    final d = dict(v);
    final id = str(d['id'] ?? d['user_id']);
    if (id.isEmpty) return null;
    final gate = PhoneGate.of([d]);
    return UrgentParty(
      id: id,
      name: str(d['name']).trim(),
      phone: gate.phoneOf([d['phone']]),
      role: str(d['role']),
      gate: gate,
    );
  }
}
