import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Tashkilot a'zosining bitta ishi — buyurtma, ish yoki Tezkor so'rov (web
/// `orgOwner.ts normWorkItem`).
class OrgWorkItem {
  const OrgWorkItem({
    required this.id,
    required this.workId,
    required this.kind,
    required this.title,
    required this.status,
    required this.memberUserId,
    required this.memberName,
    required this.clientName,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Odamga ko'rinadigan raqam (`work_id`, `public_id`); bo'lmasa — bo'sh.
  final String workId;

  /// `order` | `case` | `urgent` | backend nomi.
  final String kind;
  final String title;

  /// Holat (kichik harflarda). Mijoz hali rasmiylashtirmagan buyurtma — `pending`, rasmiylashtirilgani —
  /// `active` ([_statusOf]).
  final String status;
  final String memberUserId;
  final String memberName;
  final String clientName;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Ko'rsatiladigan raqam: `work_id`, bo'lmasa id ning boshi.
  String get shownId => workId.isNotEmpty ? workId : (id.length > 8 ? id.substring(0, 8) : id);

  /// Ish turi (taniqli): `order`, `case`, `urgent`, `document` yoki ''.
  String get kindKey {
    final k = kind.toLowerCase();
    if (k.contains('urgent')) return 'urgent';
    if (k.contains('case')) return 'case';
    if (k.contains('document')) return 'document';
    if (k.contains('order')) return 'order';
    return '';
  }

  static String _name(Object? v) {
    final d = dict(v);
    return str(firstNonNull([d['name'], d['full_name'], d['lawyer_name']])).trim();
  }

  /// Backend holatini ilovadagi neytral holatga keltiradi.
  static String _statusOf(Object? v) {
    final s = str(v).trim().toLowerCase();
    return switch (s) {
      'pending_payment' => 'pending',
      'paid' => 'active',
      _ => s,
    };
  }

  /// [kind] — ro'yxat turi (javobda yo'q bo'lsa).
  factory OrgWorkItem.fromJson(Map<String, dynamic> d, {String kind = ''}) {
    final svc = dict(d['service']);
    final member = dict(firstNonNull([d['lawyer'], d['seller'], d['member'], d['assignee']]));
    final client = dict(d['client']);
    final ownKind = str(firstNonNull([d['kind'], d['type'], d['module'], d['record_type']])).trim();
    final memberName = str(firstNonNull([d['member_name'], d['lawyer_name']])).trim();
    final clientName = str(d['client_name']).trim();
    return OrgWorkItem(
      id: str(firstNonNull([d['id'], d['order_id'], d['case_id'], d['request_id']])).trim(),
      workId: str(firstNonNull([d['work_id'], d['public_id']])).trim(),
      kind: ownKind.isNotEmpty ? ownKind : kind,
      title: str(firstNonNull([d['title'], d['service_title'], svc['title'], d['case_title'], d['service_type']]))
          .trim(),
      status: _statusOf(d['status']),
      memberUserId: str(
        firstNonNull([
          d['member_user_id'],
          d['lawyer_user_id'],
          d['seller_user_id'],
          d['assigned_lawyer_user_id'],
          member['id'],
        ]),
      ).trim(),
      memberName: memberName.isNotEmpty ? memberName : _name(member),
      clientName: clientName.isNotEmpty ? clientName : _name(client),
      createdAt: dateOf(d['created_at']),
      updatedAt: dateOf(firstNonNull([d['updated_at'], d['created_at']])),
    );
  }
}

/// Ish yuklamasi sahifasi (`GET …/owner/workload`, web `listOwnerWorkload`).
class OrgWorkPage {
  const OrgWorkPage({required this.items, required this.total, required this.hasMore});

  final List<OrgWorkItem> items;
  final int total;
  final bool hasMore;

  /// [offset] — so'ralgan siljish (javobda bo'lmasa).
  factory OrgWorkPage.fromJson(Object? body, {required int offset}) {
    final d = dict(body);
    final items = mapList(d['items'], OrgWorkItem.fromJson).where((w) => w.id.isNotEmpty).toList();
    final at = intOf(d['offset'], offset);
    final total = intOf(d['total'], at + items.length);
    return OrgWorkPage(
      items: items,
      total: total,
      hasMore: d['has_more'] is bool ? d['has_more'] as bool : at + items.length < total,
    );
  }
}
