import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_seller_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';

/// Nega xizmat marketplace'da ko'rinmaydi (web `hiddenReasons`).
///
/// [setupPending] — xizmat sozlamalari veb-kabinetda hali yakunlanmagan.
enum HiddenReason { catalogOff, rulesPending, paused, inactive, setupPending, unverified, other }

/// Kimning xizmatlari boshqariladi (web `ServiceScope`): sotuvchining
/// o'ziniki (`/lawyers/me/services`) yoki tashkilot egasi rejimida a'zoniki
/// (`/organizations/{org}/members/{member}/services`).
class ServiceScope {
  const ServiceScope._(this.orgId, this.memberId);

  /// Tashkilot a'zosi (egasi boshqaradi).
  const ServiceScope.member({required this.orgId, required this.memberId});

  /// Sotuvchining o'zi.
  static const me = ServiceScope._('', '');

  final String orgId;
  final String memberId;

  bool get isMe => orgId.isEmpty;

  @override
  bool operator ==(Object other) => other is ServiceScope && other.orgId == orgId && other.memberId == memberId;

  @override
  int get hashCode => Object.hash(orgId, memberId);

  @override
  String toString() => isMe ? 'ServiceScope.me' : 'ServiceScope($orgId/$memberId)';
}

/// `GET /lawyers/me/services/manage?include_inactive=true` (egasi rejimida —
/// `GET /organizations/{org}/members/{m}/services/manage`).
class ManagedServices {
  const ManagedServices({required this.profile, required this.items, this.sellerName = '', this.sellerRole = ''});

  final ServiceSellerProfile profile;
  final List<ManagedService> items;

  /// `seller.name` (bo'lmasa ism va familiya) — egasi rejimida sarlavha uchun.
  final String sellerName;

  /// `seller.role` (`advokat`, `yurist` …).
  final String sellerRole;

  factory ManagedServices.fromJson(Map<String, dynamic> j) {
    final seller = dict(j['seller']);
    final name = str(seller['name']).trim();
    return ManagedServices(
      profile: ServiceSellerProfile.fromJson(j['profile']),
      items: mapList(j['items'], ManagedService.fromJson).where((x) => x.id.isNotEmpty).toList(),
      sellerName: name.isNotEmpty
          ? name
          : [str(seller['first_name']).trim(), str(seller['last_name']).trim()].where((s) => s.isNotEmpty).join(' '),
      sellerRole: str(seller['role']).trim(),
    );
  }

  ManagedServices copyWith({List<ManagedService>? items}) =>
      ManagedServices(profile: profile, items: items ?? this.items, sellerName: sellerName, sellerRole: sellerRole);

  /// Bitta xizmatni yangilangani bilan almashtiradi (yo'q bo'lsa — qo'shadi).
  ManagedServices replace(ManagedService item) {
    final i = items.indexWhere((x) => x.id == item.id);
    if (i < 0) return copyWith(items: [...items, item]);
    final next = [...items]..[i] = item;
    return copyWith(items: next);
  }

  ManagedServices remove(String id) => copyWith(items: items.where((x) => x.id != id).toList());

  /// Ko'rinmaslik sabablari ([item] ko'rinsa — bo'sh).
  List<HiddenReason> hiddenReasons(ManagedService item) {
    if (item.visible) return const [];
    final out = <HiddenReason>[
      if (!item.service.isActive) HiddenReason.catalogOff,
      if (item.rulesPending)
        HiddenReason.rulesPending
      else if (item.status == ServiceStatuses.paused)
        HiddenReason.paused,
      if (item.status == ServiceStatuses.inactive) HiddenReason.inactive,
      if (!item.setupDone) HiddenReason.setupPending,
      if (!profile.verified) HiddenReason.unverified,
    ];
    return out.isEmpty ? const [HiddenReason.other] : out;
  }
}
