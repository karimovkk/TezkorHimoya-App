import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xabar muallifi. `role` — backend so'zi (`client`, `advokat`, `yurist`,
/// `call_center_lawyer`, ...): uch tomonli xonada operatorni advokatdan
/// shu ajratadi. Web: `normSecureSender` (backend.ts).
class SecureSender {
  const SecureSender({required this.id, required this.lexgoId, required this.role, required this.name});

  final String id;
  final String lexgoId;
  final String role;
  final String name;

  /// Obyekt bo'lmasa yoki id ham, ism ham bo'lmasa — null.
  static SecureSender? fromJsonOrNull(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final id = str(d['id']);
    final name = str(d['name']);
    if (id.isEmpty && name.isEmpty) return null;
    return SecureSender(id: id, lexgoId: str(d['lexgo_id']), role: str(d['role']), name: name);
  }
}
