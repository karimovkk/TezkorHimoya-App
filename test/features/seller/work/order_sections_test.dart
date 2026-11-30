import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_document_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_rules_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/reassignment_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/rework_notice.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_missing.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_start_sheet.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Buyurtma sahifasining yangi qismlari (2026-11-23, web bilan tenglik):
// qayta bajarish izohi, buyurtma hujjati (403 — veb-saytda), ijrochi
// qoidalari, qayta biriktirish tarixi, topilmagan buyurtma va "hozir
// boshlasangiz" taxmini.

final _l = lookupAppLocalizations(const Locale('uz'));

String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, dynamic> _working({Map<String, dynamic> extra = const {}}) => {
  'id': 'mo-1',
  'work_id': 'MP-1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Ekspertiza',
  'service_id': 's1',
  'client': {'id': 'c-1', 'name': 'Karimova Dilnoza'},
  'started_at': _in(const Duration(days: -1)),
  'expected_completed_at': _in(const Duration(days: 2)),
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
  'checklist_url': '/marketplace/orders/mo-1/checklist',
  ...extra,
};

Future<void> _pumpScreen(WidgetTester tester, FakeWorkApi api, {WorkSocket? socket}) async {
  await tester.binding.setSurfaceSize(const Size(400, 3000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    appHarness(
      const SellerOrderScreen(orderId: 'mo-1'),
      overrides: workOverrides(api, socket: socket),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester tester, String title) async {
  final capsule = find.widgetWithText(InfoCapsule, title);
  await tester.ensureVisible(capsule);
  await tester.tap(find.descendant(of: capsule, matching: find.byType(InkWell)).first);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Sahifaga integrator ulaydigan bo'limlar (sahifa tartibida).
class _Host extends ConsumerWidget {
  const _Host();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(sellerOrderProvider('mo-1')).value;
    return Scaffold(
      body: o == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                OrderDocumentSection(c: SellerOrderCase.of(o)),
                OrderRulesSection(orderId: o.id),
                ReassignmentSection(order: o),
              ],
            ),
    );
  }
}

void main() {
  testWidgets('rework: in the case card — title with the count, explanation, call-center note', (tester) async {
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => _working(
        extra: {
          'complaint': {
            'rework_required': true,
            'rework_iteration': 2,
            'rework_deadline_at': _in(const Duration(hours: 5)),
            'resolution_note': 'Manzil xato',
            'resolved_at': _in(const Duration(hours: -1)),
          },
        },
      ),
    });
    await _pumpScreen(tester, api);
    expect(find.byType(ReworkNotice), findsOneWidget);
    expect(find.text(_l.sellerOrdersReworkTitleN(2)), findsOneWidget);
    expect(find.text('Manzil xato'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('new sections', () {
    Future<void> pumpHost(WidgetTester tester, FakeWorkApi api) async {
      await tester.binding.setSurfaceSize(const Size(400, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(appHarness(const _Host(), overrides: workOverrides(api)));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Map<String, Object? Function(Object?, Map<String, dynamic>?)> runtime(Map<String, dynamic> body) => {
      'GET /marketplace/services/s1/runtime-configuration': (_, _) => body,
    };

    testWidgets('order document: required — open; the record opens the document request page', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        ...runtime(const {
          'template': {'mode': 'required', 'source': 'upload', 'file_type': 'docx'},
        }),
        'GET /secure-chats/room-1': (_, _) => const {
          'room': {
            'document_lawyer_request_ids': ['dr-1', 'dr-2'],
          },
        },
        'GET /lawyers/me/document-requests/dr-2': (_, _) => const {'id': 'dr-2', 'status': 'claimed'},
      });
      await pumpHost(tester, api);
      expect(find.text(_l.sellerOrdersDocTitle), findsOneWidget);
      expect(find.text(_l.sellerOrdersDocRequired), findsOneWidget);
      expect(find.text(_l.sellerOrdersDocLeadEditor), findsOneWidget);
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersDocOpen));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(SellerDocumentRequestScreen), findsOneWidget);
      expect(tester.widget<SellerDocumentRequestScreen>(find.byType(SellerDocumentRequestScreen)).requestId, 'dr-2');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('order document: 403 — "prepared on the website", no page', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        ...runtime(const {
          'template': {'mode': 'optional', 'source': 'catalog'},
        }),
        'GET /secure-chats/room-1': (_, _) => const {
          'document_lawyer_request_ids': [
            {'id': 'dr-9'},
          ],
        },
        'GET /lawyers/me/document-requests/dr-9': (_, _) => throw ApiError(403),
      });
      await pumpHost(tester, api);
      expect(find.text(_l.sellerOrdersDocOptional), findsOneWidget);
      await _open(tester, _l.sellerOrdersDocTitle);
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersDocOpen));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(SellerDocumentRequestScreen), findsNothing);
      expect(find.widgetWithText(StateBar, _l.sellerOrdersDocWeb), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.sellerOrdersDocOpen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no record yet — the order chat; not required / no template — nothing', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        ...runtime(const {
          'template': {'mode': 'required', 'source': 'upload', 'file_type': 'pdf'},
        }),
      });
      await pumpHost(tester, api);
      expect(find.text(_l.sellerOrdersDocLeadChat), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.sellerWorkOpenChat), findsOneWidget);
      expect(api.count('GET /secure-chats/room-1'), 0, reason: 'a PDF template needs no record');
      await tester.pumpWidget(const SizedBox());

      final none = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        ...runtime(const {
          'template': {'mode': 'not_required'},
        }),
      });
      await pumpHost(tester, none);
      expect(find.text(_l.sellerOrdersDocTitle), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('executor rules (not the client\'s), four at once, the rest on "Show more"', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
        ...runtime({
          'rules': [
            for (var i = 1; i <= 6; i++)
              {'id': 'r$i', 'title': 'Qoida $i', 'body': '<p>Matn $i</p>', 'audience': 'executor'},
            {'id': 'c', 'title': 'Mijoz qoidasi', 'audience': 'client'},
          ],
        }),
      });
      await pumpHost(tester, api);
      expect(find.text(_l.sellerOrdersRulesCount(6)), findsOneWidget);
      await _open(tester, _l.sellerOrdersRulesTitle);
      expect(find.text('Qoida 4'), findsOneWidget);
      expect(find.text('Qoida 5'), findsNothing);
      expect(find.text('Mijoz qoidasi'), findsNothing);
      expect(find.text('Matn 1'), findsOneWidget, reason: 'HTML is cleaned');
      await tester.ensureVisible(find.text(_l.sellerOrdersRulesMore(2)));
      await tester.tap(find.text(_l.sellerOrdersRulesMore(2)));
      await tester.pump();
      expect(find.text('Qoida 6'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('reassignment history: who, why, from/to, accepted', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(
          extra: {
            'reassignment_history': [
              {
                'id': 'r1',
                'status': 'accepted',
                'previous_seller': {'name': 'Aliyev Sardor'},
                'new_seller': {'name': 'Rahimova Dilnoza'},
                'client_visible_reason': 'Kasal bo\'ldi',
                'reassigned_at': '2026-11-20T05:00:00Z',
                'accepted_at': '2026-11-20T06:00:00Z',
              },
            ],
          },
        ),
      });
      await pumpHost(tester, api);
      expect(find.text(_l.sellerOrdersReassignCount(1)), findsOneWidget);
      await _open(tester, _l.sellerOrdersReassignTitle);
      expect(find.text(_l.sellerOrdersReassignBy(_l.sellerOrdersReassignCallCenter)), findsOneWidget);
      expect(find.text(_l.sellerOrdersReassignReason("Kasal bo'ldi")), findsOneWidget);
      expect(find.textContaining(_l.sellerOrdersReassignFrom('Aliyev')), findsOneWidget);
      expect(find.textContaining(_l.sellerOrdersReassignAccepted), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('an order not visible yet', () {
    testWidgets('"order not found"', (tester) async {
      await tester.pumpWidget(
        appHarness(
          const Scaffold(body: SellerOrderMissing(orderId: 'ord-y')),
          overrides: workOverrides(FakeWorkApi({})),
        ),
      );
      await tester.pump();
      expect(find.text(_l.sellerWorkOrderMissingTitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  // Integratsiya (w2-orders 1, w3-ai-work 1): yangi kapsulalar va "TH AI" sahifaning o'zida.
  group('on the order page', () {
    testWidgets('document, rules and reassignment capsules sit in their places', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _working(
          extra: {
            'reassignment_history': [
              {
                'id': 'r1',
                'status': 'accepted',
                'new_seller': {'name': 'Rahimova Dilnoza'},
              },
            ],
          },
        ),
        'GET /marketplace/services/s1/runtime-configuration': (_, _) => const {
          'template': {'mode': 'required', 'source': 'upload', 'file_type': 'pdf'},
          'rules': [
            {'id': 'r1', 'title': 'Qoida 1', 'audience': 'executor'},
          ],
        },
      });
      await _pumpScreen(tester, api);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(find.byType(OrderDocumentSection), findsOneWidget);
      expect(find.byType(OrderRulesSection), findsOneWidget);
      expect(find.byType(ReassignmentSection), findsOneWidget);
      // Tartib: hujjat — qoidalardan oldin; qoidalar — tarixdan oldin; qayta biriktirish — tarixdan keyin.
      expect(top(_l.sellerOrdersDocTitle), lessThan(top(_l.sellerOrdersRulesTitle)));
      expect(top(_l.sellerOrdersRulesTitle), lessThan(top(_l.sellerOrdersRowHistory)));
      expect(top(_l.sellerOrdersReassignTitle), greaterThan(top(_l.sellerOrdersRowHistory)));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('"TH AI" in the app bar opens TH AI with this order as the context', (tester) async {
      final api = FakeWorkApi({'GET /marketplace/me/orders/mo-1': (_, _) => _working()});
      await tester.binding.setSurfaceSize(const Size(400, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = GoRouter(
        initialLocation: '/s/requests/orders/mo-1',
        routes: [
          GoRoute(
            path: '/s/requests/orders/:id',
            builder: (_, s) => SellerOrderScreen(orderId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/s/assistant',
            builder: (_, s) => Scaffold(body: Text('AI ${s.uri}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: workOverrides(api),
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
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(WorkAiButton), findsOneWidget);
      await tester.tap(find.byType(WorkAiButton));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final page = find.textContaining('AI /s/assistant');
      expect(page, findsOneWidget);
      final uri = Uri.parse((tester.widget<Text>(page).data ?? '').substring(3));
      expect(uri.path, '/s/assistant', reason: 'above the order page (2026-11-23)');
      expect(uri.queryParameters['page'], 'lawyer_work_detail');
      expect(uri.queryParameters['entity'], 'service_order');
      expect(uri.queryParameters['id'], 'mo-1');
      expect(uri.queryParameters['title'], contains('MP-1'));
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('start sheet: the service duration when the order has none, and the estimated date', (tester) async {
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => const {
        'id': 'mo-1',
        'status': 'paid',
        'payment_status': 'paid',
        'service_id': 's1',
        'can_start': true,
        'start_url': '/marketplace/orders/mo-1/start',
      },
      'GET /marketplace/services/s1/runtime-configuration': (_, q) => const {
        'duration': {'value': 2, 'unit': 'hour'},
      },
    });
    await _pumpScreen(tester, api);
    await tester.tap(find.widgetWithText(WideButton, _l.sellerWorkStartTitle));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SellerStartSheet), findsOneWidget);
    expect(
      find.text(_l.sellerWorkStartDuration('${_l.sellerWorkDurationHour(2)} · ${_l.sellerWorkDurationCalendar}')),
      findsOneWidget,
    );
    expect(find.textContaining(_l.sellerOrdersStartPreview('').split(' ').first), findsOneWidget);
    expect(api.queries['GET /marketplace/services/s1/runtime-configuration']!.first, {
      'placement': ServiceRuntime.readyPlacement,
    });
    await tester.pumpWidget(const SizedBox());
  });
}
