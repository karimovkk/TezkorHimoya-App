import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/case_detail_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cases_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_links.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// "Mening ishlarim" (2026-11-21, advokat v3 "A"): ro'yxat (kapsula filtr,
// muddat tartibi, ixcham yopilganlar) va ish sahifasi ("Holat va bosqichni
// yangilash" pastki oynada, bog'langan buyurtma tarixi). Tarmoq — soxta.

String _at(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

List<Map<String, dynamic>> _cases() => [
  {'id': 'c-later', 'title': "Keyingi oy sudi", 'status': 'court', 'deadline_at': _at(const Duration(days: 20))},
  {'id': 'c-closed', 'title': 'Arxiv ish', 'status': 'archived'},
  {'id': 'c-free', 'title': 'Muddatsiz ish', 'status': 'active'},
  {
    'id': 'c-soon',
    'title': 'Mehnat nizosi',
    'status': 'court',
    'stage': 'Birinchi instansiya',
    'next_action': "Guvohlarni tayyorlash",
    'deadline_at': _at(const Duration(hours: 20)),
    'case_number': 'CASE-1',
    'client_user_id': 'u-1',
    'order_id': 'o-1',
    'description': 'Mijoz asossiz bo\'shatilgan',
  },
  {'id': 'c-late', 'title': "Muddati o'tgan ish", 'status': 'active', 'deadline_at': _at(const Duration(days: -1))},
  {'id': 'c-done', 'title': 'Yakunlangan ish', 'status': 'completed'},
];

FakeWorkApi _api({Map<String, WorkRoute> extra = const {}}) => FakeWorkApi({
  'GET /lawyers/me/cases': (_, _) => {'items': _cases()},
  'GET /lawyers/me/clients': (_, _) => const {
    'items': [
      {'id': 'u-1', 'name': 'Aziz Karimov'},
    ],
  },
  'GET /orders/o-1/status-history': (_, _) => {
    'items': [
      {'status': 'in_progress', 'created_at': _at(const Duration(days: -1))},
      {'status': 'paid', 'created_at': _at(const Duration(days: -3))},
    ],
  },
  ...extra,
});

Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget screen,
  FakeWorkApi api, {
  List<String> hidden = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 2600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(appHarness(screen, overrides: workOverrides(api, hidden: hidden)));
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(screen.runtimeType)));
}

void main() {
  group('list', () {
    testWidgets('filter counts; open cases by deadline (overdue first), then without one; closed ones compact', (
      tester,
    ) async {
      final l = await _pump(tester, const CasesScreen(), _api());
      final bar = tester.widget<CapsuleFilterBar<CaseJobFilter>>(find.byType(CapsuleFilterBar<CaseJobFilter>));
      expect(bar.items.map((i) => i.count), [6, 4, 2]);
      expect(bar.items.map((i) => i.label), [l.commonAll, l.sellerWorkStageActive, l.sellerWorkStageCompleted]);
      final open = tester.widgetList<CaseJobCard>(find.byType(CaseJobCard)).map((c) => c.item.id).toList();
      expect(open, ['c-late', 'c-soon', 'c-later', 'c-free']);
      expect(find.byType(CaseCompactCard), findsNWidgets(2));
      // Muddat o'tgani — qizil, qolgani ko'k (yashil/sariq yo'q).
      final tones = tester.widgetList<StateBar>(find.byType(StateBar)).map((b) => b.tone).toList();
      expect(tones.first, StateBarTone.danger);
      expect(tones.skip(1), everyElement(StateBarTone.info));
      expect(find.text(l.sellerWorkOverdue), findsOneWidget);
      expect(find.text('Aziz Karimov'), findsOneWidget);
      expect(find.textContaining('Guvohlarni tayyorlash'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.descendant(
          of: find.byType(CapsuleFilterBar<CaseJobFilter>),
          matching: find.text(l.sellerWorkStageCompleted),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(
        find.descendant(
          of: find.byType(CapsuleFilterBar<CaseJobFilter>),
          matching: find.text(l.sellerWorkStageCompleted),
        ),
      );
      await _frames(tester, 6);
      expect(find.byType(CaseJobCard), findsNothing);
      expect(find.text('Arxiv ish'), findsOneWidget);
      expect(find.text('Yakunlangan ish'), findsOneWidget);
    });

    testWidgets('lawyer_works hidden: lock, no request', (tester) async {
      final api = _api();
      final l = await _pump(tester, const CasesScreen(), api, hidden: const ['lawyer_works']);
      expect(find.text(l.sellerWorkNotAvailable), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('no cases yet: empty state', (tester) async {
      final api = FakeWorkApi({
        'GET /lawyers/me/cases': (_, _) => const {'items': []},
        'GET /lawyers/me/clients': (_, _) => const {'items': []},
      });
      final l = await _pump(tester, const CasesScreen(), api);
      expect(find.text(l.sellerWorkCasesEmptyTitle), findsOneWidget);
    });
  });

  group('page', () {
    testWidgets('one primary "Update status and stage" → sheet (no dialog) → PATCH; the card updates', (tester) async {
      final api = _api(extra: {'PATCH /cases/c-soon': (_, _) => const <String, dynamic>{}});
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'c-soon'), api);
      expect(find.text('Mehnat nizosi'), findsOneWidget, reason: 'the page title');
      // 2026-11-27: raqam — kichik kulrang "ISH #…" qatorida (yagona advokat kartasi boshi).
      expect(find.textContaining('#CASE-1'), findsOneWidget);
      expect(find.text(l.sellerWorkStatusCourt), findsNothing, reason: 'the status reads with the stage, once');
      expect(find.text('${l.sellerWorkStatusCourt}$workSep${'Birinchi instansiya'}'), findsOneWidget);
      expect(find.text("Mijoz asossiz bo'shatilgan"), findsOneWidget, reason: 'the description capsule is open');

      await tester.tap(find.text(l.sellerWorkV3CaseUpdate));
      await _frames(tester, 6);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      // Holat — oyna ichidagi yagona tanlov (ChoicePills); matn yoziladi — tutqich yo'q (sudralmaydi).
      expect(find.byType(ChoicePills<String>), findsOneWidget);
      expect(find.byKey(const ValueKey('sheet-handle')), findsNothing);
      await tester.tap(find.text(l.sellerWorkStatusAppeal));
      await _frames(tester, 3);
      await tester.enterText(find.widgetWithText(TextField, l.sellerWorkCaseStage), 'Apellyatsiya sudi');
      await tester.tap(find.text(l.commonSave));
      await _frames(tester, 10);
      expect(api.bodies['PATCH /cases/c-soon'], {
        'status': 'appeal',
        'stage': 'Apellyatsiya sudi',
        'next_action': 'Guvohlarni tayyorlash',
      });
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkCaseSaved), findsOneWidget);
      expect(find.text('${l.sellerWorkStatusAppeal}$workSep${'Apellyatsiya sudi'}'), findsOneWidget);
    });

    testWidgets('saving refused (403): the sheet closes, the case turns read-only', (tester) async {
      final api = _api(
        extra: {
          'PATCH /cases/c-soon': (_, _) => throw ApiError.fromResponse(403, {'detail': "Ruxsat yo'q"}),
        },
      );
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'c-soon'), api);
      await tester.tap(find.text(l.sellerWorkV3CaseUpdate));
      await _frames(tester, 6);
      await tester.tap(find.text(l.commonSave));
      await _frames(tester, 10);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkV3CaseUpdate), findsNothing);
      expect(find.text(l.sellerWorkCaseReadOnly), findsOneWidget);
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text("Ruxsat yo'q")), findsOneWidget);
    });

    testWidgets('a field error (422) stays in the sheet under its field', (tester) async {
      final api = _api(
        extra: {
          'PATCH /cases/c-soon': (_, _) => throw ApiError.fromResponse(422, {
            'detail': [
              {
                'loc': ['body', 'stage'],
                'msg': 'Juda uzun',
              },
            ],
          }),
        },
      );
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'c-soon'), api);
      await tester.tap(find.text(l.sellerWorkV3CaseUpdate));
      await _frames(tester, 6);
      await tester.tap(find.text(l.commonSave));
      await _frames(tester, 10);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Juda uzun'), findsOneWidget);
    });

    testWidgets('linked order: history opens with the capsule; a next step asks for a note and moves', (tester) async {
      final api = _api(extra: {'PATCH /orders/o-1/status': (_, _) => const <String, dynamic>{}});
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'c-soon'), api);
      expect(api.count('GET /orders/o-1/status-history'), 0, reason: 'read when the capsule opens');
      await tester.tap(find.text(l.sellerWorkV3CaseOrder));
      await _frames(tester, 8);
      expect(api.count('GET /orders/o-1/status-history'), 1);
      expect(find.text(l.sellerWorkOrderInProgress), findsOneWidget);
      expect(find.text(l.sellerWorkFlowActionResultReady), findsOneWidget);
      expect(find.text(l.sellerWorkFlowActionDelivered), findsOneWidget);

      await tester.tap(find.text(l.sellerWorkFlowActionResultReady));
      await _frames(tester, 6);
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, l.sellerWorkV3Note), 'Xulosa tayyor');
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(FilledButton)));
      await _frames(tester, 10);
      expect(api.bodies['PATCH /orders/o-1/status'], {'status': 'result_ready', 'note': 'Xulosa tayyor'});
      expect(find.text(l.sellerWorkFlowMoved(l.sellerWorkOrderResultReady)), findsOneWidget);
    });

    testWidgets('a move that is no longer possible (409): a note, the sheet closes', (tester) async {
      final api = _api(
        extra: {
          'PATCH /orders/o-1/status': (_, _) => throw ApiError.fromResponse(409, {'detail': 'x'}),
        },
      );
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'c-soon'), api);
      await tester.tap(find.text(l.sellerWorkV3CaseOrder));
      await _frames(tester, 8);
      await tester.tap(find.text(l.sellerWorkFlowActionDelivered));
      await _frames(tester, 6);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(FilledButton)));
      await _frames(tester, 10);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.sellerWorkFlowConflict), findsOneWidget);
    });

    // "Majlis, vazifa va fayllar" (2026-11-23, w1-calendar-tasks 7 va w1-files 5):
    // bitta kapsula, asosiy amal o'zgarmaydi; har qator o'z sahifasini shu ish bilan ochadi.
    testWidgets('hearings, tasks and files: one capsule; each row opens its page with this case', (tester) async {
      final l = await _pumpRouted(tester, _api());
      expect(find.byType(CaseLinksSection), findsOneWidget);
      expect(find.text(l.sellerWorkV3CaseUpdate), findsOneWidget, reason: 'the main action is unchanged');
      await tester.tap(find.text(l.sellerWorkV3CaseTools));
      await _frames(tester, 6);
      // Uch qator: "Vazifa qo'shish" alohida emas — Vazifalar sahifasining o'zida.
      expect(find.text(l.tasksAdd), findsNothing);
      expect(find.byKey(const ValueKey('case-link-tasks')), findsOneWidget);
      for (final (label, route) in [
        (l.sellerWorkV3CaseHearingAdd, '/s/calendar?case=c-soon&new=1'),
        (l.sellerWorkV3CaseTasks, '/s/tasks?case=c-soon'),
        (l.workspaceCaseTitle, '/s/files?case=c-soon'),
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await _frames(tester, 6);
        expect(find.text('PAGE $route'), findsOneWidget, reason: label);
        GoRouter.of(tester.element(find.text('PAGE $route'))).pop();
        await _frames(tester, 6);
      }
    });

    testWidgets('a page the role policy hides is not offered; all hidden — no capsule', (tester) async {
      final l = await _pumpRouted(tester, _api(), hiddenRoutes: const ['/portal/advocate/tasks']);
      await tester.tap(find.text(l.sellerWorkV3CaseTools));
      await _frames(tester, 6);
      expect(find.text(l.sellerWorkV3CaseHearingAdd), findsOneWidget);
      expect(find.text(l.workspaceCaseTitle), findsOneWidget);
      expect(find.text(l.tasksAdd), findsNothing);
      expect(find.text(l.sellerWorkV3CaseTasks), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await _pumpRouted(
        tester,
        _api(),
        hiddenRoutes: const ['/portal/advocate/tasks', '/portal/advocate/calendar', '/portal/advocate/files'],
      );
      expect(find.byType(CaseLinksSection), findsNothing);
    });

    testWidgets('unknown case: "not found"', (tester) async {
      final l = await _pump(tester, const CaseDetailScreen(caseId: 'nope'), _api());
      expect(find.text(l.sellerWorkCaseNotFound), findsOneWidget);
    });
  });
}

/// Advokat — `hidden_routes` bilan (web portal yo'llari).
class _RoutesSession extends SessionController {
  _RoutesSession(this.hiddenRoutes);

  final List<String> hiddenRoutes;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat', 'name': 'Advokat'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_routes': hiddenRoutes})),
    seller: SellerAccess.fromJson(const {
      'limited_access': false,
      'available_actions': {'accept_orders': true},
    }),
  );
}

/// Ish sahifasi haqiqiy GoRouter ichida: kalendar, vazifalar va fayllar —
/// `PAGE <yo'l>` matni (yo'l tekshiriladi).
Future<AppLocalizations> _pumpRouted(
  WidgetTester tester,
  FakeWorkApi api, {
  List<String> hiddenRoutes = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 2600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  Widget page(GoRouterState s) => Scaffold(appBar: AppBar(), body: Text('PAGE ${s.uri}'));
  final router = GoRouter(
    initialLocation: '/s/cases/c-soon',
    routes: [
      GoRoute(
        path: '/s/cases/:id',
        builder: (_, s) => CaseDetailScreen(caseId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/s/calendar', builder: (_, s) => page(s)),
      GoRoute(path: '/s/tasks', builder: (_, s) => page(s)),
      GoRoute(path: '/s/files', builder: (_, s) => page(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: workOverrides(api, session: () => _RoutesSession(hiddenRoutes)),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await _frames(tester);
  return AppLocalizations.of(tester.element(find.byType(CaseDetailScreen)));
}
