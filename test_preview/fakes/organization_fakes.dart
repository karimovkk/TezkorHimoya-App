// "Tashkilot" (advokat tashkiloti egasi, 2026-11-23) uchun soxta ma'lumot:
// ko'rinish (preview) va testlar. Tarmoqqa hech narsa ketmaydi — `ApiClient.send`
// o'rniga xotiradagi holat: tashkilotlar, yaratish, egasining sahifasi (va ega
// bo'lmagan tashkilot uchun 403), a'zolar, ish yuklamasi (sahifalar), a'zo
// qo'shish va a'zoning xizmatlari. Har so'rov [calls] ga yoziladi.
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

import 'base_fakes.dart';

typedef PreviewOrgCall = ({String method, String path, Object? body, Map<String, dynamic>? query});

/// Egasi panelidagi a'zolar.
const previewOrgMembers = [
  {
    'user': {'id': 'u-1', 'name': 'Jasur Nazarov', 'phone': '+998901112233', 'role': 'advokat'},
    'membership': {'title': 'Katta advokat', 'status': 'active'},
    'seller_type': 'advokat',
    'region': 'tashkent',
    'verification_status': 'approved',
    'rating': 4.8,
    'reviews_count': 23,
    'workload': {'active_orders': 3, 'active_cases': 2, 'urgent_requests': 1},
  },
  {
    'user': {'id': 'u-2', 'name': 'Malika Karimova', 'phone': '+998935554433', 'role': 'advokat'},
    'membership': {'title': 'Advokat', 'status': 'active'},
    'seller_type': 'advokat',
    'region': 'samarkand',
    'verification_status': 'pending',
    'rating': 0,
    'reviews_count': 0,
    'workload': {'active_orders': 1, 'active_cases': 0, 'urgent_requests': 0},
  },
  {
    'user': {'id': 'u-3', 'name': 'Sardor Toshmatov', 'phone': '+998977778899', 'role': 'yurist'},
    'membership': {'title': 'Yurist', 'status': 'active'},
    'seller_type': 'yurist',
    'region': 'tashkent_region',
    'verification_status': 'approved',
    'rating': 4.6,
    'reviews_count': 9,
    'workload': {'active_orders': 0, 'active_cases': 1, 'urgent_requests': 0},
  },
];

Map<String, dynamic> _work(int i, String kind, {String status = 'in_progress'}) => {
  'id': '$kind-id-$i',
  'work_id': 'ISH-${4800 + i}',
  'kind': kind,
  'title': switch (kind) {
    'case' => "Mehnat nizosi bo'yicha sud ishi",
    'urgent' => 'Shoshilinch videokonsultatsiya',
    _ => "Ajrashish bo'yicha maslahat",
  },
  'status': status,
  'member_user_id': i.isEven ? 'u-1' : 'u-2',
  'member_name': i.isEven ? 'Jasur Nazarov' : 'Malika Karimova',
  'client_name': 'Aziz Rahimov',
  'amount': 350000 + i * 50000,
  'created_at': '2026-11-2${i % 3}T09:00:00Z',
  'updated_at': '2026-11-2${i % 3}T1${i % 9}:30:00Z',
};

/// Tashkilot endpointlarining xotiradagi javoblari.
class PreviewOrgApi extends ApiClient {
  PreviewOrgApi({this.empty = false, this.workloadTotal = 62}) : super(tokens: SecureStore()) {
    if (!empty) {
      _orgs.addAll([
        {
          'id': 'org-1',
          'name': '«Adolat» advokatlar byurosi',
          'organization_type': 'advokat_tashkiloti',
          'phone': '+998712001122',
          'inn': '305123456',
          'region': 'tashkent',
          'address': "Toshkent, Yunusobod tumani, Amir Temur ko'chasi 108",
          'verification_status': 'verified',
          'owner_user_id': 'u-seller',
        },
        {
          'id': 'org-2',
          'name': '«Himoya» advokatlik firmasi',
          'organization_type': 'advokat_tashkiloti',
          'region': 'samarkand',
          'inn': '305998877',
          'verification_status': 'pending',
          // Egasi aytilmagan — ro'yxatda turadi, lekin boshqaruv paneli 403 beradi.
          'owner_user_id': '',
        },
      ]);
    }
  }

  /// Hech qanday tashkilot yo'q.
  final bool empty;

  /// Ish yuklamasidagi jami ishlar.
  final int workloadTotal;
  final calls = <PreviewOrgCall>[];
  final _orgs = <Map<String, dynamic>>[];
  final _members = <Map<String, dynamic>>[...previewOrgMembers];

  List<PreviewOrgCall> to(String path) => calls.where((c) => c.path == path).toList();

  Map<String, dynamic> _dashboard(String id) => {
    'organization': {'id': id, 'name': _orgs.firstWhere((o) => o['id'] == id)['name'], 'owner_user_id': 'u-seller'},
    'summary': {
      'members_count': _members.length,
      'verified_members_count': _members.where((m) => m['verification_status'] == 'approved').length,
      'active_orders': 4,
      'active_cases': 3,
      'urgent_requests': 1,
    },
    'members': _members,
    'active_orders': [for (var i = 0; i < 4; i++) _work(i, 'order', status: i == 0 ? 'paid' : 'in_progress')],
    'active_cases': [for (var i = 0; i < 3; i++) _work(i, 'case', status: 'active')],
    'urgent_requests': [_work(0, 'urgent', status: 'claimed')],
  };

  List<Map<String, dynamic>> get _memberServices => [
    {
      'id': 'svc-m1',
      'title_uz_latn': "Ajrashish bo'yicha maslahat",
      'category_id': 'cat-family',
      'is_active': true,
      'status': 'active',
      'effective_price': 1,
      'is_marketplace_visible': true,
    },
    {
      'id': 'svc-m2',
      'title_uz_latn': "Mehnat nizosi bo'yicha da'vo",
      'category_id': 'cat-labour',
      'is_active': true,
      'status': 'rules_pending',
      'effective_price': 1,
      'is_marketplace_visible': false,
    },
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
      case ('GET', '/organizations'):
        return {'items': _orgs};
      case ('POST', '/organizations'):
        final org = {
          ...b,
          'id': 'org-${_orgs.length + 1}',
          'verification_status': 'pending',
          'owner_user_id': 'u-seller',
        };
        _orgs.add(org);
        return org;
      case ('GET', '/lawyers'):
        return {
          'items': [
            {
              'user_id': 'u-9',
              'lawyer_name': 'Bekzod Aliyev',
              'phone': '+998901234567',
              'region': 'fergana',
              'seller_type': 'advokat',
            },
            {
              'user_id': 'u-8',
              'lawyer_name': 'Nigora Saidova',
              'phone': '+998935550011',
              'region': 'tashkent',
              'seller_type': 'yurist',
            },
            {'user_id': 'u-1', 'lawyer_name': 'Jasur Nazarov', 'phone': '+998901112233', 'seller_type': 'advokat'},
          ],
        };
      case ('GET', '/notifications/unread-count'):
        return const {'count': 0};
    }
    if (path.startsWith('/organizations/')) {
      final parts = path.split('/');
      final id = Uri.decodeComponent(parts[2]);
      final rest = parts.skip(3).join('/');
      if (id == 'org-2' && rest.startsWith('owner/')) {
        throw ApiError(403, data: const {'detail': 'Not the owner'});
      }
      if (rest == 'owner/dashboard') return _dashboard(id);
      if (rest == 'owner/workload') {
        final offset = (query?['offset'] as int?) ?? 0;
        final limit = (query?['limit'] as int?) ?? 50;
        final member = '${query?['member_user_id'] ?? ''}';
        final status = '${query?['status'] ?? ''}';
        final all =
            [
                  for (var i = 0; i < workloadTotal; i++)
                    _work(
                      i,
                      const ['order', 'case', 'urgent'][i % 3],
                      status: i % 5 == 0 ? 'completed' : 'in_progress',
                    ),
                ]
                .where(
                  (w) => (member.isEmpty || w['member_user_id'] == member) && (status.isEmpty || w['status'] == status),
                )
                .toList();
        final page = all.skip(offset).take(limit).toList();
        return {'items': page, 'total': all.length, 'offset': offset, 'has_more': offset + page.length < all.length};
      }
      if (rest == 'members' && method == 'GET') {
        return {
          'items': [
            {'id': 'mem-1', 'user_id': 'u-7', 'title': 'Advokat', 'status': 'active'},
            {'id': 'mem-2', 'user_id': 'u-6', 'title': '', 'status': 'owner'},
          ],
        };
      }
      if (rest == 'members' && method == 'POST') {
        _members.add({
          'user': {'id': b['user_id'], 'name': 'Bekzod Aliyev', 'phone': '+998901234567'},
          'membership': {'title': b['title'] ?? '', 'status': 'active'},
          'seller_type': 'advokat',
          'verification_status': 'pending',
          'workload': const {},
        });
        return {'id': 'mem-new', 'user_id': b['user_id'], 'title': b['title'] ?? '', 'status': 'active'};
      }
      if (rest.contains('/services/manage') && method == 'GET') {
        return {
          'profile': {'is_verified': true, 'verification_status': 'approved', 'seller_type': 'advokat'},
          'seller': {'name': 'Jasur Nazarov', 'role': 'advokat'},
          'items': _memberServices,
        };
      }
      if (rest.contains('/services/') && method == 'PATCH') {
        final sid = parts.last == 'status' ? parts[parts.length - 2] : parts.last;
        final item = _memberServices.firstWhere((s) => s['id'] == sid);
        return {...item, if (b['status'] is String) 'status': b['status']};
      }
      if (rest.contains('/services/') && method == 'DELETE') return const <String, dynamic>{};
    }
    return const <String, dynamic>{};
  }
}

/// Tashkilot sahifalari uchun holat: kirgan advokat (tashkilot egasi), socket va
/// hisoblagichlar, soxta [api].
List<Override> organizationPreviewOverrides(ApiClient api) => [
  sessionProvider.overrideWith(PreviewSellerSession.new),
  ...basePreviewOverrides().skip(1),
  apiClientProvider.overrideWithValue(api),
];
