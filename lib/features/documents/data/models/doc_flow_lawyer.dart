import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hujjatni tayyorlayotgan advokat (`assigned_lawyer`). Telefon raqami
/// ekranda ko'rsatilmaydi.
class DocFlowLawyer {
  const DocFlowLawyer({required this.id, required this.name, required this.phone, required this.role});

  final String id;
  final String name;
  final String phone;
  final String role;

  /// Obyekt bo'lmasa yoki nomi ham, id'si ham bo'lmasa — null.
  static DocFlowLawyer? tryParse(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    if (strOrNull(d['name']) == null && strOrNull(d['id']) == null) return null;
    return DocFlowLawyer(
      id: str(d['id']),
      name: str(d['name']),
      phone: str(d['phone']),
      role: str(d['role']),
    );
  }
}
