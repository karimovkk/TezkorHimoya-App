// "Mijozlar" bazasi uchun soxtalar (ko'rinish va testlar): tarmoqsiz
// ApiClient (kutilmagan so'rov — 404 va [ClientsFakeApi.unexpected] ga
// yoziladi; production'ga hech narsa ketmaydi), advokat sessiyalari va web
// shaklidagi JSON namunalari.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// Javob funksiyasi: so'rov tanasi (POST) → javob. Xato tashlashi ham mumkin.
typedef ClientsHandler = FutureOr<Object?> Function(Object? body);

/// Tarmoqsiz ApiClient: `"METHOD /path"` → javob.
class ClientsFakeApi extends ApiClient {
  ClientsFakeApi([Map<String, ClientsHandler>? routes]) : routes = {...?routes}, super(tokens: SecureStore());

  final Map<String, ClientsHandler> routes;

  /// Hamma chaqiruvlar tartibi bilan (`"POST /conflicts/check"`).
  final calls = <String>[];

  /// Har chaqiruvning tanasi (tartib bilan).
  final bodies = <Object?>[];

  /// Javobi yozilmagan so'rovlar (test buni bo'sh deb tekshiradi).
  final unexpected = <String>[];

  /// Javob kechikishi (yuklanish holatini ko'rish uchun); null — darhol.
  Completer<void>? gate;

  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    Object? cancelToken,
  }) async {
    final key = '$method $path';
    calls.add(key);
    bodies.add(body);
    await Future<void>.delayed(Duration.zero);
    final g = gate;
    if (g != null) await g.future;
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    return h(body);
  }
}

/// Tasdiqlangan advokat (yoki [limited] — tasdiqlanmagan). [secureChat] —
/// kabinetda xabarlar ochiqmi; [hidden] — rol siyosati yashirgan sahifalar.
class ClientsSellerSession extends SessionController {
  ClientsSellerSession({this.limited = false, this.secureChat = true, this.hidden = const {}, this.role = 'advokat'});

  final bool limited;
  final bool secureChat;
  final Set<String> hidden;
  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': role,
      'name': 'Dilnoza Rahimova',
      'first_name': 'Dilnoza',
      'last_name': 'Rahimova',
      'phone': '+998935551122',
      'lexgo_id': 'TH-200118',
      'region': 'tashkent',
      'account_status': limited ? 'pending' : 'active',
    }),
    policy: hidden.isEmpty
        ? const RolePolicyState.off()
        : RolePolicyState(
            PolicyStatus.ready,
            RolePolicy(policyVersion: '1', roleProfile: role, hiddenPageIds: hidden, defaultRoute: ''),
          ),
    seller: SellerAccess.fromJson({
      'limited_access': limited,
      'available_actions': {'secure_chat': secureChat, 'accept_orders': !limited, 'calls': true},
    }),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

/// Ro'yxat qatori (web `getLawyerClients` shakli).
Map<String, dynamic> clientRow(
  String id, {
  String name = 'Karimova Dilfuza',
  String phone = '+998901112267',
  bool? phoneVisible = true,
  String hiddenReason = '',
  int cases = 1,
  int orders = 2,
  List<String> active = const [],
  bool conflict = false,
  String? lastActive = '2026-11-20T09:30:00Z',
  String? type,
}) => {
  'id': id,
  'name': name,
  'phone': phone,
  'phone_visible': ?phoneVisible,
  if (hiddenReason.isNotEmpty) 'phone_hidden_reason': hiddenReason,
  'cases_count': cases,
  'orders_count': orders,
  'active_case_ids': active,
  'has_conflict': conflict,
  'last_active_at': ?lastActive,
  'type': ?type,
};

/// Ko'rinishdagi ro'yxat: faol ishli, ziddiyatli, telefoni yopiq, qo'lda
/// qo'shilgan va ismsiz mijozlar.
List<Map<String, dynamic>> previewClientRows() => [
  clientRow('c1', active: ['case1', 'case2'], cases: 3, orders: 2),
  clientRow(
    'c2',
    name: 'Toshmatov Akmal',
    phone: '',
    phoneVisible: false,
    hiddenReason: 'payment_pending',
    cases: 0,
    orders: 1,
    lastActive: '2026-11-18T14:10:00Z',
  ),
  clientRow(
    'c3',
    name: 'Saidova Madina',
    phone: '+998977001234',
    cases: 1,
    orders: 1,
    active: ['case5'],
    conflict: true,
    lastActive: '2026-11-21T11:00:00Z',
  ),
  clientRow('m1', name: 'Yusupov Jasur', phone: '+998935550011', cases: 0, orders: 0, type: 'manual', lastActive: null),
  clientRow('c5', name: '', phone: '', phoneVisible: null, cases: 1, orders: 1, lastActive: '2026-11-01T08:00:00Z'),
];

/// Platforma mijozining kartasi (web `getLawyerClientDetail` shakli).
Map<String, dynamic> clientDetailJson({
  String id = 'c1',
  String name = 'Karimova Dilfuza',
  bool phoneVisible = true,
  int chats = 1,
  bool conflict = false,
  String notes = '',
}) => {
  'type': 'user',
  'client': {
    'id': id,
    'name': name,
    'phone': phoneVisible ? '+998901112267' : '',
    'phone_visible': phoneVisible,
    if (!phoneVisible) 'phone_hidden_reason': 'payment_pending',
    'region': 'tashkent',
    'company': '',
    'notes': notes,
    'created_at': '2026-10-12T09:00:00Z',
  },
  if (conflict) 'has_conflict': true,
  'cases': [
    {
      'id': 'case1',
      'case_number': 'CASE-7KQ2M',
      'title': 'Nikohni bekor qilish',
      'stage': 'Birinchi instansiya',
      'status': 'court',
      'deadline_at': '2026-12-05T10:00:00Z',
      'order_id': 'o1',
    },
    {'id': 'case2', 'case_number': 'CASE-3PL9D', 'title': 'Aliment undirish', 'status': 'in_progress'},
  ],
  'orders': [
    {
      'id': 'o1',
      'work_id': 'MP-4821',
      'service': {'name': 'Oilaviy nizolar bo\'yicha maslahat'},
      'status': 'in_progress',
      'payment_status': 'paid',
      'created_at': '2026-11-18T08:00:00Z',
    },
    {
      'id': 'o2',
      'work_id': 'MP-4310',
      'service': {'name': 'Da\'vo arizasini tayyorlash'},
      'status': 'completed',
      'payment_status': 'paid',
      'created_at': '2026-10-20T08:00:00Z',
    },
  ],
  'chats': [
    for (var i = 0; i < chats; i++)
      {
        'id': 'room${i + 1}',
        'status': i == 0 ? 'active' : 'closed',
        'order_id': i == 0 ? 'o1' : (i == 1 ? 'o2' : ''),
        'created_at': '2026-11-18T08:05:00Z',
      },
  ],
  'documents': [
    {'id': 'd1', 'title': 'Pasport nusxasi', 'status': 'file_ready', 'created_at': '2026-11-19T10:00:00Z'},
  ],
  'timeline': [
    {
      'type': 'order',
      'id': 'o1',
      'title': 'Oilaviy nizolar bo\'yicha maslahat',
      'status': 'in_progress',
      'created_at': '2026-11-18T08:00:00Z',
      'updated_at': '2026-11-20T09:30:00Z',
    },
    {
      'type': 'case',
      'id': 'case1',
      'title': 'Nikohni bekor qilish',
      'status': 'court',
      'created_at': '2026-11-19T12:00:00Z',
    },
    {'type': 'secure_chat', 'id': 'room1', 'title': '', 'status': 'active', 'created_at': '2026-11-18T08:05:00Z'},
    {
      'type': 'order',
      'id': 'o2',
      'title': 'Da\'vo arizasini tayyorlash',
      'status': 'completed',
      'created_at': '2026-10-20T08:00:00Z',
    },
  ],
};

/// Qo'lda qo'shilgan (o'z bazasidagi) mijoz kartasi.
Map<String, dynamic> manualDetailJson() => {
  'type': 'manual',
  'client': {
    'id': 'm1',
    'name': 'Yusupov Jasur',
    'phone': '+998935550011',
    'region': 'samarkand',
    'company': '"Ali Trade" MChJ',
    'notes': 'Ijara nizosi bo\'yicha dastlabki maslahat. Qarshi tomon — "Sharq Invest" MChJ.',
    'created_at': '2026-11-02T09:00:00Z',
  },
  'cases': [],
  'orders': [],
  'chats': [],
  'documents': [],
  'timeline': [
    {'type': 'manual_client', 'id': 'm1', 'title': 'Yusupov Jasur', 'created_at': '2026-11-02T09:00:00Z'},
  ],
};

/// To'qnashuv ehtimoli: boshqa ish va bazadagi yozuv.
Map<String, dynamic> conflictJson({int extra = 0}) => {
  'status': 'potential_conflict',
  'matches': [
    {
      'case_id': 'case9',
      'case_number': 'CASE-2XR8P',
      'title': '"Sharq Invest" MChJ — ijara nizosi',
      'reason': 'counterparty_text_match',
    },
    {'client_record_id': 'm7', 'title': 'Yusupov Jasur', 'reason': 'phone_match'},
    for (var i = 0; i < extra; i++)
      {'case_id': 'x$i', 'case_number': 'CASE-X$i', 'reason': 'representative_text_match'},
  ],
};

const clearJson = {'status': 'clear', 'matches': <Object>[]};

/// Asosiy soxtalar: tarmoqsiz API va advokat sessiyasi.
List<Override> clientsOverrides(ClientsFakeApi api, {SessionController Function()? session}) => [
  apiClientProvider.overrideWithValue(api),
  sessionProvider.overrideWith(session ?? ClientsSellerSession.new),
];

/// Ko'rinish uchun to'liq ma'lumotli API.
ClientsFakeApi previewClientsApi({
  List<Map<String, dynamic>>? rows,
  Map<String, dynamic>? detail,
  Map<String, dynamic>? manual,
  Object? conflict,
}) => ClientsFakeApi({
  'GET /lawyers/me/clients': (_) => {'items': rows ?? previewClientRows()},
  'GET /lawyers/me/clients/c1': (_) => detail ?? clientDetailJson(),
  'GET /lawyers/me/clients/m1': (_) => manual ?? manualDetailJson(),
  'POST /conflicts/check': (_) => conflict ?? conflictJson(),
  'POST /lawyers/me/clients': (_) => {'id': 'm9'},
});
