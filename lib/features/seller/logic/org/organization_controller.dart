import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_providers.dart';

/// Tashkilot sahifasi: egasiga — umumiy sahifa (`owner/dashboard`), ega
/// bo'lmaganga (403) — faqat a'zolar ro'yxati (`GET …/members`, web
/// `OrganizationsPanel` a'zolar oynasi).
sealed class OrgView {
  const OrgView();
}

/// Egasining umumiy sahifasi.
class OwnerOrgView extends OrgView {
  const OwnerOrgView(this.dashboard);

  final OwnerDashboard dashboard;
}

/// Ega emas: faqat a'zolar.
class MembersOrgView extends OrgView {
  const MembersOrgView(this.members);

  final List<OrgMember> members;
}

/// [OrgView] — tashkilot id si bo'yicha.
final organizationProvider = AsyncNotifierProvider.autoDispose.family<OrganizationController, OrgView, String>(
  OrganizationController.new,
);

class OrganizationController extends AsyncNotifier<OrgView> {
  OrganizationController(this.orgId);

  final String orgId;

  @override
  Future<OrgView> build() async {
    final repo = ref.read(orgRepositoryProvider);
    try {
      return OwnerOrgView(await repo.dashboard(orgId));
    } on ApiError catch (e) {
      if (!e.isForbidden || e.isRoleDenied) rethrow;
      return MembersOrgView(await repo.members(orgId));
    }
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Xato holatini sahifa ko'rsatadi.
    }
  }

  /// A'zo qo'shadi va sahifani qayta o'qiydi. Xato chaqiruvchiga tashlanadi
  /// (403 — bu hisob a'zo qo'sha olmaydi: UI tugmani yashiradi, web `addDenied`).
  Future<void> addMember(OrgMemberInput input) async {
    await ref.read(orgRepositoryProvider).addMember(orgId, input);
    if (ref.mounted) await refresh();
  }
}
