import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_editor_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/assigned_urgent_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';

import '../../../helpers/app_harness.dart';

/// Rol siyosati: [hidden] sahifalar yopiq.
class _Session extends SessionController {
  _Session(this.hidden);

  final List<String> hidden;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat', 'name': 'Advokat'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
    seller: SellerAccess.fromJson(const {
      'limited_access': false,
      'available_actions': {'accept_orders': true},
    }),
  );
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

final _orderJson = <String, dynamic>{
  'id': 'mo-1',
  'work_id': 'MP-20261113-01',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'price': 300000,
  'client': {'id': 'c-1', 'name': 'Karimova D.', 'phone': '+998901234567', 'phone_visible': true},
  'started_at': '2026-11-12T08:00:00Z',
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
  'complete_url': '/marketplace/orders/mo-1/complete-v2',
  'service_id': 's-1',
};

class _Orders extends SellerOrdersController {
  @override
  Future<SellerOrdersState> build() async =>
      SellerOrdersState(items: [SellerOrder.fromJson(_orderJson)], hasMore: false, pagedCount: 1);
}

class _Order extends SellerOrderController {
  _Order(super.orderId);

  @override
  Future<SellerOrder> build() async => SellerOrder.fromJson(_orderJson);
}

class _Checklist extends OrderChecklistController {
  _Checklist(super.orderId);

  @override
  Future<OrderChecklist?> build() async => OrderChecklist.fromJson({
    'items': [
      {'id': 'i1', 'title': 'Shartnomani o\'qish', 'required': true, 'status': 'done'},
      {'id': 'i2', 'title': 'Xulosa yozish', 'required': true},
    ],
  }, orderId: orderId);
}

class _DocRecord extends DocRecordController {
  _DocRecord(super.recordId);

  @override
  Future<LawyerDocRequest> build() async => LawyerDocRequest.fromJson({
    'id': recordId,
    'status': 'claimed',
    'title': 'Ishonchnoma',
    'need': 'Notarial ishonchnoma kerak',
    'client': {'name': 'Olimova S.'},
    'answers': {'full_name': 'Olimova Sevara'},
    'meeting_url': '/lawyers/me/document-requests/lr-1/meeting',
  });
}

class _EditorNeedsClaim extends DocEditorController {
  _EditorNeedsClaim(super.recordId);

  @override
  Future<DocEditorSession> build() async => throw const DocClaimNeeded('/call-center/document-requests/lr-1/claim');
}

Widget _app(Widget child, {List<String> hidden = const [], List<Override> extra = const []}) => appHarness(
  child,
  overrides: [sessionProvider.overrideWith(() => _Session(hidden)), badgesProvider.overrideWith(_Badges.new), ...extra],
);

void main() {
  for (final width in [400.0, 320.0]) {
    _screens(width);
  }
}

void _screens(double width) {
  testWidgets('RequestsScreen: oddiy advokat faqat xizmat buyurtmalarini ko\'radi [${width.round()}]', (tester) async {
    await tester.pumpWidget(
      _app(
        const RequestsScreen(),
        hidden: const ['opportunities', 'urgent_jobs', 'lawyer_document_requests', 'lawyer_works'],
        extra: [sellerOrdersProvider.overrideWith(_Orders.new)],
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final l = AppLocalizations.of(tester.element(find.byType(RequestsScreen)));
    // Bitta qator kapsula filtr (ikki qavat tab yo'q): Yangi / Faol / Yakunlangan.
    final filters = tester.widget<CapsuleFilterBar<SellerOrdersFilter>>(
      find.byType(CapsuleFilterBar<SellerOrdersFilter>),
    );
    expect(filters.items.map((f) => f.value), SellerOrdersFilter.values);
    expect(find.text(l.sellerWorkKindUrgent), findsNothing);
    expect(find.text(l.sellerWorkKindDocuments), findsNothing);
    expect(find.byTooltip(l.sellerWorkMyCases), findsNothing);
    await tester.tap(find.text(l.sellerWorkStageActive));
    // Filtr almashuvi (FilterSwitcher) tugashini kutamiz: o'tish paytida eski va yangi ro'yxat birga turadi.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Shartnoma ekspertizasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'SellerOrderScreen: ish jarayoni — nazorat ro\'yxati, topshirish, yashirilgan telefon [${width.round()}]',
    (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          const SellerOrderScreen(orderId: 'mo-1'),
          extra: [sellerOrderProvider.overrideWith2(_Order.new), orderChecklistProvider.overrideWith2(_Checklist.new)],
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final l = AppLocalizations.of(tester.element(find.byType(SellerOrderScreen)));
      // Nazorat ro'yxati ish jarayonida ochiq; majburiy band qolgan — topshirish nofaol, sababi bilan.
      expect(find.text(l.sellerWorkChecklistTitle), findsOneWidget);
      expect(find.text('Xulosa yozish'), findsOneWidget);
      final deliver = find.widgetWithText(WideButton, l.sellerOrdersDeliverAction);
      expect(deliver, findsOneWidget);
      expect(tester.widget<WideButton>(deliver).onPressed, isNull);
      expect(find.text(l.sellerWorkDeliverLeft(1)), findsOneWidget);
      expect(find.text(l.sellerWorkOpenChat), findsOneWidget);

      // Telefon — "Buyurtma tafsilotlari" kapsulasida, faqat yashirilgan ko'rinishda.
      final details = find.widgetWithText(InfoCapsule, l.sellerOrdersRowDetails);
      await tester.tap(find.descendant(of: details, matching: find.byType(InkWell)).first);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('+998 90 *** ** 67'), findsOneWidget);
      expect(find.text('+998901234567'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AssignedUrgentScreen: urgent_jobs yopiq — so\'rov yuborilmaydi [${width.round()}]', (tester) async {
    await tester.pumpWidget(_app(const AssignedUrgentScreen(requestId: 'ua-1'), hidden: const ['urgent_jobs']));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(AssignedUrgentScreen)));
    expect(find.text(l.sellerWorkUrgentUnavailable), findsOneWidget);
  });

  testWidgets('SellerDocumentRequestScreen: olinmagan ish — "Ishni olish" [${width.round()}]', (tester) async {
    await tester.binding.setSurfaceSize(Size(width, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        const SellerDocumentRequestScreen(requestId: 'lr-1'),
        extra: [
          docRecordProvider.overrideWith2(_DocRecord.new),
          docEditorProvider.overrideWith2(_EditorNeedsClaim.new),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(SellerDocumentRequestScreen)));
    expect(find.text(l.sellerWorkDocNeedClaimTitle), findsOneWidget);
    expect(find.text(l.sellerWorkDocClaim), findsOneWidget);
  });
}
