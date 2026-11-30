import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_attention_card.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_section.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';

import '../../core/doc_requests/doc_requests_fakes.dart';
import '../../core/doc_requests/doc_requests_test_app.dart';
import '../../helpers/app_harness.dart';
import '../seller/work/work_fakes.dart';

// Kirish nuqtalari boshqa bo'limlarning sahifalarida (2026-11-21): advokat
// buyurtmasida "Mijozdan hujjatlar" kapsulasi, mijoz buyurtmasida "Advokat
// sizdan hujjat so'radi" kartasi — bor/yo'q holatlari.

Map<String, dynamic> _sellerOrder({String client = 'u-c'}) => {
  'id': 'mo-1',
  'work_id': 'MP-20261121-0533',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'client_user_id': client,
  'client': {'name': 'Aziz Karimov'},
};

Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('seller order page', () {
    Future<AppLocalizations> pump(WidgetTester tester, FakeWorkApi api, {bool enabled = true}) async {
      await tester.binding.setSurfaceSize(const Size(400, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        appHarness(
          const SellerOrderScreen(orderId: 'mo-1'),
          overrides: [...workOverrides(api), docRequestsEnabledProvider.overrideWithValue(enabled)],
        ),
      );
      await _frames(tester);
      return AppLocalizations.of(tester.element(find.byType(SellerOrderScreen)));
    }

    testWidgets('"Mijozdan hujjatlar" with this client\'s requests and one "Hujjat so\'rash"', (tester) async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _sellerOrder(),
        'GET /workspace/document-requests': (_, _) => [drJson('r1', client: 'u-c')],
      });
      final l = await pump(tester, api);
      expect(find.byType(DocRequestsSection), findsOneWidget);
      expect(find.text(l.docRequestsSectionTitle), findsOneWidget);
      expect(find.text(l.docRequestsAsk), findsOneWidget);
      expect(api.queries['GET /workspace/document-requests']!.last, {'role': 'requester'});
    });

    testWidgets('no client id or the feature off — no section and no request', (tester) async {
      var api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _sellerOrder(client: ''),
        'GET /workspace/document-requests': (_, _) => [],
      });
      var l = await pump(tester, api);
      expect(find.text(l.docRequestsSectionTitle), findsNothing);
      api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => _sellerOrder(),
        'GET /workspace/document-requests': (_, _) => [],
      });
      l = await pump(tester, api, enabled: false);
      expect(find.text(l.docRequestsSectionTitle), findsNothing);
      expect(api.count('GET /workspace/document-requests'), 0);
    });
  });

  group('client order page', () {
    Map<String, dynamic> order() => {
      'id': 'o2',
      'work_id': 'MP-20261102-0002',
      'status': 'in_progress',
      'payment_status': 'paid',
      'service_title': 'Da\'vo arizasi',
      'price': 300000,
      'lawyer': {'id': 'u-9', 'name': 'Dilshod Rahimov'},
      'created_at': '2026-11-02T09:00:00Z',
    };

    Future<AppLocalizations> pump(WidgetTester tester, DrFakeApi api, {bool enabled = true}) async {
      await tester.binding.setSurfaceSize(const Size(400, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        drRouterApp(
          const OrderDetailScreen(orderId: 'o2'),
          overrides: drOverrides(api, enabled: enabled),
        ),
      );
      await _frames(tester);
      return AppLocalizations.of(tester.element(find.byType(OrderDetailScreen)));
    }

    testWidgets('the order lawyer\'s pending request shows; others don\'t', (tester) async {
      final api = DrFakeApi({
        'GET /marketplace/me/orders/o2': (_) => {'order': order()},
        'GET /workspace/document-requests': (_) => [
          drJson('r1', byId: 'u-9', by: 'Dilshod Rahimov'),
          drJson('r2', byId: 'u-other', by: 'Boshqa', title: 'Sud qarori'),
        ],
      });
      final l = await pump(tester, api);
      expect(find.byType(DocRequestsAttentionCard), findsOneWidget);
      expect(find.text(l.docRequestsAttentionOneFrom('Dilshod Rahimov')), findsOneWidget);
      expect(find.text('«${l.docRequestsPresetPassport}»'), findsOneWidget);
      expect(find.text('«${l.docRequestsPresetCourt}»'), findsNothing);
    });

    testWidgets('nothing pending or the feature off — no card', (tester) async {
      var api = DrFakeApi({
        'GET /marketplace/me/orders/o2': (_) => {'order': order()},
        'GET /workspace/document-requests': (_) => [drJson('r1', byId: 'u-9', status: 'fulfilled')],
      });
      var l = await pump(tester, api);
      expect(find.byType(DocRequestsAttentionCard), findsOneWidget);
      expect(find.text(l.docRequestsUpload), findsNothing);
      api = DrFakeApi({
        'GET /marketplace/me/orders/o2': (_) => {'order': order()},
        'GET /workspace/document-requests': (_) => [drJson('r1', byId: 'u-9')],
      });
      l = await pump(tester, api, enabled: false);
      expect(find.text(l.docRequestsUpload), findsNothing);
      expect(api.count('GET /workspace/document-requests'), 0);
    });
  });
}
