import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rules_gate_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/rules_gate_row.dart';

import '../../../../test_preview/fakes/base_fakes.dart' show PreviewUserSocket;
import '../../../../test_preview/fakes/seller_services_fakes.dart';
import '../../../helpers/app_harness.dart';
import 'cabinet_fake_api.dart';

// Umumiy qoidalar darvozasi (web `rulesGate.ts`, `RulesBanner`):
// `GET /marketplace/service-rules` (`service_id` siz), kutilayotganlar soni,
// qabul qilish, `marketplace.rule*` hodisasi, tepadagi qator va oyna, darvoza
// yopiq bo'lganda xizmatni yoqishdan oldin qoidalar. Tarmoq yo'q.

final _l = lookupAppLocalizations(const Locale('uz'));

const _rules = '/marketplace/service-rules';

/// Hodisalarni testdan yuboradigan socket.
class _Socket extends PreviewUserSocket {
  final controller = StreamController<Map<String, dynamic>>.broadcast();
  final resync = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> on(String prefix) => controller.stream.where((m) => '${m['event']}'.startsWith(prefix));

  @override
  Stream<void> get reconnected => resync.stream;
}

Map<String, dynamic> _rule(String id, {bool accepted = false, String at = '2026-11-10T00:00:00Z', String? service}) => {
  'id': id,
  'title': 'Qoida $id',
  'version': '1',
  'effective_at': at,
  'service_id': ?service,
  'accepted': accepted,
};

void main() {
  group('RulesGateController', () {
    (ProviderContainer, CabinetFakeApi, _Socket) setup(Object? Function(FakeCall c) reply) {
      final api = CabinetFakeApi(reply);
      final socket = _Socket();
      final c = ProviderContainer.test(
        overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(socket)],
        retry: (_, _) => null,
      );
      c.listen(rulesGateProvider, (_, _) {});
      return (c, api, socket);
    }

    test('reads the gate list without service_id; pending first by time; closed and counted', () async {
      final (c, api, _) = setup(
        (_) => {
          'items': [
            _rule('late', at: '2026-11-20T00:00:00Z'),
            _rule('old', accepted: true),
            _rule('early', at: '2026-11-01T00:00:00Z'),
            {'id': 'client', 'audience': 'client', 'accepted': false},
          ],
          'all_accepted': false,
        },
      );
      final s = await c.read(rulesGateProvider.future);
      expect(api.to(_rules).single.query, isEmpty, reason: 'no service_id — the whole gate');
      expect(s.rules.map((r) => r.id), ['early', 'late', 'old']);
      expect(s.closed, isTrue);
      expect(c.read(pendingRulesCountProvider), 2);
    });

    test('accepting: the rule stays in place; all accepted opens the gate', () async {
      final (c, api, _) = setup((call) {
        if (call.path == _rules) {
          return {
            'items': [_rule('a'), _rule('b')],
          };
        }
        return {'accepted': true, 'all_accepted': call.path.contains('/b/')};
      });
      await c.read(rulesGateProvider.future);
      final ctrl = c.read(rulesGateProvider.notifier);
      expect(await ctrl.accept('a'), isTrue);
      var s = c.read(rulesGateProvider).value!;
      expect(s.rules.map((r) => (r.id, r.accepted)), [('a', true), ('b', false)]);
      expect(s.closed, isTrue);
      expect(s.acceptedAny, isTrue);
      expect(await ctrl.accept('b'), isTrue);
      s = c.read(rulesGateProvider).value!;
      expect(s.closed, isFalse);
      expect(c.read(pendingRulesCountProvider), 0);
      expect((api.to('$_rules/a/accept').single.body! as Map)['device'], startsWith('Tezkor Himoya'));
    });

    test('a refused acceptance is kept on the rule; a second tap while busy is ignored', () async {
      final gate = Completer<Object?>();
      final (c, _, _) = setup((call) {
        if (call.path == _rules) {
          return {
            'items': [_rule('a')],
          };
        }
        return gate.future;
      });
      await c.read(rulesGateProvider.future);
      final ctrl = c.read(rulesGateProvider.notifier);
      final first = ctrl.accept('a');
      expect(await ctrl.accept('a'), isFalse, reason: 'busy');
      gate.completeError(ApiError(500));
      expect(await first, isFalse);
      final s = c.read(rulesGateProvider).value!;
      expect(s.errors['a'], isA<ApiError>());
      expect(s.accepting, isEmpty);
    });

    test('a marketplace.rule* event and a socket resync read the gate again', () async {
      var round = 0;
      final (c, api, socket) = setup((_) {
        round++;
        return {
          'items': [_rule('a', accepted: round > 1)],
        };
      });
      expect((await c.read(rulesGateProvider.future)).closed, isTrue);
      socket.controller.add({'event': 'marketplace.order_started'});
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(api.to(_rules), hasLength(1), reason: 'other events are ignored');
      socket.controller.add({'event': 'marketplace.rule_accepted', 'rule_id': 'a'});
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect((await c.read(rulesGateProvider.future)).closed, isFalse);
      socket.resync.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await c.read(rulesGateProvider.future);
      expect(api.to(_rules), hasLength(3));
    });

    test('focusFor: the service rules first, then its category, then the global ones', () async {
      final (c, _, _) = setup(
        (_) => {
          'items': [
            _rule('global', at: '2026-11-01T00:00:00Z'),
            {..._rule('cat'), 'category_id': 'c1', 'effective_at': '2026-11-02T00:00:00Z'},
            _rule('mine', service: 's1', at: '2026-11-03T00:00:00Z'),
            _rule('other', service: 's2'),
            {..._rule('othercat'), 'category_id': 'c9'},
          ],
        },
      );
      final s = await c.read(rulesGateProvider.future);
      expect(s.focusFor(serviceId: 's1', categoryId: 'c1'), ['mine', 'cat', 'global']);
    });
  });

  group('RulesGateRow and the review sheet', () {
    Future<void> pump(WidgetTester tester, Widget child, CabinetFakeApi api) async {
      tester.view.physicalSize = const Size(430 * 3, 1800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appHarness(
          child,
          overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(_Socket())],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('nothing pending, loading or 403: nothing drawn; an error: a note and "Retry"', (tester) async {
      const row = Scaffold(body: RulesGateRow(onReview: _noop));
      await pump(
        tester,
        row,
        CabinetFakeApi(
          (_) => {
            'items': [_rule('a', accepted: true)],
          },
        ),
      );
      expect(find.byType(StateBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, row, CabinetFakeApi((_) => throw ApiError(403)));
      expect(find.byType(StateBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
      var fail = true;
      await pump(
        tester,
        row,
        CabinetFakeApi((_) {
          if (fail) throw ApiError(500);
          return {
            'items': [_rule('a')],
          };
        }),
      );
      expect(find.text(_l.sellerServicesCfgGateError), findsOneWidget);
      fail = false;
      await tester.tap(find.text(_l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesCfgGateTitle(1)), findsOneWidget);
    });

    testWidgets('the row on Xizmatlarim: count, "Review", accepted in the sheet; the list is read again', (
      tester,
    ) async {
      final api = PreviewSellerServicesApi();
      tester.view.physicalSize = const Size(430 * 3, 2600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(api)));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesCfgGateTitle(2)), findsOneWidget);
      expect(api.to(_rules).where((c) => c.query?['service_id'] == null), hasLength(1));
      final reads = api.to('/lawyers/me/services/manage').length;

      await tester.tap(find.text(_l.sellerServicesCfgGateAction));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesCfgReviewLead), findsOneWidget);
      expect(find.text(_l.sellerServicesV3RulesPending(2)), findsOneWidget);
      expect(find.text('Mijoz qoidasi'), findsNothing, reason: "the client's rule is not the seller's");
      expect(find.byType(AlertDialog), findsNothing);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(FilledButton, _l.sellerServicesV3RuleAccept).first);
        await tester.pumpAndSettle();
      }
      expect(find.text(_l.sellerServicesCfgReviewDoneText), findsOneWidget);
      expect(api.to('$_rules/rule-1/accept'), hasLength(1));
      expect(api.to('$_rules/rule-2/accept'), hasLength(1));
      await tester.tap(find.widgetWithText(FilledButton, _l.sellerServicesV3RulesReady));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesCfgReviewLead), findsNothing);
      expect(find.text(_l.sellerServicesCfgGateTitle(2)), findsNothing, reason: 'the gate is open now');
      expect(api.to('/lawyers/me/services/manage').length, reads + 1, reason: 'the backend restores what was active');
    });

    testWidgets('a closed gate opens the service rules before asking the server; blocking rule first', (tester) async {
      final api = PreviewSellerServicesApi();
      tester.view.physicalSize = const Size(430 * 3, 2600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(api)));
      await tester.pumpAndSettle();
      // Nofaol xizmatni yoqish — darvoza yopiq: xizmat oynasidagi "Faol" qulfli (2026-11-28: tanlagich oynada),
      // bosilsa qoidalar.
      await tester.tap(find.byKey(const ValueKey('svc-open-svc-labour')));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesV3LockRules), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('svc-status-svc-labour-active')));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesV3RulesSheetTitle), findsOneWidget);
      expect(api.calls.where((c) => c.method == 'PATCH'), isEmpty, reason: 'nothing is sent while the gate is closed');
      expect(api.to(_rules).where((c) => c.query?['service_id'] == 'svc-labour'), hasLength(1));
    });

    testWidgets('an open gate: activation goes straight to the server', (tester) async {
      final api = PreviewSellerServicesApi(gateClosed: false);
      tester.view.physicalSize = const Size(430 * 3, 2600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(api)));
      await tester.pumpAndSettle();
      expect(find.byType(RulesGateRow), findsOneWidget);
      expect(find.text(_l.sellerServicesCfgGateAction), findsNothing);
      await tester.tap(find.byKey(const ValueKey('svc-open-svc-labour')));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerServicesV3LockRules), findsNothing, reason: 'the gate is open');
      await tester.tap(find.byKey(const ValueKey('svc-status-svc-labour-active')));
      await tester.pumpAndSettle();
      expect(api.calls.where((c) => c.method == 'PATCH').map((c) => c.path), [
        '/marketplace/me/services/svc-labour/configuration',
        '/lawyers/me/services/svc-labour/status',
      ]);
    });
  });
}

void _noop() {}
