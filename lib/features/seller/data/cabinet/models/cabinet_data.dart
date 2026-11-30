import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_actions.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_case.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_stats.dart';

/// `GET /lawyers/me/cabinet` — advokat/yurist kabineti (web `dash.ts`
/// `getSellerCabinetFull`). Tasdiqlanmagan sotuvchiga ham 200 qaytadi
/// (`limited_access: true`).
class CabinetData {
  const CabinetData({
    required this.accountStatus,
    required this.role,
    required this.sellerType,
    required this.limitedAccess,
    required this.limitedReason,
    required this.actions,
    required this.profile,
    required this.verificationStatus,
    required this.verified,
    required this.stats,
    required this.newOrders,
    this.activeCases = const [],
    this.secureChatCount = 0,
  });

  final String accountStatus;
  final String role;
  final String sellerType;
  final bool limitedAccess;

  /// Server sababi (kod yoki matn; ekranda faqat odam o'qiydigan matn chiqadi).
  final String limitedReason;
  final CabinetActions actions;
  final CabinetProfile profile;
  final String verificationStatus;
  final bool verified;
  final CabinetStats stats;

  /// Javob kutayotgan yangi buyurtmalar (mijoz hali rasmiylashtirmagan
  /// marketplace buyurtmalarisiz — [CabinetOrder.notReady]).
  final List<CabinetOrder> newOrders;

  /// Faol ishlar (`active_cases[]`: raqam, sarlavha, bosqich, keyingi qadam,
  /// muddat) — bosh sahifadagi yaqin muddatlar uchun.
  final List<CabinetCase> activeCases;

  /// Maxfiy chat xonalari soni (`secure_chats[]`) — faqat [isEmpty] uchun.
  final int secureChatCount;

  factory CabinetData.fromJson(Map<String, dynamic> j) {
    final limited = boolOf(j['limited_access']);
    final profile = dict(j['profile']);
    final v = j['verification'];
    final vm = dict(v);
    return CabinetData(
      accountStatus: str(j['account_status']).trim(),
      role: str(j['role']).trim(),
      sellerType: str(pick(j, const ['seller_type']) ?? profile['seller_type']).trim(),
      limitedAccess: limited,
      limitedReason: str(j['limited_reason']).trim(),
      actions: CabinetActions.fromJson(j['available_actions'], limited: limited),
      profile: CabinetProfile.fromJson(profile),
      verificationStatus:
          (v is String ? v : str(pick(vm, const ['status', 'verification_status']) ?? profile['verification_status']))
              .trim(),
      verified: boolOf(pick(vm, const ['is_verified', 'verified']) ?? profile['is_verified']),
      stats: CabinetStats.fromJson(j['stats']),
      newOrders: mapList(
        listFrom(j['new_orders'], const ['orders', 'items', 'data']),
        CabinetOrder.fromJson,
      ).where((o) => !o.notReady).toList(),
      activeCases: mapList(listFrom(j['active_cases'], const ['items', 'data']), CabinetCase.fromJson),
      secureChatCount: listFrom(j['secure_chats'], const ['rooms', 'items', 'data']).length,
    );
  }

  /// Hali faoliyat yo'q (web `isCabinetEmpty`): ish yuki hisoblagichlari 0,
  /// yangi buyurtma, faol ish va chat xonasi yo'q.
  bool get isEmpty => stats.countersZero && newOrders.isEmpty && activeCases.isEmpty && secureChatCount == 0;

  /// Ko'rsatiladigan holat: tasdiqlangan → `approved`, aks holda tekshiruv
  /// holati, hisob holati yoki `pending`.
  String get statusKey {
    if (verified) return 'approved';
    if (verificationStatus.isNotEmpty) return verificationStatus;
    if (accountStatus.isNotEmpty) return accountStatus;
    return 'pending';
  }

  /// Holat belgisi "Tasdiqlangan" ([statusKey] `approved` yoki `verified`).
  bool get approved => statusKey == 'approved' || statusKey == 'verified';

  /// Yangi buyurtmalar: eng yaqin javob muddati birinchi.
  List<CabinetOrder> get waitingOrders {
    final list = [...newOrders];
    list.sort((a, b) {
      final x = a.deadlineAt;
      final y = b.deadlineAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return x.compareTo(y);
    });
    return list;
  }
}
