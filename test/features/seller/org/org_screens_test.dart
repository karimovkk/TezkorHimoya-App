import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_workload_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_add_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_workload_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organizations_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_member_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_work_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_service_tile.dart';

import '../../../../test_preview/fakes/base_fakes.dart' show basePreviewOverrides;
import '../../../../test_preview/fakes/organization_fakes.dart';
import '../../../helpers/app_harness.dart';
import '../cabinet/cabinet_fake_api.dart';

// "Tashkilot" sahifalari (web `OrganizationsPanel`, `OwnerDashboard`,
// `OwnerWorkload`, `OrgMemberPage`): ro'yxat va yaratish, egasining sahifasi
// (va 403 — faqat a'zolar), ish yuklamasi filtri va sahifalari, a'zo qo'shish,
// a'zoning xizmatlari egasi rejimida. Material dialog yo'q. Tarmoq yo'q.

final _l = lookupAppLocalizations(const Locale('uz'));

Future<PreviewOrgApi> _pump(WidgetTester tester, Widget child, {PreviewOrgApi? api, double height = 2400}) async {
  tester.view.physicalSize = Size(430 * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final fake = api ?? PreviewOrgApi();
  await tester.pumpWidget(appHarness(child, overrides: organizationPreviewOverrides(fake)));
  await tester.pumpAndSettle();
  return fake;
}

void _noDialogs() {
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(Dialog), findsNothing);
}

/// Rol siyosati "organization" sahifasini yopgan advokat.
class _ClosedSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-seller', 'role': 'advokat', 'account_status': 'active'}),
    policy: RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson(const {
        'hidden_page_ids': ['organization'],
      }),
    ),
  );
}

void main() {
  group('OrganizationsScreen', () {
    testWidgets('my organizations: name, region · INN, status, one way in; the pinned "New"', (tester) async {
      final api = await _pump(tester, const OrganizationsScreen());
      expect(api.to('/organizations').single.method, 'GET');
      expect(find.text('«Adolat» advokatlar byurosi'), findsOneWidget);
      expect(find.text('Toshkent shahri · STIR 305123456'.replaceAll(' · ', ' · ')), findsOneWidget);
      expect(find.text(_l.organizationStatusVerified), findsOneWidget);
      expect(find.text(_l.organizationStatusPending), findsOneWidget);
      expect(find.text(_l.organizationManage), findsOneWidget, reason: 'the owner opens the dashboard');
      expect(find.text(_l.organizationMembers), findsOneWidget, reason: 'no owner given — members');
      expect(find.widgetWithText(FilledButton, _l.organizationCreate), findsOneWidget);
      _noDialogs();
    });

    testWidgets('none yet: the empty state and "New"', (tester) async {
      await _pump(tester, const OrganizationsScreen(), api: PreviewOrgApi(empty: true));
      expect(find.text(_l.organizationEmpty), findsOneWidget);
      expect(find.widgetWithText(FilledButton, _l.organizationCreate), findsOneWidget);
    });

    testWidgets('closed by the role policy: nothing is requested', (tester) async {
      tester.view.physicalSize = const Size(430 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final api = PreviewOrgApi();
      await tester.pumpWidget(
        appHarness(
          const OrganizationsScreen(),
          overrides: [
            sessionProvider.overrideWith(_ClosedSession.new),
            ...basePreviewOverrides().skip(1),
            apiClientProvider.overrideWithValue(api),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_l.commonPageClosed), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('create: the name is required; then the body, the list is read again and the snack', (tester) async {
      final api = await _pump(tester, const OrganizationsScreen());
      await tester.tap(find.widgetWithText(FilledButton, _l.organizationCreate));
      await tester.pumpAndSettle();
      expect(find.byType(OrganizationFormScreen), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, _l.commonSave));
      await tester.pumpAndSettle();
      expect(find.text(_l.organizationNameRequired), findsOneWidget);
      expect(api.to('/organizations').where((c) => c.method == 'POST'), isEmpty);

      await tester.enterText(find.byType(EditableText).at(0), 'Yangi byuro');
      await tester.enterText(find.byType(EditableText).at(1), '901234567');
      await tester.enterText(find.byType(EditableText).at(2), '305000111');
      await tester.tap(find.widgetWithText(FilledButton, _l.commonSave));
      await tester.pumpAndSettle();
      expect(api.to('/organizations').where((c) => c.method == 'POST').single.body, {
        'name': 'Yangi byuro',
        'organization_type': 'advokat_tashkiloti',
        'phone': '+998901234567',
        'inn': '305000111',
        'region': '',
        'address': '',
      });
      expect(find.byType(OrganizationFormScreen), findsNothing);
      expect(find.text(_l.organizationCreated), findsOneWidget);
      expect(find.text('Yangi byuro'), findsOneWidget);
    });

    testWidgets('create refused with 403: back to the list, "New" is gone', (tester) async {
      tester.view.physicalSize = const Size(430 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final api = CabinetFakeApi((c) {
        if (c.method == 'POST') throw ApiError(403);
        return const {'items': <Object>[]};
      });
      await tester.pumpWidget(appHarness(const OrganizationsScreen(), overrides: organizationPreviewOverrides(api)));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, _l.organizationCreate));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Byuro');
      await tester.tap(find.widgetWithText(FilledButton, _l.commonSave));
      await tester.pumpAndSettle();
      expect(find.byType(OrganizationFormScreen), findsNothing);
      expect(find.widgetWithText(FilledButton, _l.organizationCreate), findsNothing);
    });

    testWidgets('unsaved form: leaving asks first (a bottom sheet)', (tester) async {
      await _pump(tester, const OrganizationFormScreen());
      await tester.enterText(find.byType(EditableText).first, 'Byuro');
      await tester.pump();
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      await nav.maybePop();
      await tester.pumpAndSettle();
      expect(find.text(_l.commonDiscardTitle), findsOneWidget);
      _noDialogs();
    });
  });

  group('OrganizationScreen', () {
    testWidgets('owner: the one-line summary, members, the workload link, active work by tabs', (tester) async {
      final api = await _pump(tester, const OrganizationScreen(orgId: 'org-1'), height: 3200);
      expect(api.to('/organizations/org-1/owner/dashboard'), hasLength(1));
      expect(find.textContaining('3 a\'zo · 2 tasi tasdiqlangan'), findsOneWidget);
      expect(find.byType(OrgMemberTile), findsNWidgets(3));
      expect(find.text('+998 90 *** ** 33'), findsOneWidget, reason: 'the phone is masked');
      expect(find.text(_l.organizationWorkload), findsOneWidget);
      expect(find.byType(CapsuleFilterBar<Object>), findsNothing);
      // 2026-11-24: kirishda «Hammasi» — buyurtmalar, ishlar va Tezkor birga, guruh sarlavhalari bilan.
      expect(find.byType(OrgWorkRow), findsNWidgets(8));
      expect(find.text('${_l.organizationTabOrders}\u00A0· 4'), findsOneWidget);
      expect(find.text('${_l.organizationTabCases}\u00A0· 3'), findsOneWidget);
      final cases = find.descendant(
        of: find.byKey(const ValueKey('org-work-filters')),
        matching: find.text(_l.organizationTabCases),
      );
      await tester.ensureVisible(cases);
      await tester.pumpAndSettle();
      await tester.tap(cases);
      await tester.pumpAndSettle();
      expect(find.byType(OrgWorkRow), findsNWidgets(3));
      await tester.tap(find.text("Mehnat nizosi bo'yicha sud ishi").first);
      await tester.pumpAndSettle();
      expect(find.text(_l.organizationDetailMember), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      _noDialogs();
    });

    testWidgets('not the owner (403): a note and only the members', (tester) async {
      final api = await _pump(tester, const OrganizationScreen(orgId: 'org-2'));
      expect(api.to('/organizations/org-2/members').single.method, 'GET');
      expect(find.text(_l.organizationNotOwnerNote), findsOneWidget);
      expect(find.byType(OrgPlainMemberTile), findsNWidgets(2));
      expect(find.text(_l.organizationStatusOwner), findsOneWidget);
      expect(find.byType(OrgWorkRow), findsNothing);
    });

    testWidgets('a missing route: "coming soon"; a role-closed page: closed', (tester) async {
      tester.view.physicalSize = const Size(430 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appHarness(
          const OrganizationScreen(orgId: 'x'),
          overrides: organizationPreviewOverrides(CabinetFakeApi((_) => throw ApiError(405))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_l.commonComingSoon), findsOneWidget);
    });

    testWidgets('add a member: search, pick, title → POST; the dashboard is read again', (tester) async {
      final api = await _pump(tester, const OrganizationScreen(orgId: 'org-1'), height: 3200);
      await tester.tap(find.text(_l.organizationAddMember));
      await tester.pumpAndSettle();
      expect(find.byType(OrgAddMemberScreen), findsOneWidget);
      expect(find.text('Jasur Nazarov'), findsNothing, reason: 'already a member');
      await tester.enterText(find.byType(EditableText).first, 'bek');
      await tester.pump();
      expect(find.text('Nigora Saidova'), findsNothing);
      await tester.tap(find.text('Bekzod Aliyev'));
      await tester.pumpAndSettle();
      expect(find.text(_l.organizationAddChange), findsOneWidget);
      await tester.enterText(find.byType(EditableText).last, 'Advokat');
      await tester.tap(find.widgetWithText(FilledButton, _l.organizationAddMember));
      await tester.pumpAndSettle();
      expect(api.to('/organizations/org-1/members').where((c) => c.method == 'POST').single.body, {
        'user_id': 'u-9',
        'title': 'Advokat',
      });
      expect(find.byType(OrgAddMemberScreen), findsNothing);
      expect(find.text(_l.organizationAddDone), findsOneWidget);
      expect(api.to('/organizations/org-1/owner/dashboard'), hasLength(2));
      expect(find.byType(OrgMemberTile), findsNWidgets(4));
    });

    testWidgets('add without a pick: the hint, nothing sent', (tester) async {
      final api = await _pump(tester, const OrgAddMemberScreen(orgId: 'org-1'));
      await tester.tap(find.widgetWithText(FilledButton, _l.organizationAddMember));
      await tester.pumpAndSettle();
      expect(find.text(_l.organizationAddPickRequired), findsOneWidget);
      expect(api.calls.where((c) => c.method == 'POST'), isEmpty);
    });
  });

  group('OrgWorkloadScreen', () {
    testWidgets('total, 50 per page and "Load more"; filters go to the query', (tester) async {
      final api = await _pump(tester, const OrgWorkloadScreen(orgId: 'org-1'), height: 9000);
      final first = api.to('/organizations/org-1/owner/workload').single.query!;
      expect((first['limit'], first['offset']), (50, 0));
      expect(find.text(_l.organizationTotal(62)), findsOneWidget);
      expect(find.byType(OrgWorkRow), findsNWidgets(50));
      await tester.tap(find.text(_l.commonLoadMore));
      await tester.pumpAndSettle();
      expect(api.to('/organizations/org-1/owner/workload').last.query!['offset'], 50);
      final container = ProviderScope.containerOf(tester.element(find.byType(OrgWorkloadView)));
      final state = container.read(orgWorkloadProvider((orgId: 'org-1', memberId: ''))).value!;
      expect((state.items.length, state.hasMore), (62, false));
      expect(find.text(_l.commonLoadMore), findsNothing);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 6000));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l.organizationAllStatuses));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l.organizationWorkCompleted).last);
      await tester.pumpAndSettle();
      expect(api.to('/organizations/org-1/owner/workload').last.query!['status'], 'completed');
      await tester.tap(find.text(_l.organizationAllMembers));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jasur Nazarov').last);
      await tester.pumpAndSettle();
      final q = api.to('/organizations/org-1/owner/workload').last.query!;
      expect((q['member_user_id'], q['status']), ('u-1', 'completed'));
      _noDialogs();
    });
  });

  group('OrgMemberScreen', () {
    testWidgets("the member's services in the owner mode; the workload tab locks the member", (tester) async {
      final api = await _pump(tester, const OrgMemberScreen(orgId: 'org-1', memberId: 'u-1'));
      expect(api.to('/organizations/org-1/members/u-1/services/manage'), hasLength(1));
      expect(find.byType(ManagedServiceTile), findsNWidgets(2));
      // 2026-11-23: karta bosilsa — holati tagida ochiladi.
      await tester.tap(find.text("Mehnat nizosi bo'yicha da'vo"));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesCfgOwnerRulesNote), findsOneWidget, reason: 'the member accepts the rules');
      expect(find.text(_l.sellerServicesV3RulesFix), findsNothing, reason: 'no button the owner cannot use');
      expect(find.text(_l.sellerServicesV3RulesView), findsNothing, reason: 'the rules sheet is the member\'s');
      expect(find.text(_l.sellerCabinetServicesAdd), findsNothing, reason: 'adding waits for the scoped form');
      expect(find.text(_l.sellerServicesV3AcceptAllTitle), findsNothing, reason: 'taking orders is the member\'s own');

      // Ochiq xizmat oynasi yopiladi, keyin ikkinchi xizmat ochiladi (2026-11-28: holat — oynada).
      Navigator.of(tester.element(find.byType(ServiceDetailsSheet))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ajrashish bo'yicha maslahat"));
      await tester.pumpAndSettle();
      expect(api.calls.where((c) => c.path.startsWith('/marketplace/')), isEmpty, reason: 'no gate, no packages');
      expect(api.calls.where((c) => c.path.contains('accepting-orders')), isEmpty);
      // 2026-11-24 (Xizmatlarim qayta dizayni): kalit o'rnida holat tanlagichi — 2026-11-28 dan xizmat oynasida
      // (karta bosilganda ochildi).
      await tester.tap(find.byKey(const ValueKey('svc-status-svc-m1-paused')));
      await tester.pumpAndSettle();
      expect(
        api.calls.where((c) => c.method == 'PATCH').single.path,
        '/organizations/org-1/members/u-1/services/svc-m1/status',
      );
      Navigator.of(tester.element(find.byType(ServiceDetailsSheet))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l.organizationTabWorkload));
      await tester.pumpAndSettle();
      final q = api.to('/organizations/org-1/owner/workload').single.query!;
      expect(q['member_user_id'], 'u-1');
      expect(find.text(_l.organizationAllMembers), findsNothing, reason: 'the member filter is locked');
    });

    testWidgets('a member that is not in the organization: "not found"', (tester) async {
      await _pump(tester, const OrgMemberScreen(orgId: 'org-1', memberId: 'u-404'));
      expect(find.text(_l.organizationMemberNotFound), findsOneWidget);
    });
  });
}
