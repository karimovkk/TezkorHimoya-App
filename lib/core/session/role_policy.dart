import '../network/json_read.dart';

/// Backend rol siyosati: `GET /me/navigation`.
///
/// Backend qaysi `role_profile` qaysi sahifalarni yo'qotishini o'zi hal
/// qiladi (masalan, oddiy `advokat` uchun `urgent_jobs`,
/// `lawyer_document_requests`, `lawyer_works`, `opportunities`,
/// `organization` yopiq; ularning API'lari 403 `role_page_access_denied`).
/// Ilova yashirin sahifani ko'rsatmaydi va uning so'rovlarini yubormaydi.
///
/// Web manbasi: `law/lib/roleNav.ts`,
/// `law/docs/LEXGO_ROLE_NAVIGATION_FRONTEND_2026_11_02.md`.
class RolePolicy {
  const RolePolicy({
    required this.policyVersion,
    required this.roleProfile,
    required this.hiddenPageIds,
    required this.defaultRoute,
    this.hiddenRoutes = const {},
  });

  final String policyVersion;
  final String roleProfile;
  final Set<String> hiddenPageIds;

  /// Web yo'li — ilovada faqat ma'lumot uchun.
  final String defaultRoute;

  /// Yopiq web yo'l prefikslari (`hidden_routes` va `hidden_pages[].routes`,
  /// web `normalizeRoleNav`; 2026-11-23). Ilova yo'li web portal yo'liga
  /// moslanib tekshiriladi (`sellerWebPathOf`, `core/router/redirect.dart`) —
  /// backend `page_id` siz yopgan sahifa ham ochilmaydi.
  final Set<String> hiddenRoutes;

  factory RolePolicy.fromJson(Map<String, dynamic> j) {
    final ids = <String>{...strList(j['hidden_page_ids'])};
    final routes = <String>{...strList(j['hidden_routes'])};
    for (final p in listOf(j['hidden_pages'])) {
      final page = dict(p);
      final id = str(page['page_id']).trim();
      if (id.isNotEmpty) ids.add(id);
      routes.addAll(strList(page['routes']));
    }
    return RolePolicy(
      policyVersion: str(j['policy_version']),
      roleProfile: str(j['role_profile']),
      hiddenPageIds: ids,
      defaultRoute: str(j['default_route']),
      hiddenRoutes: {
        for (final r in routes)
          if (r.startsWith('/') && navPath(r) != '/') navPath(r),
      },
    );
  }

  /// Web `isHiddenRoute`: [webPath] yopiq prefikslardan biriga teng yoki uning ostida.
  bool hidesRoute(String webPath) {
    final p = navPath(webPath);
    return hiddenRoutes.any((prefix) => p == prefix || p.startsWith('$prefix/'));
  }
}

/// Web `navPath`: so'rov, xesh, til prefiksi (`/uz`, `/ru`, `/en`) va oxirgi
/// "/" larsiz yo'l; bo'sh bo'lsa — "/".
String navPath(String raw) {
  final p = raw
      .split(RegExp('[?#]'))
      .first
      .replaceFirst(RegExp(r'^/(uz|ru|en)(?=/|$)'), '')
      .replaceFirst(RegExp(r'/+$'), '');
  return p.isEmpty ? '/' : p;
}

/// Rolga bog'liq sahifa identifikatorlari (backend `page_id`).
abstract final class PageIds {
  static const opportunities = 'opportunities';
  static const lawyerWorks = 'lawyer_works';
  static const urgentJobs = 'urgent_jobs';
  static const lawyerDocumentRequests = 'lawyer_document_requests';
  static const organization = 'organization';
  static const clientWorks = 'client_works';
  static const problemAnalysis = 'problem_analysis';
  static const academy = 'academy';

  /// Siyosat yuklanmaguncha yashirin turadigan sahifalar.
  static const roleSensitive = {
    opportunities,
    lawyerWorks,
    urgentJobs,
    lawyerDocumentRequests,
    organization,
    clientWorks,
    problemAnalysis,
    academy,
  };
}

enum PolicyStatus {
  /// Hech kim kirmagan yoki backendda `/me/navigation` yo'q — hech narsa yashirilmaydi.
  off,

  /// Birinchi yuklash davom etmoqda.
  loading,

  /// Backenddan olingan joriy siyosat.
  ready,

  /// Backendga ulanib bo'lmadi, shu foydalanuvchining oldingi siyosati ishlatilmoqda.
  cached,

  /// Siyosat yo'q va kesh yo'q — rolga bog'liq sahifalar yashirin.
  unavailable,
}

class RolePolicyState {
  const RolePolicyState(this.status, [this.policy]);

  const RolePolicyState.off() : this(PolicyStatus.off);
  const RolePolicyState.loading() : this(PolicyStatus.loading);

  final PolicyStatus status;
  final RolePolicy? policy;

  /// Sahifa yashirinmi?
  bool hides(String pageId) {
    switch (status) {
      case PolicyStatus.off:
        return false;
      case PolicyStatus.ready:
      case PolicyStatus.cached:
        return policy?.hiddenPageIds.contains(pageId) ?? false;
      case PolicyStatus.loading:
      case PolicyStatus.unavailable:
        return PageIds.roleSensitive.contains(pageId);
    }
  }

  /// Web yo'li ([webPath]) siyosatning `hidden_routes` prefikslari ostidami.
  /// Siyosat yuklanmaguncha (yoki yo'q bo'lsa) — yo'q: yo'l bo'yicha ehtiyot
  /// faqat `page_id` li sahifalarda ([hides], web `isRoleSensitivePath`).
  bool hidesRoute(String webPath) => switch (status) {
    PolicyStatus.ready || PolicyStatus.cached => policy?.hidesRoute(webPath) ?? false,
    PolicyStatus.off || PolicyStatus.loading || PolicyStatus.unavailable => false,
  };
}
