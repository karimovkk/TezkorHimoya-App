import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_lawyer.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_work_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/organization.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/org_api.dart';

/// Tashkilotlar: ro'yxat va yaratish, a'zolar, egasining sahifasi va ish yuklamasi.
class OrgRepository {
  const OrgRepository(this._api);

  final OrgApi _api;

  /// Ish yuklamasi sahifasi hajmi (web `usePaged(…, 50)`).
  static const workloadPage = 50;

  Future<List<Organization>> organizations() async => Organization.listFromJson(await _api.organizations());

  Future<Organization> create(OrganizationInput input) async =>
      Organization.fromJson(dict(await _api.create(input.toJson())));

  Future<List<OrgMember>> members(String orgId) async => OrgMember.listFromJson(await _api.members(orgId));

  Future<OrgMember> addMember(String orgId, OrgMemberInput input) async =>
      OrgMember.fromJson(dict(await _api.addMember(orgId, input.toJson())));

  Future<OwnerDashboard> dashboard(String orgId) async =>
      OwnerDashboard.fromJson(await _api.dashboard(orgId), orgId: orgId);

  Future<OrgWorkPage> workload(String orgId, {int offset = 0, String member = '', String status = ''}) async {
    final at = offset < 0 ? 0 : offset;
    final body = await _api.workload(orgId, limit: workloadPage, offset: at, member: member, status: status);
    return OrgWorkPage.fromJson(body, offset: at);
  }

  Future<List<OrgLawyer>> lawyers() async => OrgLawyer.listFromJson(await _api.lawyers());
}
