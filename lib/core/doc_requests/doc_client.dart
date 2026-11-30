import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokatning mijozi (`GET /lawyers/me/clients`; web `getLawyerClients`) —
/// yangi so'rov uchun tanlash. Ro'yxatda hisobsiz ("qo'lda qo'shilgan")
/// mijozlar ham bo'lishi mumkin — ularga so'rov 404/422 bilan rad etiladi.
@immutable
class DocClient {
  const DocClient({required this.id, required this.name, this.phone = ''});

  final String id;
  final String name;

  /// Backend ko'rsatgan raqam ('' — yashirin yoki yo'q); ekranda doim
  /// `maskUzPhone`.
  final String phone;

  /// 2026-11-21 (MOBILE §6): raqam faqat to'langan, faol buyurtmada keladi.
  /// `phone_visible == false` yoki `phone_hidden_reason` bo'lsa (qatorning
  /// o'zida yoki ichki `client` da; qatorda `client_phone_*` ham) — raqam
  /// olinmaydi, kelgan bo'lsa ham (web `phoneGateOf([d, d.client], [d])`).
  factory DocClient.fromJson(Map<String, dynamic> j) {
    final c = dict(j['client']);
    return DocClient(
      id: str(pick(j, const ['id', 'user_id', 'client_user_id']) ?? c['id']).trim(),
      name: str(pick(j, const ['name', 'full_name']) ?? c['name']).trim(),
      phone: _phoneHidden(j, c) ? '' : str(pick(j, const ['phone']) ?? c['phone']).trim(),
    );
  }

  static bool _phoneHidden(Map<String, dynamic> j, Map<String, dynamic> c) {
    bool hidden(Map<String, dynamic> m, String flagKey, String reasonKey) {
      final flag = m[flagKey];
      return flag == false || (flag != true && str(m[reasonKey]).trim().isNotEmpty);
    }

    return hidden(j, 'phone_visible', 'phone_hidden_reason') ||
        hidden(c, 'phone_visible', 'phone_hidden_reason') ||
        hidden(j, 'client_phone_visible', 'client_phone_hidden_reason');
  }

  static List<DocClient> listFromBody(Object? body) => mapList(
    listFrom(body, const ['items', 'data', 'clients']),
    DocClient.fromJson,
  ).where((c) => c.id.isNotEmpty).toList();
}
