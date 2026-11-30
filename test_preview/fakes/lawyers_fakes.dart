// Mutaxassislar bo'limi uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
// Faqat shu bo'limning repozitoriysi almashtiriladi: sessiya, socket va router
// boshqa joydan (`base_fakes.dart`) keladi. Tarmoqqa hech
// narsa ketmaydi.
//
// ID'lar bosh sahifa soxta ma'lumoti bilan bir xil (`u1`..`u3`): bosh sahifadagi
// mutaxassis kartasidan profilga o'tish ham ishlaydi.
import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/achievements_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';

import 'lawyers_catalog_fakes.dart';

/// Profil ekrani uchun mutaxassis (Dilnoza Rahimova).
const lawyersPreviewLawyerId = 'u1';

/// Xizmat sahifasi uchun xizmat ("Ijara shartnomasini tekshirish va xulosa").
const lawyersPreviewServiceId = 'svc-rent';

/// Mutaxassis tanlanmagan xizmat sahifasi uchun: "Ijara shartnomasini
/// tayyorlash" (katalogda; ikki mutaxassis taklif qiladi).
final lawyersPreviewAutoServiceId = previewCatalogServices['uy_joy_va_kochmas_mulk']![1].$1;

/// Xizmat pasportlari (`GET /services/{id}/passport`); qolganlari — 404.
final Map<String, Map<String, dynamic>> _passports = {
  lawyersPreviewServiceId: {
    'service': {
      'id': lawyersPreviewServiceId,
      'description':
          "Ijara shartnomasini bandma-band tekshiramiz: depozit, muddat va bekor qilish shartlari. "
          "Xavfli bandlarni ko'rsatib, yozma xulosa va uy egasiga yuboriladigan takliflar matnini beramiz.",
    },
    'passport': {
      'standard_duration': '3',
      'urgent_duration': '1',
      'format': 'online',
      'executor_types': ['yurist', 'advokat'],
      'required_documents': [
        'Ijara shartnomasi (nusxa yoki surat)',
        "Uy egasi bilan yozishmalar (bo'lsa)",
        'Uy-joy hujjatlari',
      ],
    },
  },
  lawyersPreviewAutoServiceId: {
    'service': {
      'id': lawyersPreviewAutoServiceId,
      'description':
          "Ижара шартномасини сизнинг шартларингиз асосида тайёрлаймиз: муддат, тўлов, депозит ва "
          "томонларнинг мажбуриятлари аниқ ёзилади.",
    },
    'passport': {
      'standard_duration': '2-3',
      'format': 'Онлайн',
      'executor_type': 'юрист',
      'required_documents': ['Паспорт нусхаси', 'Уй-жой ҳужжати (кадастр)'],
    },
  },
};

/// Kategoriya kaliti → backenddagi (kirill) nomi.
String _categoryTitle(String key) =>
    previewServiceCategories.firstWhere((c) => c['id'] == previewCategoryId(key))['title']! as String;

Map<String, dynamic> _svc(String id, String title, {num minutes = 0, String category = ''}) => {
  'service_id': id,
  'title': title,
  'delivery_minutes': minutes,
  if (category.isNotEmpty) 'category_id': previewCategoryId(category),
  if (category.isNotEmpty) 'category_title': _categoryTitle(category),
};

/// Katalogdagi xizmat taklifi ([previewCatalogServices] dan).
Map<String, dynamic> _offer(String category, int index, {num minutes = 1440}) {
  final (id, title) = previewCatalogServices[category]![index];
  return _svc(id, title, minutes: minutes, category: category);
}

/// Sotuvchining kategoriyalari (kalitlar bo'yicha).
List<Map<String, dynamic>> _cats(List<String> keys) => [
  for (final k in keys)
    previewServiceCategories
        .where((c) => c['id'] == previewCategoryId(k))
        .map((c) => {'id': c['id'], 'title': c['title'], 'slug': c['slug']})
        .first,
];

final List<Map<String, dynamic>> _sellers = [
  {
    'user_id': 'u1',
    'lawyer_name': 'Dilnoza Rahimova',
    'seller_type': 'advokat',
    'lexgo_verified': true,
    'region': 'tashkent',
    'district': 'Yunusobod tumani',
    'rating_status': 'rated',
    'rating': 4.9,
    'reviews_count': 27,
    'experience_years': 12,
    'total_cases': 64,
    'success_rate': 87,
    'completed_orders': 58,
    'online_now': true,
    'languages': ['uz', 'ru'],
    'bar_association': 'Toshkent shahar advokatlar hududiy boshqarmasi',
    'bio':
        "12 yildan beri oila va uy-joy nizolari bilan shug'ullanaman. Ijara va oldi-sotdi "
        "shartnomalarini tekshiraman, sudgacha kelishuvga erishishga yordam beraman. Har bir mijoz "
        "bilan aniq reja tuzib ishlayman: muammo tahlili, hujjatlar ro'yxati, keyingi qadamlar va "
        "taxminiy muddatlar. Sudda vakillik ham qilaman.",
    'specializations': ['family', 'realEstate'],
    'categories': _cats(['oila_nikoh_va_ajrashish', 'uy_joy_va_kochmas_mulk', 'sud_va_nizolarni_hal_qilish']),
    'services': [
      _svc(
        lawyersPreviewServiceId,
        'Ijara shartnomasini tekshirish va xulosa',
        minutes: 1440,
        category: 'uy_joy_va_kochmas_mulk',
      ),
      _svc('svc-divorce', "Ajrashish va aliment bo'yicha maslahat", minutes: 120, category: 'oila_nikoh_va_ajrashish'),
      _svc('svc-court', 'Sudda vakillik (fuqarolik ishi)', minutes: 10080, category: 'sud_va_nizolarni_hal_qilish'),
      _offer('uy_joy_va_kochmas_mulk', 1),
      _offer('uy_joy_va_kochmas_mulk', 5),
      _offer('uy_joy_va_kochmas_mulk', 3),
      _offer('oila_nikoh_va_ajrashish', 1),
      _offer('oila_nikoh_va_ajrashish', 4),
      _offer('sud_va_nizolarni_hal_qilish', 1),
    ],
  },
  {
    'user_id': 'u2',
    'lawyer_name': 'Jasur Karimov',
    'seller_type': 'yurist',
    'lexgo_verified': true,
    'region': 'samarkand',
    'rating_status': 'rated',
    'rating': 4.7,
    'reviews_count': 14,
    'experience_years': 6,
    'total_cases': 31,
    'success_rate': 81,
    'languages': ['uz'],
    'specializations': ['labor'],
    'categories': _cats(['mehnat_va_ish_haqi']),
    'services': [
      _svc('svc-labor', "Ishdan noqonuniy bo'shatish bo'yicha maslahat", minutes: 60, category: 'mehnat_va_ish_haqi'),
      _svc('svc-salary', 'Ish haqini undirish uchun ariza', minutes: 1440, category: 'mehnat_va_ish_haqi'),
      _offer('mehnat_va_ish_haqi', 0),
      _offer('mehnat_va_ish_haqi', 2),
      _offer('mehnat_va_ish_haqi', 3),
      _offer('mehnat_va_ish_haqi', 5),
    ],
  },
  {
    'user_id': 'u3',
    'lawyer_name': 'Malika Tursunova',
    'seller_type': 'advokat',
    'lexgo_verified': true,
    'region': 'tashkent',
    'rating_status': 'rated',
    'rating': 5.0,
    'reviews_count': 9,
    'experience_years': 9,
    'total_cases': 12,
    'success_rate': 92,
    'languages': ['uz', 'ru', 'en'],
    'specializations': ['criminal'],
    'categories': _cats(['jinoyat_ishlari']),
    'availability': {'status': 'offline'},
    'services': [
      _svc('svc-defense', 'Tergov bosqichida himoya', minutes: 4320, category: 'jinoyat_ishlari'),
      _offer('jinoyat_ishlari', 0),
      _offer('jinoyat_ishlari', 3),
      _offer('jinoyat_ishlari', 6),
    ],
  },
  {
    'user_id': 'u4',
    'lawyer_name': 'Sardor Aliyev',
    'seller_type': 'yurist',
    'lexgo_verified': true,
    'region': 'fergana',
    'rating_status': 'unrated',
    'experience_years': 3,
    'languages': ['uz', 'ru'],
    'specializations': ['economic'],
    'categories': _cats(['biznes_yoki_tashkilot_ochish_va_yopish', 'qarz_va_pul_undirish']),
    'online_now': true,
    'services': [
      _svc(
        'svc-llc',
        "MChJ ochish va ro'yxatdan o'tkazish",
        minutes: 2880,
        category: 'biznes_yoki_tashkilot_ochish_va_yopish',
      ),
      _offer('biznes_yoki_tashkilot_ochish_va_yopish', 5),
      _offer('qarz_va_pul_undirish', 5),
    ],
  },
  {
    'user_id': 'u5',
    'lawyer_name': 'Nodira Yusupova',
    'seller_type': 'advokat',
    'lexgo_verified': true,
    'region': 'bukhara',
    'rating_status': 'rated',
    'rating': 4.8,
    'reviews_count': 19,
    'experience_years': 15,
    'total_cases': 40,
    'success_rate': 85,
    'languages': ['uz'],
    'specializations': ['inheritance'],
    'categories': _cats(['meros']),
    'services': [
      _svc('svc-heir', 'Meros hujjatlarini rasmiylashtirish', minutes: 4320, category: 'meros'),
      _offer('meros', 0),
      _offer('meros', 3),
      _offer('meros', 2),
    ],
  },
  {
    'user_id': 'u6',
    'lawyer_name': 'Bekzod Ergashev',
    'seller_type': 'yurist',
    'lexgo_verified': true,
    'region': 'namangan',
    'rating_status': 'rated',
    'rating': 4.6,
    'reviews_count': 7,
    'experience_years': 5,
    'languages': ['uz'],
    'specializations': ['civil'],
    'categories': _cats(['avtomobil_va_avariya', 'qarz_va_pul_undirish', 'uy_joy_va_kochmas_mulk']),
    'services': [
      _svc('svc-crash', "Avtohalokat (YTH) bo'yicha zararni undirish", minutes: 2880, category: 'avtomobil_va_avariya'),
      _offer('avtomobil_va_avariya', 3),
      _offer('qarz_va_pul_undirish', 5),
      _offer('qarz_va_pul_undirish', 4),
      _offer('uy_joy_va_kochmas_mulk', 1),
      _offer('uy_joy_va_kochmas_mulk', 5),
    ],
  },
  // Tasdiqlanmagan — ommaviy ro'yxatda ko'rinmaydi.
  {'user_id': 'u-x', 'lawyer_name': 'Tasdiqlanmagan Yurist', 'seller_type': 'yurist', 'lexgo_verified': false},
];

final List<Map<String, dynamic>> _reviews = [
  {
    'id': 'r1',
    'rating': 5,
    'comment':
        "Juda tez javob berdi va ijara shartnomasidagi xavfli bandlarni tushuntirib berdi. "
        'Uy egasi bilan kelishib oldik. Rahmat!',
    'author_name': 'Aziza M.',
    'created_at': '2026-10-28T09:00:00Z',
    'reply': "Rahmat, Aziza! Muammo hal bo'lganidan xursandman.",
  },
  {
    'id': 'r2',
    'rating': 5,
    'comment': "Professional yondashuv: barcha hujjatlarni o'zi tayyorladi, sudga bormasdan masala yopildi.",
    'author_name': 'Bobur Toshmatov',
    'created_at': '2026-10-12T15:30:00Z',
  },
  {
    'id': 'r3',
    'rating': 4,
    'comment': 'Yaxshi maslahat berdi, faqat javob biroz kechikdi.',
    'created_at': '2026-09-30T11:10:00Z',
  },
];

Map<String, dynamic> _sellerById(String userId) =>
    _sellers.firstWhere((s) => s['user_id'] == userId, orElse: () => {..._sellers.first, 'user_id': userId});

/// Soxta repozitoriy: barcha so'rovlar darhol (yoki [hangList] — hech qachon) javob beradi.
class PreviewLawyersRepository implements LawyersRepository {
  PreviewLawyersRepository({
    this.hangList = false,
    this.hangDetail = false,
    this.hangCategories = false,
    this.noPassport = false,
    this.busySeller = '',
    this.extraReviews = 0,
  });

  /// Shu mutaxassis profili "band".
  final String busySeller;

  /// [lawyersPreviewLawyerId] ga qo'shimcha sharhlar soni (xizmat sahifasida "Batafsil").
  final int extraReviews;

  /// Pasport yo'q (404): hujjatlar qatori va "Xizmat haqida batafsil" ko'rinmaydi.
  final bool noPassport;

  /// Ro'yxat hech qachon yuklanmaydi (skelet holatini ko'rish uchun).
  final bool hangList;

  /// Profil (va xizmat sahifasi) hech qachon yuklanmaydi.
  final bool hangDetail;

  /// Xizmatlar tabining kategoriyalari hech qachon yuklanmaydi (skelet).
  final bool hangCategories;

  @override
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) {
    if (hangList) return Completer<MarketListPage>().future;
    return Future.value(
      MarketListPage.fromJson({
        'items': _sellers,
        'total': _sellers.length,
        'meta': {
          'seller_types': ['advokat', 'yurist'],
          // Backenddagidek aralash: kod va nom (filtrda bitta tilga keltiriladi).
          'languages': ['O‘zbekcha', 'Ruscha', 'uz', 'ru', 'en'],
          'services': [
            for (final e in previewCatalogServices.entries)
              for (final (id, title) in e.value) {'id': id, 'title': title, 'category_id': previewCategoryId(e.key)},
          ],
        },
      }),
    );
  }

  /// AI qidiruv: uy-joy/ijara/oila so'zlari — 2 ta moslik, ish/maosh — 1 ta,
  /// boshqa so'rov — hech narsa (bo'sh holatni ko'rish uchun).
  @override
  Future<MarketAiResult> aiSearch(
    String query, {
    String region = '',
    String sellerType = '',
    CancelToken? cancelToken,
  }) async {
    final q = query.toLowerCase();
    bool has(List<String> words) => words.any(q.contains);
    if (has(['ijara', 'uy', 'depozit', 'shartnoma', 'oila', 'aliment', 'ajrash'])) {
      return MarketAiResult.fromJson({
        'items': [
          {
            'user_id': 'u1',
            'match_score': 0.94,
            'match_reasons': [
              "Uy-joy va ijara nizolari bo'yicha 12 yillik tajriba",
              'Ijara shartnomasini tekshirish xizmati bor',
            ],
          },
          {
            'user_id': 'u6',
            'match_score': 0.71,
            'match_reasons': ['Fuqarolik nizolarida sudgacha kelishuv'],
          },
        ],
        'summary': "Ijara va uy-joy nizolari bo'yicha tajribali mutaxassislar.",
        'suggested_services': [
          {'id': lawyersPreviewServiceId, 'title': 'Ijara shartnomasini tekshirish'},
          {'id': 'svc-court', 'title': 'Sudda vakillik'},
        ],
      }, query: query);
    }
    if (has(['ish', 'maosh', 'mehnat', "bo'shat"])) {
      return MarketAiResult.fromJson({
        'items': [
          {
            'user_id': 'u2',
            'match_score': 0.9,
            'match_reasons': ["Mehnat nizolari bo'yicha 6 yillik tajriba"],
          },
        ],
        'summary': 'Mehnat huquqi mutaxassisi.',
      }, query: query);
    }
    return MarketAiResult.fromJson({'items': const <Object>[]}, query: query);
  }

  @override
  Future<List<CategoryNode>> categoryTree() async => const [];

  /// Xizmatlar tabining kartalari (backenddagi 33 kategoriya).
  @override
  Future<List<ServiceCategory>> serviceCategories() {
    if (hangCategories) return Completer<List<ServiceCategory>>().future;
    return Future.value(ServiceCategory.listFromJson(previewServiceCategories));
  }

  /// Kategoriya katalogi (`services_url`, [previewCatalogJson]): kategoriyadagi
  /// hamma xizmat — sotuvchilar taklif qilmaganlari "Mutaxassisni Tezkor
  /// Himoya tanlaydi" bo'lib ko'rinadi.
  @override
  Future<List<CatalogService>> categoryServices(ServiceCategory category) async =>
      CatalogService.listFromJson(previewCatalogJson(category.id));

  /// Tezkor navbatchi advokat katalogi (`docs/backend_samples/urgent-advokat_catalog.json` dagi 6 tur).
  @override
  Future<Set<String>> dutyServiceKinds() async => const {
    'video_consultation',
    'express_video_consultation',
    'traffic_accident_consultation',
    'chat_consultation',
    'second_opinion_single',
    'second_opinion_group',
  };

  @override
  Future<MarketSellerDetail> seller(String userId) {
    if (hangDetail) return Completer<MarketSellerDetail>().future;
    return Future.value(
      MarketSellerDetail.fromJson({
        ..._sellerById(userId),
        if (userId == busySeller) 'availability': {'status': 'offline'},
        'reviews': userId == 'u1'
            ? [
                ..._reviews,
                for (var i = 0; i < extraReviews; i++)
                  {
                    'id': 'rx$i',
                    'rating': 5,
                    'comment': "Hammasi tushunarli va o'z vaqtida bo'ldi.",
                    'author_name': ['Sardor K.', 'Nilufar A.', 'Jasur T.'][i % 3],
                    'created_at': '2026-09-${(20 - i).toString().padLeft(2, '0')}T10:00:00Z',
                  },
              ]
            : _reviews.take(1).toList(),
      }),
    );
  }

  @override
  Future<List<MarketService>> sellerServices(String userId) async => (await seller(userId)).seller.services;

  @override
  Future<AchievementsPage> achievements(String userId, {int offset = 0, int limit = 20}) async =>
      AchievementsPage.fromJson({
        'items': [
          {
            'id': 'a1',
            'process_stage': 'appeal',
            'process_stage_label': 'Apellyatsiya instansiyasi',
            'result_scope': 'full',
            'result_scope_label': "Da'vo to'liq qanoatlantirildi",
            'category_title': 'Уй-жой ва кўчмас мулк',
            'year': 2025,
            'public_description': "Ijarachining depoziti va zarari to'liq undirildi.",
            'lexgo_verified': true,
            'verified_at': '2026-02-11T10:00:00Z',
          },
          {
            'id': 'a2',
            'process_stage': 'first_instance',
            'process_stage_label': 'Birinchi instansiya',
            'result_scope': 'settlement',
            'result_scope_label': 'Kelishuv bitimi',
            'category_title': 'Оила ва никоҳ',
            'year': 2024,
            'lexgo_verified': true,
          },
        ],
      });

  @override
  Future<SellerRating> rating(String userId) async => SellerRating.fromJson({
    'rating_status': 'rated',
    'public_rating': 4.9,
    'ranking_score': 92,
    'reviews_count': 27,
    'components': {
      'client_reviews': 96,
      'completion_rate': 91,
      'acceptance_rate': 88,
      'response_score': 84,
      'verified_experience': 100,
      'verified_achievements': 70,
    },
    'metrics': {
      'completed_orders': 58,
      'terminal_orders': 62,
      'average_response_seconds': 1500,
      'verified_experience_years': 12,
    },
    'calculated_at': '2026-11-13T06:00:00Z',
  });

  @override
  Future<ServicePassport?> servicePassport(String serviceId) async {
    final body = noPassport ? null : _passports[serviceId];
    return body == null ? null : ServicePassport.fromJson(body);
  }

  @override
  Future<PrivateChatRoom?> privateChat(String sellerUserId) async => null;
}

/// Mutaxassislar bo'limining soxta repozitoriysi (boshqa bo'limlar bilan bitta
/// `ProviderScope` da ishlatiladi).
List<Override> lawyersPreviewOverrides() => [lawyersRepositoryProvider.overrideWithValue(PreviewLawyersRepository())];
