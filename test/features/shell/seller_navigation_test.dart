import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request_routes.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_screen.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/seller_doc_requests_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/lawyer_templates_screen.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/call_history_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_join_screen.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/requests_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_documents_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_results_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_urgent_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organizations_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_client_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/tasks_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';

import '../../../test_preview/fakes/recording_fakes.dart' show FakeRecordingFiles, MemRecordingsStore;
import '../../../test_preview/fakes/seller_services_fakes.dart' show PreviewSellerServicesApi;
import '../orders/order_test_app.dart' show FakeOrdersApi;

/// Advokat/yurist navigatsiyasi (2026-11-20 da `navigation_flows_test.dart` dan
/// ajratilgan; 2026-11-21 — v3 "A" qobig'i: Bosh sahifa · Buyurtmalar ·
/// Xizmatlarim · Profil, chatlar menyu ustida, Tezkor va hujjat so'rovlari —
/// alohida sahifalar):
/// ilovaning HAQIQIY routeri (`routerProvider`, `appRedirect`) va haqiqiy
/// ekranlar, tarmoq o'rnida soxta `ApiClient` (production'ga hech narsa ketmaydi).

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

class _Satisfied extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

class _Session extends SessionController {
  _Session(this.role, {this.hidden = const [], this.secureChat = true, this.limited = false, this.newOrders = 0});

  final String role;
  final List<String> hidden;
  final bool secureChat;
  final bool limited;

  /// Kabinetdagi javob kutayotgan yangi buyurtmalar (Buyurtmalar tabi nishoni).
  final int newOrders;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'me',
      'role': role,
      'name': 'Sinov Foydalanuvchi',
      'account_status': limited ? 'pending' : 'active',
    }),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
    seller: SellerAccess.fromJson({
      'limited_access': limited,
      'available_actions': {'accept_orders': !limited, 'secure_chat': secureChat && !limited},
      'new_orders': [
        for (var i = 0; i < newOrders; i++) {'id': 'o$i', 'status': 'pending'},
        // Hali mutaxassisga yuborilmagani sanalmaydi.
        {'id': 'web', 'source': 'marketplace', 'status': 'pending_payment'},
      ],
    }),
  );
}

final _sellerOrderJson = <String, dynamic>{
  'id': 'mo-1',
  'work_id': 'MP-20261113-01',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'client': {'id': 'c-1', 'name': 'Karimova D.'},
  'started_at': '2026-11-12T08:00:00Z',
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
  'service_id': 's-1',
};

class _SellerOrder extends SellerOrderController {
  _SellerOrder(super.orderId);

  @override
  Future<SellerOrder> build() async => SellerOrder.fromJson(_sellerOrderJson);
}

class _Checklist extends OrderChecklistController {
  _Checklist(super.orderId);

  @override
  Future<OrderChecklist?> build() async => null;
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Ilova routeri bilan ochadi (kirish animatsiyasi tugagan, roziliklar qabul qilingan).
Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required SessionController Function() session,
  required ApiClient api,
  List<Override> extra = const [],
}) async {
  _phone(tester);
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  late GoRouter router;
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(UserSocket(api)),
        sessionProvider.overrideWith(session),
        badgesProvider.overrideWith(_Badges.new),
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        consentGateProvider.overrideWith(_Satisfied.new),
        ...extra,
      ],
      child: Consumer(
        builder: (context, ref, _) {
          router = ref.watch(routerProvider);
          return MaterialApp.router(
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
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  group('advocate', () {
    testWidgets(
      'secure chat closed for the cabinet: no chat button on the order page (one rule with home and "Active")',
      (tester) async {
        final router = await _pumpApp(
          tester,
          session: () => _Session('advokat', secureChat: false),
          api: FakeOrdersApi({}),
          extra: [
            sellerOrderProvider.overrideWith2(_SellerOrder.new),
            orderChecklistProvider.overrideWith2(_Checklist.new),
          ],
        );
        expect(router.state.uri.path, Routes.cabinet);
        router.push(Routes.sellerOrder('mo-1'));
        await tester.pumpAndSettle();
        expect(find.byType(SellerOrderScreen), findsOneWidget);
        expect(
          find.text(l.sellerWorkOpenChat),
          findsNothing,
          reason: 'chat buttons are not drawn when chats are closed',
        );
        expect(find.text(l.sellerWorkViewChat), findsNothing);
        expect(tester.takeException(), isNull);
        expect(router.state.uri.path, Routes.sellerOrder('mo-1'));
      },
    );

    testWidgets('secure chat open: the same button opens the room above the order', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat'),
        api: FakeOrdersApi({}),
        extra: [
          sellerOrderProvider.overrideWith2(_SellerOrder.new),
          orderChecklistProvider.overrideWith2(_Checklist.new),
        ],
      );
      router.push(Routes.sellerOrder('mo-1'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l.sellerWorkOpenChat));
      expect(tester.takeException(), isNull);
      expect(router.state.uri.path, Routes.sellerChat('room-1'));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(SellerOrderScreen), findsOneWidget);
    });

    testWidgets('old section links: urgent and documents open their own pages above the Orders tab', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist'), api: FakeOrdersApi({}));
      router.go(Routes.sellerRequestsAt(Routes.sectionDocuments));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerDocumentsList);
      expect(find.byType(SellerDocumentsListScreen), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), Routes.sellerRequests);
      expect(find.byType(RequestsScreen), findsOneWidget);

      router.go(Routes.sellerRequestsAt(Routes.sectionUrgent));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerUrgentList);
      expect(find.byType(SellerUrgentListScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Buyurtmalar filtrlari (offers → Yangi, orders → Faol) — tabning o'zi.
      router.go(Routes.sellerRequestsAt(Routes.sectionOrders));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerRequests);
      expect(find.byType(RequestsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a plain advokat: the hidden urgent list lands on the Orders tab (no broken page)', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat', hidden: const [PageIds.urgentJobs, PageIds.lawyerDocumentRequests]),
        api: FakeOrdersApi({}),
      );
      router.go(Routes.sellerRequestsAt(Routes.sectionUrgent));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerRequests);
      expect(find.byType(SellerUrgentListScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a deadline Live Activity of a hidden offer lands on "So\'rovlar" (no broken push)', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat', hidden: const ['opportunities']),
        api: FakeOrdersApi({}),
      );
      // `app.dart` dagi qoida: ochib bo'lmasa — router ko'rsatadigan tab, `go` bilan.
      final container = ProviderScope.containerOf(tester.element(find.byType(Navigator).first));
      final target = liveRouteTarget(Routes.sellerOffer('of-1'), container.read(sessionProvider))!;
      expect(target.push, isFalse);
      router.go(target.location);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(router.state.uri.path, Routes.sellerRequests);
      expect(find.byType(RequestsScreen), findsOneWidget);
    });

    // 2026-11-23: "⋮" yo'q — amallar ochilgan kartaning ichida; o'chirish tasdig'i
    // ildiz navigatorida — pastki menyuni yopadi, menyu oyna ostida bosilmaydi.
    testWidgets('My services: the delete sheet covers the tab bar (root navigator)', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat'), api: PreviewSellerServicesApi());
      router.go(Routes.services);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.services);
      expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
      await _tap(
        tester,
        find.descendant(of: find.byKey(const ValueKey('svc-svc-meros')), matching: find.byType(InkWell)).first,
      );
      await _tap(tester, find.widgetWithText(OutlinedButton, l.commonDelete).first);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'the sheet and its barrier cover the bar');
      // Fon bosilsa — oyna yopiladi, tab o'sha.
      await tester.tapAt(const Offset(20, 80));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(router.state.uri.path, Routes.services);
      expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    });
  });

  group('shell (2026-11-21, v3 "A")', () {
    List<String> labels(WidgetTester tester) => [
      for (final d in tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations)
        (d as NavigationDestination).label,
    ];

    // 2026-11-23 (egasi): pastki menyuda TH AI va "Xizmatlarim" — Bosh sahifa · Buyurtmalar · AI · Xizmatlarim · Profil.
    testWidgets('tabs: home, orders (waiting count), AI, my services, profile — no Messages tab', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat', newOrders: 2), api: FakeOrdersApi({}));
      expect(labels(tester), [l.shellCabinet, l.shellRequests, l.shellAiTab, l.sellerV3KitTabServices, l.shellProfile]);
      expect(labels(tester), ['Bosh sahifa', 'Buyurtmalar', 'AI', 'Xizmatlarim', 'Profil']);
      expect(labels(tester), isNot(contains(l.chatTitle)), reason: '"Messages" left the tab bar');
      final bar = find.byType(NavigationBar);
      // Javob kutayotganlar soni (hali mutaxassisga yuborilmagani sanalmaydi).
      expect(find.descendant(of: bar, matching: find.text('2')), findsWidgets);
      expect(find.descendant(of: bar, matching: find.byIcon(AppIcons.homeNavActive)), findsOneWidget);

      await tester.tap(find.descendant(of: bar, matching: find.text(l.sellerV3KitTabServices)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.services);
      expect(router.canPop(), isFalse, reason: 'a tab, not a pushed page');
      expect(tester.widget<NavigationBar>(bar).selectedIndex, 3);

      await tester.tap(find.descendant(of: bar, matching: find.text(l.shellAiTab)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerAi);
      expect(router.canPop(), isFalse, reason: 'a tab, not a pushed page');
      expect(tester.widget<NavigationBar>(bar).selectedIndex, 2);
      expect(find.byType(LawyerAiScreen), findsOneWidget);

      // "Natijalarim" kartasida ham "Buyurtmalar" bor — pastki menyudagisi bosiladi.
      await tester.tap(find.descendant(of: bar, matching: find.text(l.shellRequests)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerRequests);
      expect(tester.widget<NavigationBar>(bar).selectedIndex, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('not verified: Orders is locked — a lock sheet (no snack bar), "Get verified" opens onboarding', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat', limited: true), api: FakeOrdersApi({}));
      final bar = find.byType(NavigationBar);
      expect(find.descendant(of: bar, matching: find.byIcon(AppIcons.lock)), findsWidgets);
      await tester.tap(find.text(l.shellRequests));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(find.byType(SellerLockSheet), findsOneWidget);
      expect(find.text(l.sellerV3KitLockOrdersTitle), findsOneWidget);
      // Avvalgi SnackBar ("Hisobingiz tasdiqlangandan keyin ochiladi") yo'q (kabinetning
      // soxta tarmoq xatosi haqidagi xabari bundan mustasno).
      expect(find.textContaining('tasdiqlangandan keyin ochiladi'), findsNothing, reason: 'the old snack bar is gone');
      await tester.tap(find.text(l.sellerKitMenuVerify));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.onboarding);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);

      // "Xizmatlarim" qulflanmaydi (sahifa "tasdiq kutilmoqda" ko'rinishini chizadi).
      await tester.tap(find.descendant(of: bar, matching: find.text(l.sellerV3KitTabServices)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.services);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Messages" in the home header opens the chat list above the tabs; back returns home', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist'), api: FakeOrdersApi({}));
      final button = find.byType(ChatsButton);
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerChats);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'the list covers the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(tester.takeException(), isNull);
    });

    // 2026-11-21 (INT-1): "Mijozlardan hujjatlar" va "Uchrashuv yozuvlari" —
    // ildiz navigatorida, pastki menyu ustida; "orqaga" — bosh sahifa.
    testWidgets('"Mijozlardan hujjatlar" (?client=&focus=) and "Uchrashuv yozuvlari" open above the tab bar', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('yurist'),
        api: FakeOrdersApi({}),
        extra: _recordings(),
      );
      // Yo'l router'da — buyurtma sahifasidagi "Hammasini ko'rish" va yon menyu qatori chiziladi.
      expect(DocRequestRoutes.registered(tester.element(find.byType(NavigationBar)), Routes.sellerDocRequests), isTrue);
      router.push(Routes.sellerDocRequestsFor(client: 'u-c', focus: 'w1'));
      await tester.pumpAndSettle();
      final page = tester.widget<SellerDocRequestsScreen>(find.byType(SellerDocRequestsScreen));
      expect((page.client, page.focus), ('u-c', 'w1'));
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);

      router.push(Routes.recordings);
      await tester.pumpAndSettle();
      expect(find.byType(RecordingsScreen), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(tester.takeException(), isNull);
    });

    // AI maydoni (2026-11-23) — pastki menyudagi "AI" tabi, savol bilan.
    testWidgets('the AI field → the AI tab, the question goes along', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat'), api: FakeOrdersApi({}));

      await _tap(tester, find.descendant(of: find.byType(AiAskField), matching: find.byType(IconButton)));
      expect(router.state.uri.path, Routes.sellerAi);
      expect(find.byType(LawyerAiScreen), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsOneWidget, reason: 'the AI tab');
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(l.shellCabinet)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);

      // Yozilgan savol bilan: sahifa uni oladi (bir martalik `t` belgisi bilan).
      await tester.enterText(
        find.descendant(of: find.byType(AiAskField), matching: find.byType(TextField)),
        'Ishim muddati qachon tugaydi?',
      );
      await tester.pump();
      await _tap(tester, find.descendant(of: find.byType(AiAskField), matching: find.byType(IconButton)));
      expect(router.state.uri.path, Routes.sellerAi);
      final page = tester.widget<LawyerAiScreen>(find.byType(LawyerAiScreen));
      expect(page.question, 'Ishim muddati qachon tugaydi?');
      expect(page.token, isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    // TH AI ish bilan (buyurtma, chat, hujjat) — tab emas: o'sha sahifa ustida, "orqaga" — o'sha sahifa.
    testWidgets('TH AI about a case opens above the current page (not the tab); back returns there', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat'), api: FakeOrdersApi({}));
      router.push(Routes.sellerResults);
      await tester.pumpAndSettle();
      router.push(lawyerAiAboutRoute(pageId: 'lawyer_work_detail', entityType: 'service_order', entityId: 'o-1'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerAiAbout);
      expect(find.byType(LawyerAiScreen), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.sellerResults, reason: 'back to the page it was opened from');
      expect(tester.takeException(), isNull);
    });

    // 2026-11-21 (egasi): "Natijalarim kartalari ustiga bosilganda ichiga kirishi kerak" —
    // karta → "Natijalarim" sahifasining o'sha bo'limi, ildiz navigatorida; "orqaga" — bosh sahifa.
    testWidgets('a "Natijalarim" card opens its tab of the results page above the tab bar; back returns home', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat'),
        api: FakeOrdersApi({
          'GET /marketplace/me/orders': (_, _) => {
            'items': [_sellerOrderJson],
            'count': 1,
          },
        }),
      );
      // "Natijalarim" — bosh sahifaning eng pasti: ro'yxat o'sha joygacha suriladi.
      Future<void> openCard(String tab) async {
        final card = find.byKey(ValueKey('seller-stats-$tab'));
        await tester.scrollUntilVisible(card, 300, scrollable: find.byType(Scrollable).first);
        await _tap(tester, card);
      }

      for (final tab in const ['clients', 'orders', 'rating']) {
        await openCard(tab);
        expect(router.state.uri.path, Routes.sellerResults, reason: tab);
        expect(router.state.uri.queryParameters['tab'], tab);
        expect(find.byType(SellerResultsScreen), findsOneWidget);
        expect(find.byKey(ValueKey('seller-results-summary-$tab')), findsOneWidget, reason: 'the tapped tab is open');
        expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
        router.pop();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.cabinet);
      }
      // Sahifadan buyurtma ochiladi (Buyurtmalar bo'limi), "orqaga" — yana sahifa.
      await openCard('orders');
      await _tap(tester, find.byKey(const ValueKey('seller-results-order-mo-1')));
      expect(router.state.uri.path, Routes.sellerOrder('mo-1'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('limited account: no "Natijalarim" cards; the results link lands on the home', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist', limited: true), api: FakeOrdersApi({}));
      expect(find.byKey(const ValueKey('seller-stats-clients')), findsNothing);
      router.go(Routes.sellerResultsAt('rating'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(find.byType(SellerResultsScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('limited account: TH AI lands on the home (no AI field)', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist', limited: true), api: FakeOrdersApi({}));
      expect(find.byType(AiAskField), findsNothing);
      for (final path in [
        Routes.sellerAi,
        Routes.sellerAiAsk('savol'),
        lawyerAiAboutRoute(pageId: 'lawyer_work_detail'),
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.cabinet, reason: path);
      }
      expect(find.byType(LawyerAiScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 2026-11-23 (web bilan tenglik): "Bo'limlar"dagi ish joyi kartalari — har biri
    // o'z sahifasini ildiz navigatorida, pastki menyu ustida ochadi; "orqaga" — bosh sahifa.
    testWidgets('home "Bo\'limlar": clients, tasks, files, calls and recordings open above the tab bar', (
      tester,
    ) async {
      // Oddiy advokat (production siyosati): ishlar, Tezkor, hujjat so'rovlari, tashkilot yopiq.
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat', hidden: _plainAdvocate),
        api: FakeOrdersApi({}),
        extra: _recordings(),
      );
      for (final (label, path, type) in [
        (l.sellerClientsTitle, Routes.sellerClients, SellerClientsScreen),
        (l.tasksTitle, Routes.sellerTasks, TasksScreen),
        (l.workspaceTitle, Routes.sellerFiles, WorkspaceScreen),
        (l.sellerHomeCalls, Routes.sellerCalls, CallHistoryScreen),
        (l.recordingsMenu, Routes.recordings, RecordingsScreen),
      ]) {
        final card = find.descendant(of: find.byType(ServiceGrid), matching: find.text(label));
        await tester.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
        await _tap(tester, card);
        expect(router.state.uri.path, path, reason: label);
        expect(find.byType(type), findsOneWidget, reason: label);
        expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: '$label: a page above the tab bar');
        expect(tester.takeException(), isNull, reason: label);
        router.pop();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.cabinet, reason: label);
      }
    });

    testWidgets('workspace links carry their parameters (client card, day, case, task focus, folder)', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist'), api: FakeOrdersApi({}));
      router.push(Routes.sellerClient('c 1'));
      await tester.pumpAndSettle();
      expect(tester.widget<SellerClientScreen>(find.byType(SellerClientScreen)).clientId, 'c 1');
      router.pop();
      await tester.pumpAndSettle();

      router.push(Routes.sellerCalendarAt(day: '2026-11-25', caseId: 'k1'));
      await tester.pumpAndSettle();
      final calendar = tester.widget<CalendarScreen>(find.byType(CalendarScreen));
      expect((calendar.day, calendar.caseId, calendar.create), ('2026-11-25', 'k1', false));
      router.pop();
      await tester.pumpAndSettle();

      router.push(Routes.sellerTasksAt(caseId: 'k1', focus: 't-7'));
      await tester.pumpAndSettle();
      final tasks = tester.widget<TasksScreen>(find.byType(TasksScreen, skipOffstage: false));
      expect((tasks.caseId, tasks.focus, tasks.create), ('k1', 't-7', false));
      router.pop();
      await tester.pumpAndSettle();

      router.push(Routes.sellerFilesAt(folderId: 'f1', caseId: 'k1'));
      await tester.pumpAndSettle();
      final files = tester.widget<WorkspaceScreen>(find.byType(WorkspaceScreen));
      expect((files.folderId, files.caseId), ('f1', 'k1'));
      router.pop();
      await tester.pumpAndSettle();

      // Hujjat shablonlari — yurist kutubxonasi.
      router.push(Routes.sellerTemplates);
      await tester.pumpAndSettle();
      expect(find.byType(LawyerTemplatesScreen), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(tester.takeException(), isNull);
    });

    testWidgets('organization (owner), meeting invite join and feedback: their pages above the tabs', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat_tashkiloti'), api: FakeOrdersApi({}));
      router.push(Routes.organizations);
      await tester.pumpAndSettle();
      expect(find.byType(OrganizationsScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      router.push(Routes.organization('o1'));
      await tester.pumpAndSettle();
      expect(tester.widget<OrganizationScreen>(find.byType(OrganizationScreen)).orgId, 'o1');
      router.pop();
      await tester.pumpAndSettle();

      router.push(Routes.meetingJoin('r1', 'c1'));
      await tester.pumpAndSettle();
      final join = tester.widget<MeetingJoinScreen>(find.byType(MeetingJoinScreen));
      expect((join.roomId, join.callId), ('r1', 'c1'));
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      router.pop();
      await tester.pumpAndSettle();

      router.push(Routes.supportFeedback);
      await tester.pumpAndSettle();
      expect(find.byType(SupportFeedbackScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a plain advokat: organization and templates land on the home (policy, lawyer-only)', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat', hidden: const [PageIds.organization]),
        api: FakeOrdersApi({}),
      );
      for (final path in [Routes.organizations, Routes.organization('o1'), Routes.sellerTemplates]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.cabinet, reason: path);
      }
      expect(find.byType(OrganizationsScreen), findsNothing);
      expect(find.byType(LawyerTemplatesScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('limited account: workspace pages land on the home; joining and feedback stay open', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('yurist', limited: true), api: FakeOrdersApi({}));
      for (final path in [
        Routes.sellerClients,
        Routes.sellerClient('c1'),
        Routes.sellerCalendar,
        Routes.sellerTasks,
        Routes.sellerFiles,
        Routes.sellerTemplates,
        Routes.meetings,
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.cabinet, reason: path);
      }
      router.push(Routes.supportFeedback);
      await tester.pumpAndSettle();
      expect(find.byType(SupportFeedbackScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      router.push(Routes.meetingJoin('r1', 'c1'));
      await tester.pumpAndSettle();
      expect(find.byType(MeetingJoinScreen), findsOneWidget, reason: 'joining an invite is like a call');
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile tab: "Tashkilot" (owner) and "Xato va takliflar" rows', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat_tashkiloti'), api: FakeOrdersApi({}));
      router.go(Routes.sellerProfile);
      await tester.pumpAndSettle();
      for (final (label, type) in [
        (l.organizationTitle, OrganizationsScreen),
        (l.supportFbTitle, SupportFeedbackScreen),
      ]) {
        await tester.scrollUntilVisible(find.text(label), 200, scrollable: find.byType(Scrollable).first);
        await _tap(tester, find.text(label));
        expect(find.byType(type), findsOneWidget, reason: label);
        expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: label);
        router.pop();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.sellerProfile, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile tab, limited account: no organization row; feedback stays', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('advokat', limited: true), api: FakeOrdersApi({}));
      router.go(Routes.sellerProfile);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(l.supportFbTitle), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(l.supportFbTitle), findsOneWidget);
      expect(find.text(l.organizationTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile tab, plain advokat: feedback yes, organization no (hidden by the role policy)', (
      tester,
    ) async {
      final plain = await _pumpApp(
        tester,
        session: () => _Session('advokat', hidden: _plainAdvocate),
        api: FakeOrdersApi({}),
      );
      plain.go(Routes.sellerProfile);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(l.supportFbTitle), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(l.supportFbTitle), findsOneWidget);
      expect(find.text(l.organizationTitle), findsNothing, reason: 'hidden by the role policy');
      expect(tester.takeException(), isNull);
    });

    testWidgets('limited account: no "Mijozlardan hujjatlar" (home instead), the recordings stay open', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('advokat', limited: true),
        api: FakeOrdersApi({}),
        extra: _recordings(),
      );
      router.go(Routes.sellerDocRequests);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.cabinet);
      expect(find.byType(SellerDocRequestsScreen), findsNothing);

      router.push(Routes.recordings);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.recordings);
      expect(find.byType(RecordingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Oddiy advokatning rol siyosati (production): takliflar, ishlar, Tezkor
/// so'rovlar, hujjat so'rovlari va tashkilot yopiq.
const _plainAdvocate = [
  PageIds.opportunities,
  PageIds.lawyerWorks,
  PageIds.urgentJobs,
  PageIds.lawyerDocumentRequests,
  PageIds.organization,
];

/// "Uchrashuv yozuvlari" diskka tegmasin: xotiradagi bo'sh ombor.
List<Override> _recordings() => [
  recordingsStoreProvider.overrideWithValue(MemRecordingsStore(const [])),
  recordingFilesProvider.overrideWithValue(FakeRecordingFiles()),
];
