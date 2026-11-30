// Sotuvchi kabineti (advokat/yurist) uchun soxta ma'lumot: ko'rinish (preview)
// va simulyator sayohati. Tarmoqqa hech narsa ketmaydi — `ApiClient.send`
// o'rniga xotiradagi holat: xizmat holati, ish vaqti va boshqalar ham
// ishlaydi.
//
// Faqat kabinet bo'limining repozitoriylari almashtiriladi. Sessiya, Prefs,
// socket va hisoblagichlar — umumiy holatdan (`base_fakes.dart`). To'liq
// kabinet kerak bo'lsa (statistika, yangi buyurtmalar), sessiya `raw`
// maydoniga [previewSellerCabinetJson] beriladi.
import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/availability_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/availability_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_profile_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_profile_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Kabinetdagi yangi buyurtmalar (takliflar) id lari — sayohatda
/// `Routes.sellerOffer(id)` ga o'tish uchun.
const previewCabinetOfferIds = ['offer-1', 'offer-2'];

/// `GET /lawyers/me/cabinet` javobi: [limited] — tasdiqlanmagan (cheklangan)
/// kabinet, aks holda tasdiqlangan advokat Dilnoza Rahimova (base_fakes
/// sessiyasi bilan bir xil ism).
Map<String, dynamic> previewSellerCabinetJson({bool limited = false}) {
  final now = DateTime.now().toUtc();
  return {
    'account_status': limited ? 'pending' : 'active',
    'role': 'advokat',
    'limited_access': limited,
    'limited_reason': limited ? 'Hujjatlaringiz moderator tomonidan tekshirilmoqda' : '',
    'available_actions': {'accept_orders': !limited, 'secure_chat': !limited, 'calls': !limited},
    'verification': limited ? 'pending' : {'status': 'approved', 'is_verified': true},
    'profile': {
      'lawyer_name': 'Dilnoza Rahimova',
      'region': 'tashkent',
      'seller_type': 'advokat',
      'license_number': 'AD-04512',
      'reviews_count': limited ? 0 : 27,
      'rating': limited ? 0 : 4.9,
      'total_cases': 64,
    },
    'stats': limited
        ? const <String, dynamic>{}
        : const {
            'workload': {
              'active_cases': 6,
              'courts_today': 2,
              'deadlines_today': 3,
              'unread_messages': 4,
              'documents_to_review': 1,
            },
            'performance': {'response_rate': 0.96, 'acceptance_rate': 0.88, 'avg_response_minutes': 11, 'rating': 4.9},
          },
    'new_orders': limited
        ? const <Object>[]
        : [
            {
              'id': previewCabinetOfferIds[0],
              'status': 'new',
              'service': {'name': "Ajrashish bo'yicha maslahat"},
              'details': {
                'question': "Turmush o'rtog'im bilan ajrashmoqchimiz — bolalar va mol-mulk bo'yicha maslahat kerak",
                'region': 'tashkent',
              },
              'acceptance_deadline_at': now.add(const Duration(minutes: 40)).toIso8601String(),
            },
            {
              'id': previewCabinetOfferIds[1],
              'status': 'new',
              'service': {'name': "Ishdan noqonuniy bo'shatish"},
              'details': {
                'question': 'Ish beruvchi ogohlantirmasdan mehnat shartnomasini bekor qildi',
                'region': 'samarkand',
              },
              'acceptance_deadline_at': now.add(const Duration(hours: 5)).toIso8601String(),
            },
          ],
  };
}

/// [setup] — xizmat sozlamalari veb-kabinetda yakunlangan (backend yakuniy qiymatni bergan).
Map<String, dynamic> _service(
  String id,
  String title,
  String category, {
  required String status,
  bool setup = true,
  bool visible = true,
  String note = '',
}) => {
  'id': id,
  'title_uz_latn': title,
  'title_ru': title,
  'category_title': category,
  'is_active': true,
  'status': status,
  'effective_price': setup ? 1 : 0,
  'experience_note': note,
  'is_marketplace_visible': visible,
};

/// Kabinet bo'limi endpointlarining xotiradagi javoblari.
class PreviewSellerCabinetApi extends ApiClient {
  PreviewSellerCabinetApi() : super(tokens: SecureStore());

  Map<String, dynamic> _profile = {
    'lawyer_name': 'Dilnoza Rahimova',
    'languages': ['uz', 'ru', 'en'],
    'specializations': [
      'family-divorce',
      'family-alimony',
      'family-property-division',
      'realestate-housing-disputes',
      'court-representation',
      'court-appeal',
      'debt-court-recovery',
    ],
    'region': 'tashkent',
    'district': 'Yunusobod tumani',
    'bio':
        "12 yildan beri oila va uy-joy nizolari bilan shug'ullanaman. Ijara va oldi-sotdi shartnomalarini "
        "tekshiraman, sudgacha kelishuvga erishishga yordam beraman. Har bir mijoz bilan aniq reja tuzib ishlayman.",
    'education': "Toshkent davlat yuridik universiteti, magistratura",
    'license_number': 'AD-04512',
    'bar_association': 'Toshkent shahar advokatlar hay\'ati',
    'advocate_structure': 'byuro',
    'organization_name': '"Adolat" advokatlik byurosi',
    'experience_years': 12,
    'lawyer_experience_years': 3,
    'advocate_status_started_at': '2013-09-02',
    'advocate_status_verification_status': 'approved',
    'advocate_active_experience_years': 12.2,
    'total_cases': 64,
    'wins_count': 41,
    'partial_wins_count': 14,
    'success_rate': 86,
  };

  final _services = <Map<String, dynamic>>[
    _service(
      'svc-1',
      "Ajrashish bo'yicha maslahat",
      'Oila va nikoh',
      status: 'active',
      note: "120 dan ortiq ajrashish ishini olib borganman — aliment va mol-mulk bo'linishi bo'yicha.",
    ),
    _service('svc-2', 'Sudda vakillik (fuqarolik ishlari)', 'Sud va nizolar', status: 'active'),
    _service(
      'svc-3',
      "Uy-joy nizosi bo'yicha hujjatlar tayyorlash",
      'Uy-joy va kochmas mulk',
      status: 'paused',
      visible: false,
      note: "Ijara va oldi-sotdi shartnomalari bo'yicha 8 yillik tajriba.",
    ),
  ];

  Map<String, dynamic> _availability = {
    'availability': {
      'timezone': 'Asia/Tashkent',
      'weekly': [
        for (var d = 0; d < 5; d++) {'day': d, 'enabled': true, 'start': '09:00', 'end': '18:00'},
        {'day': 5, 'enabled': true, 'start': '10:00', 'end': '15:00'},
        {'day': 6, 'enabled': false, 'start': '10:00', 'end': '14:00'},
      ],
      'exceptions': <Object>[],
      'response_deadlines_minutes': {'manual': 30, 'auto': 15, 'sos': 5},
    },
    'source': 'custom',
  };

  Map<String, dynamic>? _serviceOf(String id) => _services.where((s) => s['id'] == id).firstOrNull;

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
      case ('GET', '/seller-onboarding/progress'):
        return _progress;
      case ('POST', '/seller-onboarding/submit'):
        return const {'status': 'submitted'};
      case ('POST', '/lawyers/me/verifications'):
        return const <String, dynamic>{};
      case ('GET', '/lawyers/me'):
        return _profile;
      case ('PUT', '/lawyers/me'):
        _profile = {..._profile, ...b};
        return _profile;
      case ('GET', '/lawyers/me/services/manage'):
        return {
          'profile': const {
            'user_id': 'u-seller',
            'seller_type': 'advokat',
            'is_verified': true,
            'verification_status': 'approved',
          },
          'items': _services,
        };
      case ('GET', '/lawyers/me/availability'):
        return _availability;
      case ('PUT', '/lawyers/me/availability'):
        _availability = {'availability': b, 'source': 'custom'};
        return _availability;
      case ('GET', '/marketplace/me/advocate-practice'):
        return _practice;
      case ('GET', '/marketplace/me/advocate-license/config'):
        return const {
          'evidence': {
            'max_file_size_bytes': 10485760,
            'allowed_extensions': ['pdf', 'jpg', 'png'],
          },
        };
      case ('GET', '/marketplace/me/achievements/config'):
        return _achievementConfig;
      case ('GET', '/marketplace/me/achievements'):
        return _achievements;
      case ('GET', '/marketplace/me/experience'):
        return _experience;
      case ('GET', '/marketplace/me/rating'):
        return const {
          'rating_status': 'rated',
          'public_rating': 4.9,
          'ranking_score': 87.4,
          'reviews_count': 27,
          'metrics': {
            'completed_orders': 58,
            'terminal_orders': 61,
            'average_response_seconds': 660,
            'verified_experience_years': 12,
          },
        };
      case ('GET', '/service-categories'):
        return _categories;
      case ('GET', '/service-categories/tree'):
        return _tree;
      case ('GET', '/platform/policies'):
        return const <String, dynamic>{};
    }
    if (method == 'PATCH' && path.startsWith('/marketplace/me/services/')) {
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
      if (item != null && method == 'PATCH') {
        if (rest.length > 1 && rest[1] == 'status') {
          item['status'] = b['status'];
          item['is_marketplace_visible'] = b['status'] == 'active';
        }
        return item;
      }
    }
    if (method == 'GET' && path.startsWith('/marketplace/me/experience/') && path.endsWith('/history')) {
      return _history;
    }
    // Boshqa amallar (yuborish, bekor qilish) — muvaffaqiyat.
    return const <String, dynamic>{};
  }

  @override
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    onProgress?.call(1);
    return {'id': 'ev-${DateTime.now().millisecondsSinceEpoch}', 'file_name': 'hujjat.pdf', 'status': 'analyzed'};
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async =>
      throw ApiError(404, message: 'Not Found');

  static const _progress = {
    'status': 'in_progress',
    'completed_count': 2,
    'total_count': 5,
    'steps': [
      {'key': 'profile', 'title': 'Profil', 'required': true, 'completed': true},
      {'key': 'identity', 'title': 'Shaxsni tasdiqlash', 'required': true, 'completed': true},
      {'key': 'documents', 'title': 'Hujjatlar', 'required': true, 'completed': false},
      {'key': 'services', 'title': 'Xizmatlar', 'required': true, 'completed': false},
      {'key': 'pricing', 'title': 'Sozlamalar', 'required': false, 'completed': false},
    ],
  };

  static const _practice = {
    'status_started_at': '2013-09-02',
    'verification_status': 'changes_requested',
    'verified_at': '2024-03-14T10:00:00Z',
    'active_experience_days': 4371,
    'active_experience_years': 11.97,
    'suspended_days': 61,
    'suspensions': [
      {
        'id': 's1',
        'started_at': '2019-06-01',
        'ended_at': '2019-07-31',
        'reason': "O'z xohishiga ko'ra to'xtatilgan",
        'days': 61,
      },
    ],
    'certificate_number': '04512',
    'issuing_authority': "O'zbekiston Respublikasi Adliya vazirligi",
    'latest_verification': {
      'id': 'v-7',
      'status': 'changes_requested',
      'reason': "Guvohnomaning orqa tomoni ham ko'rinsin",
    },
    'legal_basis': {
      'text': "Advokatlik staji \"Advokatura to'g'risida\"gi Qonunga muvofiq, maqom berilgan kundan hisoblanadi.",
      'suspension_excluded': true,
    },
  };

  static const _achievementConfig = {
    'process_stages': [
      {'value': 'pre_investigation', 'label': 'Tergovgacha tekshiruv'},
      {'value': 'inquiry', 'label': 'Surishtiruv'},
      {'value': 'preliminary_investigation', 'label': 'Dastlabki tergov'},
      {'value': 'court', 'label': 'Sud'},
    ],
    'result_scopes': [
      {'value': 'full', 'label': "To'liq oqlov"},
      {'value': 'partial', 'label': 'Qisman yutuq'},
    ],
    'evidence': {
      'required': true,
      'min_files': 1,
      'max_files': 5,
      'max_file_size_bytes': 10485760,
      'allowed_extensions': ['pdf', 'jpg', 'png'],
    },
    'description': {'min_length': 30, 'max_length': 2000},
    'workflow': ['evidence_upload', 'submission', 'ai_advisory_analysis', 'operator_review', 'public_profile'],
  };

  static const _achievements = {
    'groups': [
      {
        'root_id': 'a1',
        'current': {
          'id': 'a1',
          'root_id': 'a1',
          'status': 'approved',
          'process_stage': 'court',
          'result_scope': 'full',
          'category_id': 'c-criminal',
          'achieved_at': '2025-06-01',
          'description': "Apellyatsiya instansiyasida mijoz to'liq oqlandi, ish sud tomonidan tugatildi.",
          'evidence': [
            {'id': 'e1', 'file_name': 'sud_qarori_2025.pdf'},
          ],
        },
        'revision_count': 1,
      },
      {
        'root_id': 'a2',
        'pending_revision': {
          'id': 'a2',
          'root_id': 'a2',
          'status': 'pending_review',
          'process_stage': 'preliminary_investigation',
          'result_scope': 'partial',
          'category_id': 'c-criminal',
          'achieved_at': '2025-10-12',
          'description': "Dastlabki tergovda ayblov yengilroq moddaga o'zgartirildi.",
          'evidence': [
            {'id': 'e2', 'file_name': 'tergovchi_qarori.pdf'},
          ],
        },
        'revision_count': 1,
      },
      {
        'root_id': 'a3',
        'latest': {
          'id': 'a3',
          'root_id': 'a3',
          'status': 'changes_requested',
          'process_stage': 'inquiry',
          'result_scope': 'full',
          'category_id': 'c-family',
          'achieved_at': '2024-11-20',
          'description': "Surishtiruv bosqichida ish jinoyat tarkibi yo'qligi sababli tugatildi.",
          'rejection_reason': "Qarorning to'liq nusxasini yuklang",
        },
        'revision_count': 2,
      },
    ],
    'total': 3,
    'total_records': 4,
    'has_more': false,
  };

  static const _experience = {
    'groups': [
      {
        'root_id': 'x1',
        'current': {
          'id': 'x1',
          'root_id': 'x1',
          'status': 'approved',
          'experience_kind': 'category_experience',
          'category_id': 'c-family',
          'subcategory_id': 's-divorce',
          'workplace': '"Adolat" advokatlik byurosi',
          'positions': [
            {'title': 'Advokat', 'started_at': '2016-02-01T00:00:00Z', 'is_current': true},
            {
              'title': 'Advokat yordamchisi',
              'started_at': '2013-09-02T00:00:00Z',
              'ended_at': '2016-01-31T00:00:00Z',
              'is_current': false,
            },
          ],
          'description': "Ajrashish, aliment va mol-mulk bo'linishi bo'yicha 300 dan ortiq ish.",
          'evidence': [
            {'id': 'xe1', 'file_name': 'mehnat_daftarchasi.pdf'},
          ],
          'years': 12,
        },
        'revision_count': 1,
      },
      {
        'root_id': 'x2',
        'pending_revision': {
          'id': 'x2',
          'root_id': 'x2',
          'status': 'pending_review',
          'experience_kind': 'category_experience',
          'category_id': 'c-housing',
          'workplace': "Toshkent shahar advokatlar hay'ati",
          'positions': [
            {'title': 'Maslahatchi', 'started_at': '2018-05-01T00:00:00Z', 'is_current': true},
          ],
          'description': "Uy-joy nizolari va ijara shartnomalari bo'yicha maslahatlar.",
        },
        'revision_count': 1,
      },
      {
        'root_id': 'x3',
        'current': {
          'id': 'x3',
          'root_id': 'x3',
          'status': 'approved',
          'experience_kind': 'pre_advocate_employment',
          'workplace': 'Toshkent shahar prokuraturasi',
          'positions': [
            {
              'title': 'Prokuror yordamchisi',
              'started_at': '2009-08-01T00:00:00Z',
              'ended_at': '2013-08-15T00:00:00Z',
              'is_current': false,
            },
          ],
          'description': "Fuqarolik ishlari bo'yicha nazorat va sudlarda davlat ayblovini qo'llab-quvvatlash.",
        },
        'revision_count': 1,
      },
    ],
  };

  static const _history = {
    'items': [
      {'id': 'x1-v1', 'root_id': 'x1', 'version': 1, 'status': 'superseded', 'submitted_at': '2025-01-10T09:00:00Z'},
      {'id': 'x1', 'root_id': 'x1', 'version': 2, 'status': 'approved', 'submitted_at': '2025-04-02T11:30:00Z'},
    ],
    'reviews': [
      {
        'id': 'r1',
        'decision': 'changes_requested',
        'reason': 'Lavozim sanalarini aniqlashtiring',
        'reviewed_at': '2025-01-12T14:00:00Z',
      },
      {'id': 'r2', 'decision': 'approved', 'reviewed_at': '2025-04-03T10:00:00Z'},
    ],
  };

  static const _categories = [
    {'id': 'c-family', 'title': 'Оила ва никоҳ', 'slug': 'oila-va-nikoh'},
    {'id': 'c-criminal', 'title': 'Жиноят ишлари', 'slug': 'jinoyat-ishlari'},
    {'id': 'c-housing', 'title': 'Уй-жой ва кўчмас мулк', 'slug': 'uy-joy-va-kochmas-mulk'},
    {'id': 'c-courts', 'title': 'Суд ва низолар', 'slug': 'sud-va-nizolar'},
  ];

  static const _tree = [
    {
      'id': 'c-family',
      'title': 'Оила ва никоҳ',
      'children': [
        {'id': 's-divorce', 'title': 'Ажрашиш', 'parent_id': 'c-family'},
        {'id': 's-alimony', 'title': 'Алимент', 'parent_id': 'c-family'},
      ],
    },
    {'id': 'c-criminal', 'title': 'Жиноят ишлари', 'children': <Object>[]},
    {
      'id': 'c-housing',
      'title': 'Уй-жой ва кўчмас мулк',
      'children': [
        {'id': 's-lease', 'title': 'Ижара', 'parent_id': 'c-housing'},
      ],
    },
  ];
}

/// Kabinet bo'limi repozitoriylarini bitta xotiradagi soxta API bilan almashtiradi.
List<Override> sellerCabinetPreviewOverrides() {
  final api = PreviewSellerCabinetApi();
  return [
    cabinetRepositoryProvider.overrideWithValue(CabinetRepository(CabinetApi(api))),
    sellerProfileRepositoryProvider.overrideWithValue(SellerProfileRepository(SellerProfileApi(api))),
    sellerServicesRepositoryProvider.overrideWithValue(SellerServicesRepository(SellerServicesApi(api))),
    availabilityRepositoryProvider.overrideWithValue(AvailabilityRepository(AvailabilityApi(api))),
    practiceRepositoryProvider.overrideWithValue(PracticeRepository(PracticeApi(api))),
    achievementsRepositoryProvider.overrideWithValue(AchievementsRepository(AchievementsApi(api))),
    experienceRepositoryProvider.overrideWithValue(ExperienceRepository(ExperienceApi(api))),
    categoriesRepositoryProvider.overrideWithValue(CategoriesRepository(CategoriesApi(api))),
  ];
}
