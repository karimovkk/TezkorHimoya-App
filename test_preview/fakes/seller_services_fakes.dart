// "Xizmatlarim" (advokat/yurist tabi, 2026-11-21) uchun soxta ma'lumot:
// ko'rinish (preview) va testlar. Tarmoqqa hech narsa ketmaydi —
// `ApiClient.send` o'rniga xotiradagi holat: holat, o'chirish va xizmat
// qoidalarini qabul qilish ham ishlaydi. Har so'rov [calls] ga
// yoziladi (testlar tekshiradi).
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

import 'base_fakes.dart';
import 'seller_cabinet_fakes.dart' show previewSellerCabinetJson;

/// Ko'rinish holati.
enum PreviewServicesCase {
  /// Uch guruh: ko'rinmaydiganlar (sozlamalar yakunlanmagan, yangi qoidalar, nofaol),
  /// ko'rinadiganlar va pauzadagi.
  full,

  /// Hali xizmat qo'shilmagan.
  empty,

  /// Profil tasdiqlanmagan (hamma xizmat yashirin, tepada eslatma).
  unverified,

  /// Faqat ko'rinadigan va pauzadagi xizmatlar (sababsiz).
  calm,

  /// 12 ta xizmat — qidiruv chiqadi (8 tadan ko'p).
  many,
}

typedef PreviewCall = ({String method, String path, Object? body, Map<String, dynamic>? query});

/// Kategoriya daraxti (`GET /service-categories/tree`) — haqiqiy slug'lar
/// (`docs/backend_samples/marketplace_service-category-tree.json` dan), id lar qisqa.
const previewServiceCategoryTree = [
  {'id': 'cat-meros', 'slug': 'meros', 'title': 'Мерос'},
  {'id': 'cat-housing', 'slug': 'uy-joy-va-kochmas-mulk', 'title': 'Уй-жой ва кўчмас мулк'},
  {'id': 'cat-family', 'slug': 'cat-oila-nikoh-va-ajrashish-812e4cbf94', 'title': 'Оила, никоҳ ва ажрашиш'},
  {'id': 'cat-court', 'slug': 'cat-sud-va-nizolarni-hal-qilish-8a4fea5ffd', 'title': 'Суд ва низоларни ҳал қилиш'},
  {'id': 'cat-debt', 'slug': 'cat-qarz-va-pul-undirish-55f1b7500d', 'title': 'Қарз ва пул ундириш'},
  {'id': 'cat-labour', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61', 'title': 'Меҳнат ва иш ҳақи'},
  {'id': 'cat-tax', 'slug': 'cat-soliq-masalalari-64076b7ea3', 'title': 'Солиқ масалалари'},
  {'id': 'cat-crime', 'slug': 'jinoyat-ishlari', 'title': 'Жиноят ишлари'},
];

/// Xizmat elementi. [setup] — sozlamalari veb-kabinetda yakunlangan (backend yakuniy qiymatni bergan: musbat
/// son; qiymatning o'zi ilovada o'qilmaydi).
Map<String, dynamic> _svc(
  String id,
  String title,
  String categoryId, {
  required String status,
  bool setup = true,
  bool visible = true,
  String note = '',
  bool catalogActive = true,
}) => {
  'id': id,
  'title_uz_latn': title,
  'title_ru': title,
  'category_id': categoryId,
  'is_active': catalogActive,
  'status': status,
  'effective_price': setup ? 1 : 0,
  'experience_note': note,
  'is_marketplace_visible': visible,
};

/// Xizmatlarim endpointlarining xotiradagi javoblari.
class PreviewSellerServicesApi extends ApiClient {
  PreviewSellerServicesApi({
    this.kind = PreviewServicesCase.full,
    this.gateClosed = true,
    this.acceptingOrders = true,
    this.acceptingFails = false,
  }) : super(tokens: SecureStore()) {
    if (!gateClosed) _accepted.addAll(['rule-1', 'rule-2']);
    _services = switch (kind) {
      PreviewServicesCase.empty => [],
      PreviewServicesCase.many => [
        _visibleOne(),
        _visibleTwo(),
        _pausedOne(),
        for (final (i, t) in const [
          "Aliment undirish bo'yicha da'vo",
          'Mehnat shartnomasini tekshirish',
          "Uy oldi-sotdi shartnomasini tekshirish",
          'Meros ulushini aniqlash',
          "Soliq tekshiruvi bo'yicha e'tiroz",
          'Kredit shartnomasi bo\'yicha maslahat',
          "Iste'molchi huquqlari bo'yicha shikoyat",
          'Avtohalokat bo\'yicha zararni undirish',
          'Notarial hujjatlarni tekshirish',
        ].indexed)
          _svc('svc-extra-$i', t, 'cat-court', status: 'active'),
      ],
      PreviewServicesCase.calm => [_visibleOne(), _visibleTwo(), _pausedOne()],
      PreviewServicesCase.unverified => [
        {..._visibleOne(), 'is_marketplace_visible': false},
        {..._pausedOne(), 'is_marketplace_visible': false},
      ],
      PreviewServicesCase.full => [
        _svc(
          'svc-meros',
          'Meros hujjatlarini rasmiylashtirish',
          'cat-meros',
          status: 'active',
          setup: false,
          visible: false,
        ),
        _svc(
          'svc-rent',
          'Ijara shartnomasini tekshirish va huquqiy xulosa',
          'cat-housing',
          status: 'rules_pending',
          visible: false,
        ),
        _svc(
          'svc-labour',
          "Ishdan noqonuniy bo'shatish bo'yicha maslahat",
          'cat-labour',
          status: 'inactive',
          visible: false,
        ),
        _visibleOne(),
        _visibleTwo(),
        _pausedOne(),
      ],
    };
  }

  final PreviewServicesCase kind;

  /// Umumiy qoidalar darvozasi yopiq (2 ta qoida qabul qilinmagan).
  final bool gateClosed;

  /// Buyurtma qabul qilinyapti (`GET /lawyers/me/accepting-orders`).
  bool acceptingOrders;

  /// `PUT /lawyers/me/accepting-orders` rad etiladi (503).
  final bool acceptingFails;

  final calls = <PreviewCall>[];
  late List<Map<String, dynamic>> _services;

  /// Qabul qilingan qoidalar.
  final _accepted = <String>{'rule-0'};

  static Map<String, dynamic> _visibleOne() => _svc(
    'svc-divorce',
    "Ajrashish bo'yicha maslahat",
    'cat-family',
    status: 'active',
    note: "120 dan ortiq ajrashish ishini olib borganman — aliment va mol-mulk bo'linishi bo'yicha.",
  );

  static Map<String, dynamic> _visibleTwo() =>
      _svc('svc-court', 'Sudda vakillik (fuqarolik ishlari)', 'cat-court', status: 'active');

  static Map<String, dynamic> _pausedOne() => _svc(
    'svc-debt',
    "Qarzni undirish bo'yicha da'vo tayyorlash",
    'cat-debt',
    status: 'paused',
    visible: false,
    note: "Ijro varaqasi va MIB bilan 8 yillik tajriba.",
  );

  /// Shu yo'lga yuborilgan so'rovlar.
  List<PreviewCall> to(String path) => calls.where((c) => c.path == path).toList();

  Map<String, dynamic>? _serviceOf(String id) => _services.where((s) => s['id'] == id).firstOrNull;

  Map<String, dynamic> get _profile => {
    'user_id': 'u-seller',
    'seller_type': 'advokat',
    'is_verified': kind != PreviewServicesCase.unverified,
    'verification_status': kind == PreviewServicesCase.unverified ? 'pending' : 'approved',
  };

  List<Map<String, dynamic>> get _rules => [
    {
      'id': 'rule-1',
      'title': 'Mijoz bilan muloqot qoidalari',
      'version': '3',
      'scope_type': 'global',
      'effective_at': '2026-11-01T00:00:00Z',
      'body':
          '<p>Mijoz bilan faqat Tezkor Himoya ichida yozishasiz va qo\'ng\'iroq qilasiz.</p>'
          '<ul><li>Telefon raqam, havola va manzil yuborilmaydi.</li>'
          '<li>Javob muddati — buyurtmada ko\'rsatilgan vaqt.</li></ul>'
          '<p>Qoida buzilsa, xizmat vaqtincha to&#39;xtatiladi.</p>',
      'accepted': _accepted.contains('rule-1'),
      if (_accepted.contains('rule-1')) 'accepted_at': '2026-11-21T09:30:00Z',
    },
    {
      'id': 'rule-2',
      'title': "Ijara shartnomalari bo'yicha xulosa talablari",
      'version': '1',
      'service_id': 'svc-rent',
      'effective_at': '2026-11-15T00:00:00Z',
      'body':
          "Xulosada shartnoma tomonlari, muddati va majburiyatlari tekshirilgani yoziladi.\n\n"
          "Kamchilik topilsa — uni tuzatish bo'yicha aniq taklif beriladi.",
      'accepted': _accepted.contains('rule-2'),
    },
    {
      'id': 'rule-0',
      'title': 'Hujjatlar bilan ishlash qoidalari',
      'version': '2',
      'scope_type': 'global',
      'effective_at': '2026-09-01T00:00:00Z',
      'body': 'Mijoz hujjatlari faqat Tezkor Himoya ichida almashiladi.',
      'accepted': true,
      'accepted_at': '2026-09-03T12:00:00Z',
    },
    {'id': 'rule-client', 'title': 'Mijoz qoidasi', 'audience': 'client', 'accepted': false},
  ];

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
    calls.add((method: method, path: path, body: body, query: query));
    final b = body is Map ? Map<String, dynamic>.from(body) : const <String, dynamic>{};
    switch ((method, path)) {
      case ('GET', '/lawyers/me/services/manage'):
        return {'profile': _profile, 'items': _services};
      case ('GET', '/service-categories/tree'):
        return {'items': previewServiceCategoryTree};
      case ('GET', '/marketplace/service-rules'):
        return {
          'items': _rules,
          'all_accepted': _accepted.containsAll(['rule-1', 'rule-2']),
        };
      case ('GET', '/lawyers/me/accepting-orders'):
        return {'enabled': acceptingOrders};
      case ('PUT', '/lawyers/me/accepting-orders'):
        if (acceptingFails) throw ApiError(503, code: 'service_unavailable');
        acceptingOrders = b['enabled'] == true;
        return {'enabled': acceptingOrders};
    }
    if (method == 'POST' && path.startsWith('/marketplace/service-rules/') && path.endsWith('/accept')) {
      final id = Uri.decodeComponent(path.split('/')[3]);
      _accepted.add(id);
      if (id == 'rule-1' || id == 'rule-2') {
        final rent = _serviceOf('svc-rent');
        // Backend: qoidalar qabul qilingach avval faol bo'lgan xizmat o'zi tiklanadi.
        if (rent != null && _accepted.containsAll(['rule-1', 'rule-2'])) {
          rent
            ..['status'] = 'active'
            ..['is_marketplace_visible'] = true;
        }
      }
      return {
        'rule_id': id,
        'accepted': true,
        'accepted_at': '2026-11-21T10:00:00Z',
        'all_accepted': _accepted.containsAll(['rule-1', 'rule-2']),
      };
    }
    if (method == 'PATCH' && path.startsWith('/marketplace/me/services/')) {
      final id = Uri.decodeComponent(path.split('/')[4]);
      final item = _serviceOf(id);
      if (b['enabled'] == true && item?['status'] == 'rules_pending' && !_accepted.containsAll(['rule-1', 'rule-2'])) {
        throw ApiError(
          422,
          code: 'service_rules_acceptance_required',
          data: {
            'detail': {
              'code': 'service_rules_acceptance_required',
              'missing_rule_ids': ['rule-2'],
            },
          },
        );
      }
      return {'enabled': b['enabled'] ?? true};
    }
    if (path.startsWith('/lawyers/me/services/')) {
      final rest = path.substring('/lawyers/me/services/'.length).split('/');
      final id = Uri.decodeComponent(rest.first);
      final item = _serviceOf(id);
      if (method == 'DELETE') {
        _services.removeWhere((s) => s['id'] == id);
        return const <String, dynamic>{};
      }
      if (item != null && method == 'PATCH' && rest.length > 1 && rest[1] == 'status') {
        item
          ..['status'] = b['status']
          ..['is_marketplace_visible'] = b['status'] == 'active' && ((item['effective_price'] as num?) ?? 0) > 0;
        return item;
      }
    }
    if (path == '/notifications/unread-count') return const {'count': 2};
    return const <String, dynamic>{};
  }
}

/// Kirgan yurist (tasdiqlangan yoki [limited] — tekshiruvda).
class PreviewYuristSession extends SessionController {
  PreviewYuristSession({this.limited = false});

  final bool limited;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-yurist',
      'role': 'yurist',
      'name': 'Jasur Nazarov',
      'phone': '+998901112233',
      'lexgo_id': 'TH-300412',
      'account_status': limited ? 'pending' : 'active',
    }),
    seller: SellerAccess.fromJson({...previewSellerCabinetJson(limited: limited), 'role': 'yurist'}),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

/// Tasdiqlanmagan advokat.
class PreviewLimitedAdvocateSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': 'advokat',
      'name': 'Dilnoza Rahimova',
      'phone': '+998935551122',
      'account_status': 'pending',
    }),
    seller: SellerAccess.fromJson(previewSellerCabinetJson(limited: true)),
  );

  @override
  Future<SellerAccess?> reloadSellerAccess({bool throwOnError = false}) async => state.seller;
}

/// Sessiya turi.
enum PreviewServicesRole { advocate, yurist, limitedYurist, limitedAdvocate }

/// "Xizmatlarim" uchun to'liq holat: sotuvchi sessiyasi, socket va
/// hisoblagichlar (`base_fakes`), soxta [api] (odatda [PreviewSellerServicesApi]).
List<Override> sellerServicesPreviewOverrides(
  ApiClient api, {
  PreviewServicesRole role = PreviewServicesRole.advocate,
}) => [
  switch (role) {
    PreviewServicesRole.advocate => sessionProvider.overrideWith(PreviewSellerSession.new),
    PreviewServicesRole.yurist => sessionProvider.overrideWith(PreviewYuristSession.new),
    PreviewServicesRole.limitedYurist => sessionProvider.overrideWith(() => PreviewYuristSession(limited: true)),
    PreviewServicesRole.limitedAdvocate => sessionProvider.overrideWith(PreviewLimitedAdvocateSession.new),
  },
  ...basePreviewOverrides().skip(1),
  apiClientProvider.overrideWithValue(api),
];
