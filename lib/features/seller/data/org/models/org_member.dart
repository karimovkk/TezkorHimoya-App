import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Tashkilot a'zoligi (`GET /organizations/{id}/members` elementi, web
/// `normMember`): egasi bo'lmagan foydalanuvchi faqat shuni ko'radi.
class OrgMember {
  const OrgMember({required this.id, required this.userId, required this.title, required this.status});

  final String id;
  final String userId;

  /// Lavozim ("Katta yurist").
  final String title;

  /// `active` | `inactive` | `owner` | `member` | … (kichik harflarda).
  final String status;

  factory OrgMember.fromJson(Map<String, dynamic> d) => OrgMember(
    id: str(d['id']).trim(),
    userId: str(d['user_id']).trim(),
    title: str(d['title']).trim(),
    status: str(d['status']).trim().toLowerCase(),
  );

  /// Ro'yxat: o'zi, `members`, `items` yoki `data` ichida.
  static List<OrgMember> listFromJson(Object? body) => mapList(
    listFrom(body, const ['members', 'items', 'data']),
    OrgMember.fromJson,
  ).where((m) => m.id.isNotEmpty || m.userId.isNotEmpty).toList();
}

/// A'zo qo'shish (`POST /organizations/{id}/members`, web `addOrgMember`):
/// `{user_id, title?, role_id?}`.
class OrgMemberInput {
  const OrgMemberInput({required this.userId, this.title = '', this.roleId = ''});

  final String userId;
  final String title;
  final String roleId;

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    if (title.trim().isNotEmpty) 'title': title.trim(),
    if (roleId.trim().isNotEmpty) 'role_id': roleId.trim(),
  };
}
