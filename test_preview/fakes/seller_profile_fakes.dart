// Advokat/yurist profili (v3, 2026-11-21) uchun soxta ma'lumot: hisob yozuvi
// (`GET/PUT /clients/me` — ism va rasm) va ommaviy profil
// (`GET /marketplace/lawyers/{id}` va `.../services` — "Mijozlar sizni qanday
// ko'radi"). Tarmoqqa hech narsa ketmaydi. Ko'rinish (preview) va joylashuv
// testlari uchun; kabinet bo'limining qolgan soxta javoblari —
// `seller_cabinet_fakes.dart`.
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_account_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_account_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';

import 'base_fakes.dart';
import 'seller_cabinet_fakes.dart';

/// Kirgan advokat yoki yurist ([role]: `advokat` | `yurist`); [limited] —
/// tasdiqlanmagan (cheklangan) kabinet. Kabinetni qayta o'qish tarmoqsiz.
class PreviewSellerRoleSession extends SessionController {
  PreviewSellerRoleSession({this.role = 'advokat', this.limited = false});

  final String role;
  final bool limited;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': role,
      'name': role == 'yurist' ? "Sardor Yo'ldoshev" : 'Dilnoza Rahimova',
      'phone': '+998935551122',
      'lexgo_id': role == 'yurist' ? 'TH-200342' : 'TH-200118',
      'region': 'tashkent',
      'account_status': limited ? 'pending' : 'active',
      'two_factor_enabled': true,
      'permissions': ['meetings.manage'],
    }),
    seller: SellerAccess.fromJson(previewSellerCabinetJson(limited: limited)),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;

  @override
  Future<void> refreshUser() async {}
}

/// `/clients/me` va ommaviy profil javoblari. [listed] false — ommaviy profil
/// 404 (hali ro'yxatda yo'q, tasdiqlanmagan).
class PreviewSellerAccountApi extends ApiClient {
  PreviewSellerAccountApi({this.listed = true, this.yurist = false}) : super(tokens: SecureStore());

  final bool listed;
  final bool yurist;

  late Map<String, dynamic> _account = {
    'name': yurist ? "Sardor Yo'ldoshev" : 'Dilnoza Rahimova',
    'phone': '+998935551122',
    'email': 'dilnoza.rahimova@advokat.uz',
    'avatar_url': '',
  };

  /// Yuborilgan yozuvlar (`PUT /clients/me` tanalari) — testlar tekshiradi.
  final puts = <Map<String, dynamic>>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    final b = body is Map ? Map<String, dynamic>.from(body) : const <String, dynamic>{};
    switch ((method, path)) {
      case ('GET', '/clients/me'):
        return _account;
      case ('PUT', '/clients/me'):
        puts.add(b);
        _account = {..._account, ...b};
        return _account;
    }
    if (method == 'GET' && path.startsWith('/marketplace/lawyers/')) {
      if (!listed) throw ApiError(404, message: 'Not Found');
      if (path.endsWith('/services')) return {'items': _services};
      return _public;
    }
    return const <String, dynamic>{};
  }

  static const _services = [
    {'id': 'svc-1', 'title': "Ajrashish bo'yicha maslahat", 'category_title': 'Оила ва никоҳ'},
    {'id': 'svc-2', 'title': 'Sudda vakillik (fuqarolik ishlari)', 'category_title': 'Суд ва низолар'},
    {'id': 'svc-4', 'title': 'Ijara shartnomasini tekshirish va xulosa', 'category_title': 'Уй-жой ва кўчмас мулк'},
  ];

  static const _public = {
    'user_id': 'u-seller',
    'lawyer_name': 'Dilnoza Rahimova',
    'seller_type': 'advokat',
    'verification_badge': {'visible': true, 'label': 'Tasdiqlangan'},
    'rating_status': 'rated',
    'rating': 4.9,
    'reviews_count': 27,
    'region': 'tashkent',
    'district': 'Yunusobod tumani',
    'specializations': ['family-divorce', 'family-alimony', 'realestate-housing-disputes', 'court-representation'],
    'languages': ['uz', 'ru', 'en'],
    'bio':
        "12 yildan beri oila va uy-joy nizolari bilan shug'ullanaman. Ijara va oldi-sotdi shartnomalarini "
        "tekshiraman, sudgacha kelishuvga erishishga yordam beraman. Har bir mijoz bilan aniq reja tuzib ishlayman.",
    'advocate_active_experience_years': 12.2,
    'total_cases': 64,
    'success_rate': 86,
    'completed_orders': 58,
    'bar_association': "Toshkent shahar advokatlar hay'ati",
    'organization_name': '"Adolat" advokatlik byurosi',
    'reviews': [
      {
        'id': 'r1',
        'rating': 5,
        'comment': "Juda tez javob berdi, hujjatlarni tushunarli qilib tayyorlab berdi. Rahmat!",
        'author_name': 'Aziz K.',
        'created_at': '2026-11-02T10:00:00Z',
      },
      {
        'id': 'r2',
        'rating': 4.5,
        'comment': "Sudgacha kelishuvga erishdik, maslahatlari foydali bo'ldi.",
        'author_name': 'Malika R.',
        'created_at': '2026-10-18T10:00:00Z',
      },
    ],
  };
}

/// Hisob yozuvi va ommaviy profil omborini soxta API bilan almashtiradi.
List<Override> sellerProfilePreviewOverrides({bool listed = true, bool yurist = false, PreviewSellerAccountApi? api}) =>
    [
      sellerAccountRepositoryProvider.overrideWithValue(
        SellerAccountRepository(SellerAccountApi(api ?? PreviewSellerAccountApi(listed: listed, yurist: yurist))),
      ),
    ];

/// Xotiradagi sozlamalar (til, tema) — Profil tabi ularni o'qiydi.
Future<Prefs> previewPrefs([Map<String, Object> values = const {}]) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(values);
  return Prefs(await SharedPreferences.getInstance());
}

/// Advokat/yurist profil sahifalarining to'liq soxta holati: sessiya
/// ([role], [limited]), umumiy holat (darvoza, socket, hisoblagichlar, ilova
/// qulfi), kabinet bo'limi va hisob yozuvi. [prefs] — til va tema (Profil
/// tabi uchun majburiy, qolgan sahifalarga shart emas); [session] — boshqa
/// sessiya (masalan, o'zgacha kabinet javobi bilan).
List<Override> sellerProfileOverrides({
  String role = 'advokat',
  bool limited = false,
  bool listed = true,
  PreviewSellerAccountApi? api,
  Prefs? prefs,
  SessionController Function()? session,
}) => [
  if (prefs != null) prefsProvider.overrideWithValue(prefs),
  sessionProvider.overrideWith(session ?? () => PreviewSellerRoleSession(role: role, limited: limited)),
  ...sellerBasePreviewOverrides().skip(1),
  ...sellerCabinetPreviewOverrides(),
  ...sellerProfilePreviewOverrides(listed: listed && !limited, yurist: role == 'yurist', api: api),
];
