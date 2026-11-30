import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Tashkilot (advokat tashkiloti egasi) so'rovlari (web `backend.ts`
/// `listOrganizations` … `addOrgMember`, `orgOwner.ts`).
class OrgApi {
  const OrgApi(this._api);

  final ApiClient _api;

  static String _id(String id) => Uri.encodeComponent(id);

  Future<dynamic> organizations() => _api.get('/organizations');

  Future<dynamic> create(Map<String, dynamic> body) => _api.post('/organizations', body: body);

  Future<dynamic> members(String orgId) => _api.get('/organizations/${_id(orgId)}/members');

  Future<dynamic> addMember(String orgId, Map<String, dynamic> body) =>
      _api.post('/organizations/${_id(orgId)}/members', body: body);

  /// Egasining umumiy sahifasi; ega bo'lmasa — 403.
  Future<dynamic> dashboard(String orgId) => _api.get('/organizations/${_id(orgId)}/owner/dashboard');

  /// Ish yuklamasi: `limit` (1–100), `offset`, `member_user_id`, `status`.
  Future<dynamic> workload(
    String orgId, {
    required int limit,
    required int offset,
    String member = '',
    String status = '',
  }) => _api.get(
    '/organizations/${_id(orgId)}/owner/workload',
    query: {
      'limit': limit,
      'offset': offset,
      if (member.isNotEmpty) 'member_user_id': member,
      if (status.isNotEmpty) 'status': status,
    },
  );

  /// A'zo qo'shishda tanlash uchun mutaxassislar (web `listLawyers` —
  /// `UserSelect`): ro'yxat ilovada qidiriladi.
  Future<dynamic> lawyers() => _api.get('/lawyers');
}
