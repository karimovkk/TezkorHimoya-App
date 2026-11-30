// Advokatning "Kasbiy yutuqlar" va "Ish tajribasi" sahifalari uchun soxta
// ma'lumot (2026-11-24): hamma holatlar — tasdiqlangan (ommaviy matn bilan),
// dastur tekshiruvida, operator tekshiruvida (tasdiqlangani turib), tuzatish
// so'ralgan, rad etilgan; tajribaning ikki turi, tarix va operator qarorlari.
// Tarmoqqa hech narsa ketmaydi: `ApiClient.send` / `upload` xotiradan javob
// beradi va so'rovlarni [PreviewMeritsApi.calls] ga yozadi (testlar tanani
// web shartnomasi bilan solishtiradi).
import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

import 'base_fakes.dart';
import 'seller_profile_fakes.dart' show PreviewSellerRoleSession;

/// Bitta yuborilgan so'rov: usul, yo'l va tana.
typedef MeritCall = ({String method, String path, Object? body});

/// Yutuq va tajriba endpointlarining xotiradagi javoblari.
class PreviewMeritsApi extends ApiClient {
  PreviewMeritsApi({
    this.achievements = true,
    this.experience = true,
    this.preEmployment = true,
    this.listError,
    this.configError,
    this.submitError,
  }) : super(tokens: SecureStore());

  /// false — yutuq yo'q (bo'sh holat).
  final bool achievements;

  /// false — tajriba yo'q.
  final bool experience;

  /// false — advokatlikdan oldingi faoliyat yo'q.
  final bool preEmployment;

  /// Ro'yxat, forma sozlamasi yoki yuborish shu xato bilan tugaydi.
  final ApiError? listError;
  final ApiError? configError;
  ApiError? submitError;

  final calls = <MeritCall>[];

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
    calls.add((method: method, path: path, body: body));
    switch ((method, path)) {
      case ('GET', '/marketplace/me/achievements/config'):
        if (configError != null) throw configError!;
        return previewAchievementConfig;
      case ('GET', '/marketplace/me/achievements'):
        if (listError != null) throw listError!;
        return achievements ? previewAchievements : const {'groups': <Object>[], 'total': 0, 'has_more': false};
      case ('POST', '/marketplace/me/achievements'):
        if (submitError != null) throw submitError!;
        return {'id': 'a-new', 'status': 'ai_analysis_pending', ...(body as Map? ?? const {})};
      case ('GET', '/marketplace/me/experience'):
        if (listError != null) throw listError!;
        return {
          'groups': [if (experience) ..._categoryGroups, if (preEmployment) ..._preGroups],
        };
      case ('POST', '/marketplace/me/experience'):
        if (submitError != null) throw submitError!;
        return {'id': 'x-new', 'status': 'pending_review', ...(body as Map? ?? const {})};
      case ('GET', '/service-categories'):
        return previewMeritCategories;
      case ('GET', '/service-categories/tree'):
        return _tree;
    }
    if (method == 'GET' && path.startsWith('/marketplace/me/experience/') && path.endsWith('/history')) {
      return previewExperienceHistory;
    }
    if (method == 'POST' && path.startsWith('/marketplace/me/experience/') && path.endsWith('/cancel')) {
      return const {'status': 'cancelled'};
    }
    throw ApiError(404, message: 'Not Found');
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
    calls.add((method: method, path: path, body: null));
    onProgress?.call(1);
    return {'id': 'ev-${calls.length}', 'file_name': 'qaror.pdf', 'mime_type': 'application/pdf', 'size': 120000};
  }
}

/// `GET /marketplace/me/achievements/config` (backend shartnomasi 2026-10-29 §2).
const previewAchievementConfig = {
  'process_stages': [
    {
      'value': 'pre_investigation',
      'label': 'Tergovgacha tekshiruv',
      'label_i18n': {
        'uz_latn': 'Tergovgacha tekshiruv',
        'ru': 'Доследственная проверка',
        'en': 'Pre-investigation check',
      },
    },
    {
      'value': 'inquiry',
      'label': 'Surishtiruv',
      'label_i18n': {'uz_latn': 'Surishtiruv', 'ru': 'Дознание', 'en': 'Inquiry'},
    },
    {
      'value': 'preliminary_investigation',
      'label': 'Dastlabki tergov',
      'label_i18n': {
        'uz_latn': 'Dastlabki tergov',
        'ru': 'Предварительное следствие',
        'en': 'Preliminary investigation',
      },
    },
    {
      'value': 'court',
      'label': 'Sud',
      'label_i18n': {'uz_latn': 'Sud', 'ru': 'Суд', 'en': 'Court'},
    },
  ],
  'result_scopes': [
    {
      'value': 'full',
      'label': "To'liq ijobiy natija",
      'label_i18n': {
        'uz_latn': "To'liq ijobiy natija",
        'ru': 'Полный положительный результат',
        'en': 'Full positive result',
      },
    },
    {
      'value': 'partial',
      'label': 'Qisman ijobiy natija',
      'label_i18n': {
        'uz_latn': 'Qisman ijobiy natija',
        'ru': 'Частичный положительный результат',
        'en': 'Partial positive result',
      },
    },
  ],
  'evidence': {
    'required': true,
    'min_files': 1,
    'max_files': 5,
    'max_file_size_bytes': 10485760,
    'allowed_mime_types': ['application/pdf', 'image/jpeg', 'image/png'],
    'allowed_extensions': ['.pdf', '.jpg', '.jpeg', '.png'],
  },
  'description': {'min_length': 30, 'max_length': 2000},
  'warning':
      "Soxta yoki sun'iy yaratilgan hujjatlarni yuklash salbiy oqibatlarga olib kelishi mumkin. Tezkor Himoya "
      "hujjatlarning haqiqiyligini va sun'iy intellekt vositalarida yaratilmaganini chuqur tekshiradi.",
  'workflow': ['evidence_upload', 'submission', 'ai_advisory_analysis', 'operator_review', 'public_profile'],
};

Map<String, dynamic> _ach(
  String id,
  String status,
  String stage,
  String result, {
  String root = '',
  String category = 'c-criminal',
  String achieved = '2025-06-01',
  String description = "Apellyatsiya instansiyasida mijoz to'liq oqlandi, ish sud tomonidan tugatildi.",
  String reason = '',
  String publicText = '',
  String ai = 'completed',
  int version = 1,
  List<Map<String, Object>> evidence = const [
    {'id': 'e1', 'file_name': 'sud_qarori_2025.pdf', 'mime_type': 'application/pdf', 'size': 240000},
  ],
}) => {
  'id': id,
  'root_id': root.isEmpty ? id : root,
  'version': version,
  'status': status,
  'process_stage': stage,
  'result_scope': result,
  'category_id': category,
  'achieved_at': achieved,
  'description': description,
  'public_description': publicText,
  'evidence': evidence,
  'ai_analysis_status': ai,
  'rejection_reason': reason,
  'submitted_at': '2025-10-02T09:15:00Z',
  'reviewed_at': status == 'approved' || status == 'rejected' || status == 'changes_requested'
      ? '2025-10-04T11:20:00Z'
      : null,
};

final _approvedA1 = _ach(
  'a1',
  'approved',
  'court',
  'full',
  version: 2,
  publicText: "Apellyatsiya sudida himoyalanuvchi to'liq oqlandi.",
  evidence: const [
    {'id': 'e1', 'file_name': 'apellyatsiya_qarori.pdf', 'mime_type': 'application/pdf', 'size': 240000},
    {'id': 'e2', 'file_name': 'ajrim_nusxasi.jpg', 'mime_type': 'image/jpeg', 'size': 410000},
  ],
);

/// `GET /marketplace/me/achievements` — versiya ildizlari bo'yicha (§4).
final previewAchievements = {
  'groups': [
    {'root_id': 'a1', 'current': _approvedA1, 'latest': _approvedA1, 'revision_count': 2},
    {
      'root_id': 'a2',
      'pending_revision': _ach(
        'a2',
        'ai_analysis_pending',
        'preliminary_investigation',
        'partial',
        achieved: '2025-10-12',
        ai: 'pending',
        description: "Dastlabki tergovda ayblov yengilroq moddaga o'zgartirildi, ehtiyot chorasi bekor qilindi.",
      ),
      'revision_count': 1,
    },
    {
      'root_id': 'a3',
      'current': _ach('a3-v1', 'approved', 'court', 'partial', root: 'a3', category: 'c-family'),
      'pending_revision': _ach(
        'a3',
        'pending_review',
        'court',
        'partial',
        root: 'a3',
        category: 'c-family',
        version: 2,
        description: "Aliment miqdori sud qarori bilan ikki baravar kamaytirildi, qarz undirilmadi.",
      ),
      'revision_count': 2,
    },
    {
      'root_id': 'a4',
      'latest': _ach(
        'a4',
        'changes_requested',
        'inquiry',
        'full',
        category: 'c-family',
        achieved: '2024-11-20',
        reason: "Qarorning to'liq nusxasini yuklang",
        description: "Surishtiruv bosqichida ish jinoyat tarkibi yo'qligi sababli tugatildi.",
      ),
      'revision_count': 1,
    },
    {
      'root_id': 'a5',
      'latest': _ach(
        'a5',
        'rejected',
        'pre_investigation',
        'partial',
        achieved: '2024-03-05',
        ai: 'manual_review_required',
        reason: "Hujjatda natija ko'rinmaydi.",
        description: "Tergovgacha tekshiruvda jinoyat ishi qo'zg'atish rad etildi, material arxivga topshirildi.",
      ),
      'revision_count': 1,
    },
  ],
  'total': 5,
  'total_records': 7,
  'has_more': false,
};

Map<String, dynamic> _exp(
  String id,
  String status, {
  String kind = 'category_experience',
  String category = 'c-family',
  String sub = '',
  String workplace = '"Adolat" advokatlik byurosi',
  List<Map<String, Object>> positions = const [
    {'title': 'Advokat', 'started_at': '2016-02-01T00:00:00Z', 'is_current': true},
  ],
  String description = "Ajrashish, aliment va mol-mulk bo'linishi bo'yicha 300 dan ortiq ishni yuritganman.",
  num? years,
  String reason = '',
  List<Map<String, Object>> evidence = const [],
  int version = 1,
}) => {
  'id': id,
  'root_id': id,
  'version': version,
  'status': status,
  'experience_kind': kind,
  if (kind == 'category_experience') 'category_id': category,
  if (sub.isNotEmpty) 'subcategory_id': sub,
  'workplace': workplace,
  'positions': positions,
  'description': description,
  'evidence': evidence,
  'years': years,
  'rejection_reason': reason,
  'submitted_at': '2025-09-12T10:00:00Z',
};

final _categoryGroups = [
  {
    'root_id': 'x1',
    'current': _exp(
      'x1',
      'approved',
      sub: 's-divorce',
      years: 12,
      version: 3,
      positions: const [
        {'title': 'Advokat', 'started_at': '2016-02-01T00:00:00Z', 'is_current': true},
        {
          'title': 'Advokat yordamchisi',
          'started_at': '2013-09-02T00:00:00Z',
          'ended_at': '2016-01-31T00:00:00Z',
          'is_current': false,
        },
      ],
      evidence: const [
        {'id': 'xe1', 'file_name': 'mehnat_daftarchasi.pdf', 'mime_type': 'application/pdf', 'size': 380000},
      ],
    ),
    'revision_count': 3,
  },
  {
    'root_id': 'x2',
    'current': _exp('x2-v1', 'approved', category: 'c-housing', workplace: "Toshkent shahar advokatlar hay'ati"),
    'pending_revision': _exp(
      'x2',
      'pending_review',
      category: 'c-housing',
      workplace: "Toshkent shahar advokatlar hay'ati",
      positions: const [
        {'title': 'Maslahatchi', 'started_at': '2018-05-01T00:00:00Z', 'is_current': true},
      ],
      description: "Uy-joy nizolari va ijara shartnomalari bo'yicha maslahatlar beraman.",
      version: 2,
    ),
    'revision_count': 2,
  },
  {
    'root_id': 'x3',
    'latest': _exp(
      'x3',
      'changes_requested',
      category: 'c-criminal',
      workplace: '"Himoya" advokatlik firmasi',
      positions: const [
        {
          'title': 'Advokat',
          'started_at': '2011-03-01T00:00:00Z',
          'ended_at': '2013-08-30T00:00:00Z',
          'is_current': false,
        },
      ],
      reason: "Ish joyidan ma'lumotnoma yuklang, sanalar ko'rinsin.",
      description: "Jinoyat ishlari bo'yicha himoyachi sifatida dastlabki tergov va sudda qatnashganman.",
    ),
    'revision_count': 1,
  },
];

final _preGroups = [
  {
    'root_id': 'p1',
    'current': _exp(
      'p1',
      'approved',
      kind: 'pre_advocate_employment',
      workplace: 'Toshkent shahar prokuraturasi',
      positions: const [
        {
          'title': 'Prokuror yordamchisi',
          'started_at': '2009-08-01T00:00:00Z',
          'ended_at': '2011-02-15T00:00:00Z',
          'is_current': false,
        },
      ],
      description: "Fuqarolik ishlari bo'yicha nazorat va sudlarda davlat ayblovini qo'llab-quvvatladim.",
    ),
    'revision_count': 1,
  },
];

/// `GET /marketplace/me/experience/{id}/history`.
const previewExperienceHistory = {
  'items': [
    {'id': 'x1-v1', 'root_id': 'x1', 'version': 1, 'status': 'superseded', 'submitted_at': '2025-01-10T09:00:00Z'},
    {
      'id': 'x1-v2',
      'root_id': 'x1',
      'version': 2,
      'status': 'changes_requested',
      'submitted_at': '2025-03-02T11:30:00Z',
    },
    {'id': 'x1', 'root_id': 'x1', 'version': 3, 'status': 'approved', 'submitted_at': '2025-04-02T11:30:00Z'},
  ],
  'reviews': [
    {
      'id': 'r1',
      'decision': 'changes_requested',
      'reason': 'Lavozim sanalarini aniqlashtiring.',
      'reviewed_at': '2025-03-04T14:00:00Z',
      'reviewer': {'name': 'Kamola Usmonova'},
    },
    {'id': 'r2', 'decision': 'approved', 'reviewed_at': '2025-04-03T10:00:00Z', 'reviewer_name': 'Kamola Usmonova'},
  ],
};

/// `GET /service-categories`.
const previewMeritCategories = [
  {'id': 'c-family', 'title': 'Оила ва никоҳ', 'slug': 'oila-va-nikoh'},
  {'id': 'c-criminal', 'title': 'Жиноят ишлари', 'slug': 'jinoyat-ishlari'},
  {'id': 'c-housing', 'title': 'Уй-жой ва кўчмас мулк', 'slug': 'uy-joy-va-kochmas-mulk'},
  {'id': 'c-courts', 'title': 'Суд ва низолар', 'slug': 'sud-va-nizolar'},
];

const _tree = [
  {
    'id': 'c-family',
    'title': 'Оила ва никоҳ',
    'children': [
      {'id': 's-divorce', 'title': 'Ажрашиш', 'parent_id': 'c-family'},
      {'id': 's-alimony', 'title': 'Алимент', 'parent_id': 'c-family'},
      {'id': 's-property', 'title': "Мол-мулк бўлиниши", 'parent_id': 'c-family'},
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

/// Yutuq va tajriba sahifalarining to'liq soxta holati: sessiya ([role]),
/// umumiy holat (socket, hisoblagichlar, ilova qulfi) va [api].
List<Override> sellerMeritsOverrides({String role = 'advokat', PreviewMeritsApi? api}) {
  final a = api ?? PreviewMeritsApi();
  return [
    sessionProvider.overrideWith(() => PreviewSellerRoleSession(role: role)),
    ...sellerBasePreviewOverrides().skip(1),
    achievementsRepositoryProvider.overrideWithValue(AchievementsRepository(AchievementsApi(a))),
    experienceRepositoryProvider.overrideWithValue(ExperienceRepository(ExperienceApi(a))),
    categoriesRepositoryProvider.overrideWithValue(CategoriesRepository(CategoriesApi(a))),
  ];
}
