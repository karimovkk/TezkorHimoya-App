import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/phone_gate.dart';

/// So'rovdagi shaxs: `client`, `assigned_lawyer`, `claimed_by`, `operator`,
/// `group_lawyers[]`.
///
/// Web: `normPerson` (`lib/services/backend.ts`). Telefon ruxsatsiz bo'lsa
/// bo'sh. Ilova boshqa odamning telefonini ko'rsatmaydi (kontakt qoidasi).
class UrgentPerson {
  const UrgentPerson({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.lexgoId,
    required this.phoneVisible,
    required this.phoneHiddenReason,
  });

  final String id;
  final String name;
  final String phone;
  final String role;
  final String lexgoId;
  final bool? phoneVisible;
  final String phoneHiddenReason;

  /// Ism oxiridagi texnik ID qoldig'ini olib tashlaydi ("Ali 3f2a9c1d" → "Ali").
  /// Web: `personName` (`lib/labels.ts`).
  static String cleanName(String value) {
    final s = value.trim();
    final out = s.replaceFirst(_idTail, '').trim();
    return out.isNotEmpty ? out : s;
  }

  static final _idTail = RegExp(r'\s+(?=[0-9a-f]*[0-9])(?=[0-9a-f]*[a-f])[0-9a-f]{6,}$', caseSensitive: false);

  /// `id` (yoki `user_id`) bo'lmasa null.
  static UrgentPerson? fromJson(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final id = str(pick(d, const ['id', 'user_id'])).trim();
    if (id.isEmpty) return null;
    final gate = PhoneGate.of([d]);
    return UrgentPerson(
      id: id,
      name: cleanName(str(d['name'])),
      phone: gate.phoneFrom([d['phone']]),
      role: str(d['role']).trim(),
      lexgoId: str(d['lexgo_id']).trim(),
      phoneVisible: gate.visible,
      phoneHiddenReason: gate.reason,
    );
  }

  static List<UrgentPerson> listFromJson(Object? v) =>
      listOf(v).map(UrgentPerson.fromJson).whereType<UrgentPerson>().toList();
}
