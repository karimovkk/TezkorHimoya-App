// Advokat/yurist bosh sahifasi (v3 "A") testlari va ko'rinishlari uchun
// soxta, lekin real ko'rinishdagi ma'lumot. Tarmoq yo'q: hamma so'rov
// `FakeWorkApi` dan (production'ga hech narsa ketmaydi).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../work/work_fakes.dart';

/// Oddiy advokatning rol siyosati (production): takliflar, ishlar, Tezkor
/// so'rovlar, hujjat so'rovlari va tashkilot yopiq; yuristda hammasi ochiq.
const homePlainAdvocateHidden = [
  PageIds.opportunities,
  PageIds.lawyerWorks,
  PageIds.urgentJobs,
  PageIds.lawyerDocumentRequests,
  PageIds.organization,
];

const homeQuestion =
    "Turmush o'rtog'im bilan ajrashmoqchimiz. Ikki farzandimiz bor, uy ikkimizning nomimizda. "
    "Bolalar kim bilan qoladi va uy qanday bo'linadi — shu bo'yicha maslahat kerak.";

String _at(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

/// Javob kutayotgan marketplace biriktirishi (`role_view=seller` qatori).
Map<String, dynamic> homeWaitingOrder({
  String id = 'mo-1',
  String workId = 'MP-20261121-0533',
  Duration left = const Duration(minutes: 24, seconds: 11),
  String client = 'Sardor Aliyev',
  String title = "Ajrashish bo'yicha maslahat",
  String question = homeQuestion,
}) => {
  'id': id,
  'work_id': workId,
  'status': 'assigned',
  'service_title': title,
  'payment_status': 'paid',
  'created_at': _at(const Duration(minutes: -6)),
  'client': {'name': client},
  'details': {
    'assignment_status': 'waiting_seller_response',
    'acceptance_deadline_at': _at(left),
    'client_note': question,
  },
};

/// Kabinetdagi yangi buyurtma (`new_orders[]`) — "Buyurtmalar" nishoni manbai.
Map<String, dynamic> homeCabinetOrder({
  String id = 'mo-1',
  String workId = 'MP-20261121-0533',
  Duration left = const Duration(minutes: 24, seconds: 11),
  String title = "Ajrashish bo'yicha maslahat",
}) => {
  'id': id,
  'work_id': workId,
  'status': 'assigned',
  'source': 'marketplace',
  'payment_status': 'paid',
  'service': {'name': title},
  'acceptance_deadline_at': _at(left),
};

/// Ish ketyapti (Bajarish) — chat ochiq.
Map<String, dynamic> homeWorkingOrder({
  String id = 'mo-2',
  String workId = 'MP-20261118-0512',
  String client = 'Aziz Karimov',
  String title = "Ijara shartnomasi bo'yicha nizo",
  Duration due = const Duration(days: 2),
  bool chat = true,
}) => {
  'id': id,
  'work_id': workId,
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': title,
  'client': {'name': client},
  'started_at': _at(const Duration(days: -1)),
  'expected_completed_at': _at(due),
  'can_start_chat': chat,
  'secure_chat_room_id': 'room-$id',
};

/// Qabul qilingan va to'langan, hali boshlanmagan (Boshlash).
Map<String, dynamic> homePaidOrder({
  String id = 'mo-3',
  String workId = 'MP-20261115-0498',
  String client = 'Jasur Nazarov',
  String title = 'Sudda vakillik (fuqarolik ishi)',
  Duration due = const Duration(days: 5),
  bool chat = true,
}) => {
  'id': id,
  'work_id': workId,
  'status': 'paid',
  'payment_status': 'paid',
  'service_title': title,
  'client': {'name': client},
  'expected_completed_at': _at(due),
  'can_start_chat': chat,
  'secure_chat_room_id': chat ? 'room-$id' : '',
};

/// Kabinet javobi (`GET /lawyers/me/cabinet`).
Map<String, dynamic> homeCabinetJson({
  String role = 'advokat',
  bool limited = false,
  bool acceptOrders = true,
  bool secureChat = true,
  List<Map<String, dynamic>> newOrders = const [],
  String limitedReason = '',
  Object? verification,
}) => {
  'account_status': limited ? 'pending' : 'active',
  'role': role,
  'limited_access': limited,
  'limited_reason': limitedReason.isNotEmpty ? limitedReason : (limited ? 'seller_pending_approval' : ''),
  'available_actions': {'accept_orders': acceptOrders && !limited, 'secure_chat': secureChat && !limited},
  'verification': verification ?? (limited ? 'pending' : {'status': 'approved', 'is_verified': true}),
  'profile': {'lawyer_name': role == 'yurist' ? "Sardor Yo'ldoshev" : 'Dilnoza Rahimova', 'seller_type': role},
  'new_orders': newOrders,
};

/// Onboarding ro'yxati (`GET /seller-onboarding/progress`): [done] — bajarilgan kalitlar.
Map<String, dynamic> homeProgressJson({
  Set<String> done = const {'profile', 'identity'},
  String status = 'in_progress',
}) {
  const keys = ['profile', 'identity', 'documents', 'services', 'pricing'];
  return {
    'status': status,
    'steps': [
      for (final k in keys) {'key': k, 'title': k, 'required': true, 'completed': done.contains(k)},
    ],
  };
}

/// Kirgan advokat/yurist (tarmoqsiz): [reloadError] — kabinetni qayta o'qish
/// xatosi (birinchi [okReloads] tadan keyin).
class HomeSession extends SessionController {
  HomeSession(this._state, {this.reloadError, this.okReloads = 0});

  final SessionState _state;
  final Object? reloadError;
  final int okReloads;
  int reloads = 0;

  @override
  SessionState build() => _state;

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async {
    reloads++;
    final e = reloadError;
    if (e != null && reloads > okReloads) {
      if (throwOnError) throw e;
      return state.seller;
    }
    return state.seller;
  }
}

/// Sessiya: [role] — `advokat` yoki `yurist`; [hidden] — rol siyosati yopgan
/// sahifalar (standart: advokatda production'dagidek, yuristda hech biri);
/// [lexgoId] — hisob ID'si.
SessionState homeSessionState({
  String role = 'advokat',
  bool limited = false,
  Map<String, dynamic>? cabinet,
  List<String>? hidden,
  String lexgoId = '',
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': role == 'yurist' ? 'u-lawyer' : 'u-advocate',
    'role': role,
    'name': role == 'yurist' ? "Sardor Yo'ldoshev" : 'Dilnoza Rahimova',
    'phone': role == 'yurist' ? '+998904127705' : '+998935551122',
    'account_status': limited ? 'pending' : 'active',
    if (lexgoId.isNotEmpty) 'lexgo_id': lexgoId,
  }),
  policy: RolePolicyState(
    PolicyStatus.ready,
    RolePolicy.fromJson({'hidden_page_ids': hidden ?? (role == 'advokat' ? homePlainAdvocateHidden : const [])}),
  ),
  seller: SellerAccess.fromJson(cabinet ?? homeCabinetJson(role: role, limited: limited)),
);

/// Bosh sahifa so'rovlari: marketplace buyurtmalari, `GET /orders` (biriktirish
/// va takliflar — bo'sh), onboarding ro'yxati va yuborish. [extra] — qo'shimcha
/// yo'llar (masalan, qabul/rad).
FakeWorkApi homeApi({
  List<Map<String, dynamic>> orders = const [],
  Map<String, dynamic>? progress,
  Object? ordersError,
  Map<String, WorkRoute> extra = const {},
}) => FakeWorkApi({
  'GET /marketplace/me/orders': (_, _) {
    if (ordersError != null) throw ordersError;
    return {'items': orders, 'count': orders.length};
  },
  'GET /orders': (_, _) => const {'items': <Object>[]},
  'GET /seller-onboarding/progress': (_, _) => progress ?? homeProgressJson(),
  'POST /seller-onboarding/submit': (_, _) => const {'status': 'submitted'},
  ...extra,
});

/// Bosh sahifa provayderlari: [api] (socket ulanmaydi), sessiya ([session])
/// va hisoblagichlar (2 ta bildirishnoma, 3 ta o'qilmagan xabar).
List<Override> homeOverrides(FakeWorkApi api, HomeSession Function() session) => [
  apiClientProvider.overrideWithValue(api),
  userSocketProvider.overrideWithValue(UserSocket(api)),
  sessionProvider.overrideWith(session),
  badgesProvider.overrideWith(_Badges.new),
];

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(notifications: 2, chats: 3);
}

/// Server xatosi (500) — "internet yo'q" emas.
ApiError homeServerError() => ApiError(500);
