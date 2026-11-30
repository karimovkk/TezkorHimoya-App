import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_work_item.dart';

/// A'zoning ish yuki (web `OrgWorkload`).
class OrgWorkload {
  const OrgWorkload({required this.activeOrders, required this.activeCases, required this.urgentRequests});

  static const zero = OrgWorkload(activeOrders: 0, activeCases: 0, urgentRequests: 0);

  final int activeOrders;
  final int activeCases;
  final int urgentRequests;

  int get total => activeOrders + activeCases + urgentRequests;

  factory OrgWorkload.fromJson(Object? v) {
    final d = dict(v);
    return OrgWorkload(
      activeOrders: intOf(d['active_orders']),
      activeCases: intOf(d['active_cases']),
      urgentRequests: intOf(d['urgent_requests']),
    );
  }
}

/// Egasi panelidagi a'zo (web `normMemberRow`).
class OrgMemberRow {
  const OrgMemberRow({
    required this.userId,
    required this.name,
    required this.phone,
    required this.title,
    required this.role,
    required this.membershipStatus,
    required this.sellerType,
    required this.specializations,
    required this.region,
    required this.verificationStatus,
    required this.rating,
    required this.reviewsCount,
    required this.workload,
  });

  final String userId;
  final String name;

  /// To'liq raqam — ekranda yashirilgan ko'rinishda chiqadi.
  final String phone;

  /// Lavozim.
  final String title;
  final String role;
  final String membershipStatus;

  /// `advokat` | `yurist` | `advokat_tashkiloti` | …
  final String sellerType;
  final List<String> specializations;
  final String region;

  /// `approved` | `verified` | `pending` | `rejected` | … (kichik harflarda).
  final String verificationStatus;
  final num rating;
  final int reviewsCount;
  final OrgWorkload workload;

  bool get verified => verificationStatus == 'verified' || verificationStatus == 'approved';

  /// Baholangan (sharh va reyting bor).
  bool get rated => reviewsCount > 0 && rating > 0;

  factory OrgMemberRow.fromJson(Map<String, dynamic> d) {
    final m = dict(d['membership']);
    final u = dict(d['user']);
    final ownName = str(firstNonNull([u['name'], u['full_name'], u['lawyer_name']])).trim();
    return OrgMemberRow(
      userId: str(firstNonNull([u['id'], m['user_id'], d['user_id']])).trim(),
      name: ownName.isNotEmpty ? ownName : str(d['name']).trim(),
      phone: str(u['phone']).trim(),
      title: str(m['title']).trim(),
      role: str(firstNonNull([m['role'], m['role_id'], u['role']])).trim(),
      membershipStatus: str(m['status']).trim().toLowerCase(),
      sellerType: str(firstNonNull([d['seller_type'], u['role']])).trim(),
      specializations: listOf(d['specializations']).map((x) => str(x).trim()).where((s) => s.isNotEmpty).toList(),
      region: str(d['region']).trim(),
      verificationStatus: str(d['verification_status']).trim().toLowerCase(),
      rating: numOf(d['rating']),
      reviewsCount: intOf(d['reviews_count']),
      workload: OrgWorkload.fromJson(d['workload']),
    );
  }
}

/// Egasining umumiy sahifasi (`GET /organizations/{id}/owner/dashboard`,
/// web `getOwnerDashboard`).
class OwnerDashboard {
  const OwnerDashboard({
    required this.orgId,
    required this.orgName,
    required this.ownerUserId,
    required this.members,
    required this.verifiedMembers,
    required this.activeOrders,
    required this.activeCases,
    required this.urgentRequests,
    required this.memberRows,
    required this.orders,
    required this.cases,
    required this.urgent,
  });

  final String orgId;
  final String orgName;
  final String ownerUserId;

  /// Yig'indi (backend sanog'i).
  final int members;
  final int verifiedMembers;
  final int activeOrders;
  final int activeCases;
  final int urgentRequests;

  final List<OrgMemberRow> memberRows;
  final List<OrgWorkItem> orders;
  final List<OrgWorkItem> cases;
  final List<OrgWorkItem> urgent;

  /// [orgId] — so'ralgan tashkilot (javobda bo'lmasa).
  factory OwnerDashboard.fromJson(Object? body, {required String orgId}) {
    final d = dict(body);
    final org = dict(d['organization']);
    final s = dict(d['summary']);
    List<OrgWorkItem> works(Object? v, String kind) =>
        listOf(v).map((x) => OrgWorkItem.fromJson(dict(x), kind: kind)).where((w) => w.id.isNotEmpty).toList();
    final id = str(org['id']).trim();
    return OwnerDashboard(
      orgId: id.isNotEmpty ? id : orgId,
      orgName: str(org['name']).trim(),
      ownerUserId: str(org['owner_user_id']).trim(),
      members: intOf(s['members_count']),
      verifiedMembers: intOf(s['verified_members_count']),
      activeOrders: intOf(s['active_orders']),
      activeCases: intOf(s['active_cases']),
      urgentRequests: intOf(s['urgent_requests']),
      memberRows: mapList(d['members'], OrgMemberRow.fromJson),
      orders: works(d['active_orders'], 'order'),
      cases: works(d['active_cases'], 'case'),
      urgent: works(d['urgent_requests'], 'urgent'),
    );
  }

  /// [userId] li a'zo (yo'q — null).
  OrgMemberRow? memberOf(String userId) => memberRows.where((m) => m.userId == userId).firstOrNull;
}
