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
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/requested_docs_screen.dart';
import 'package:tezkor_himoya_app/features/doc_requests/ui/seller_doc_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_my_documents_card.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_header.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/my_urgent_requests_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_form_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_screen.dart';

import '../../../test_preview/fakes/recording_fakes.dart' show FakeRecordingFiles, MemRecordingsStore;
import '../orders/order_test_app.dart' show FakeOrdersApi;

/// Navigatsiya tekshiruvi (2026-11-18): ilovaning HAQIQIY routeri
/// (`routerProvider` — yo'llar, qobiqlar, `appRedirect`) va haqiqiy ekranlar,
/// tarmoq o'rnida soxta `ApiClient` (production'ga hech narsa ketmaydi).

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
  _Session(this.role);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'me', 'role': role, 'name': 'Sinov Foydalanuvchi'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: role == 'client'
        ? null
        : SellerAccess.fromJson(const {
            'limited_access': false,
            'available_actions': {'accept_orders': true, 'secure_chat': true},
          }),
  );
}

final _seller = {
  'user_id': 'u-adv',
  'lawyer_name': 'Test Advokat',
  'seller_type': 'advokat',
  'lexgo_verified': true,
  'region': 'tashkent',
  'rating': 4.8,
  'categories': [
    {'id': 'c1', 'title': 'Меҳнат ва иш ҳақи', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61'},
  ],
  'services': [
    {
      'service_id': 'svc-1',
      'title': "Ishdan bo'shatish bo'yicha maslahat",
      'category_id': 'c1',
      'category_title': 'Меҳнат ва иш ҳақи',
    },
  ],
};

const _categories = <Map<String, dynamic>>[
  {
    'id': 'c1',
    'slug': 'cat-mehnat-va-ish-haqi-3131530f61',
    'title': 'Меҳнат ва иш ҳақи',
    'sort_order': 1,
    'is_active': true,
    'services_count': 6,
  },
  {
    'id': 'c-oila',
    'slug': 'cat-oila-nikoh-va-ajrashish-812e4cbf94',
    'title': 'Оила, никоҳ ва ажрашиш',
    'sort_order': 2,
    'is_active': true,
    'services_count': 11,
  },
];

/// Mijozning tarmog'i: bosh sahifa ([homeOrders] — "Jarayondagi ishlar"), Xizmatlar tabi,
/// chatlar (bo'sh) va buyurtmalar (bo'sh ro'yxat; `o-gone` — topilmaydi).
FakeOrdersApi _clientApi({List<Map<String, dynamic>> homeOrders = const []}) => FakeOrdersApi({
  // Bosh sahifa `limit` siz so'raydi, "Buyurtmalar" tabi — sahifalab.
  'GET /marketplace/me/orders': (_, q) => {'items': q?['limit'] == null ? homeOrders : const <Object>[], 'total': 0},
  'GET /marketplace/lawyers': (_, _) => {
    'items': [_seller],
    'total': 1,
  },
  'GET /service-categories': (_, _) => _categories,
  // Kategoriyalar va ularning xizmatlari katalogdan (2026-11-21, MOBILE §10).
  'GET /marketplace/service-categories': (_, _) => _categories,
  'GET /services': (_, q) => q?['category_id'] == 'c1'
      ? const <Map<String, dynamic>>[
          {
            'id': 'svc-1',
            'title': "Ishdan bo'shatish bo'yicha maslahat",
            'category_id': 'c1',
            'category_title': 'Меҳнат ва иш ҳақи',
            'is_active': true,
          },
        ]
      : const <Object>[],
  'GET /marketplace/service-category-tree': (_, _) => const <Object>[],
  'GET /secure-chats': (_, _) => const <Object>[],
  'GET /marketplace/me/orders/o-gone': (_, _) =>
      throw ApiError(404, message: 'Buyurtma topilmadi', code: 'order_not_found'),
  // Xizmat sahifasi (2026-11-19): faqat o'qish.
  'GET /services/svc-1/passport': (_, _) => {
    'service': {'id': 'svc-1', 'description': "Bo'shatish qonuniyligini tekshiramiz."},
    'passport': {
      'required_documents': ['Mehnat shartnomasi'],
    },
  },
});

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

Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Sahifaning asosiy ro'yxatini [f] ko'ringuncha surib, bosadi (ro'yxat dangasa quriladi).
Future<void> _scrollTap(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

int _selectedTab(WidgetTester tester) => tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

/// Xizmatlar tabi kartalar holatida (kategoriya, qidiruv yoki ro'yxat emas).
void _expectServiceCards(WidgetTester tester, AppLocalizations l) {
  expect(find.byKey(const ValueKey('category-all')), findsOneWidget);
  expect(find.byType(CategoryHeader), findsNothing);
  expect(find.descendant(of: find.byType(AppBar), matching: find.text(l.lawyersServicesTitle)), findsOneWidget);
}

/// Xizmatlar tabi "Barcha mutaxassislar" ro'yxatida.
void _expectSpecialists(WidgetTester tester, AppLocalizations l) {
  expect(find.byType(LawyersScreen), findsOneWidget);
  expect(find.text(l.lawyersSpecialistsTitle), findsOneWidget);
  expect(find.text('Test Advokat'), findsOneWidget);
  expect(find.byType(CategoryHeader), findsNothing);
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  group('client', () {
    testWidgets('Xizmatlar keeps its place between tabs, but "See all" and a second tap on the tab open the cards', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      expect(find.byType(HomeScreen), findsOneWidget);

      // Xizmatlar → "Mehnat va ish haqi" kategoriyasi.
      await _tap(tester, _tab(l.shellServices));
      _expectServiceCards(tester, l);
      await _tap(tester, find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      expect(find.byType(CategoryHeader), findsOneWidget);

      // Boshqa tabga o'tib qaytilsa — o'sha kategoriya (tab holati saqlanadi).
      await _tap(tester, _tab(l.shellHome));
      await _tap(tester, _tab(l.shellServices));
      expect(find.byType(CategoryHeader), findsOneWidget);

      // Bosh sahifadagi "Huquqiy yo'nalishlar → Barchasi" — barcha kartalar (eski kategoriya emas).
      await _tap(tester, _tab(l.shellHome));
      await _scrollTap(tester, find.descendant(of: find.byType(LegalAreasRow), matching: find.text(l.homeSeeAll)));
      expect(router.state.uri.toString(), Routes.lawyers, reason: 'the link parameter is applied, then dropped');
      expect(_selectedTab(tester), 1);
      _expectServiceCards(tester, l);

      // Ochiq "Xizmatlar" tabini qayta bosish — tab boshiga, kartalarga.
      await _tap(tester, find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      expect(find.byType(CategoryHeader), findsOneWidget);
      await _tap(tester, _tab(l.shellServices));
      _expectServiceCards(tester, l);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Xizmatlar → category → service page (information only) → back → category', (tester) async {
      final api = _clientApi();
      final router = await _pumpApp(tester, session: () => _Session('client'), api: api);
      await _tap(tester, _tab(l.shellServices));
      await _tap(tester, find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      await _tap(tester, find.text("Ishdan bo'shatish bo'yicha maslahat"));
      expect(find.byType(ServiceDetailScreen), findsOneWidget);
      expect(router.state.uri.toString(), Routes.serviceDetail('svc-1'));
      expect(find.text(l.lawyersServiceDocsCount(1)), findsOneWidget);
      // Sahifa faqat o'qiydi: buyurtma tugmasi ham, POST so'rov ham yo'q.
      expect(find.byKey(const ValueKey('service-cta')), findsNothing);
      expect(api.calls.where((c) => c.startsWith('POST')), isEmpty);
      expect(api.count('GET /services/svc-1/passport'), 1);

      await _tap(tester, find.byType(BackButton));
      expect(find.byType(ServiceDetailScreen), findsNothing);
      expect(find.byType(CategoryHeader), findsOneWidget);
      expect(_selectedTab(tester), 1);
      expect(api.calls.where((c) => c.startsWith('POST')), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Find a specialist" (home, no works) opens the specialists list, not the last Xizmatlar state', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      await _tap(tester, _tab(l.shellServices));
      await _tap(tester, find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      await _tap(tester, _tab(l.shellHome));

      await _scrollTap(tester, find.text(l.homeWorksEmptyCta));
      expect(_selectedTab(tester), 1);
      expect(router.state.uri.toString(), Routes.lawyers);
      _expectSpecialists(tester, l);
      // Ro'yxatdan orqaga — kartalar.
      await _tap(tester, find.byType(BackButton));
      _expectServiceCards(tester, l);
    });

    testWidgets('header chats → empty list → "Find a specialist": the specialists tab, the chat list is closed', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      await _tap(tester, find.byType(ChatsButton));
      expect(find.byType(ChatsScreen), findsOneWidget);
      expect(router.canPop(), isTrue);

      await _tap(tester, find.text(l.chatFindSpecialist));
      expect(find.byType(ChatsScreen), findsNothing);
      expect(router.canPop(), isFalse, reason: 'a tab, not a page pushed above the chat list');
      expect(_selectedTab(tester), 1);
      _expectSpecialists(tester, l);
    });

    testWidgets('a missing order opened from Home: "My service orders" opens the orders tab, not Home', (tester) async {
      final router = await _pumpApp(
        tester,
        session: () => _Session('client'),
        api: _clientApi(
          homeOrders: [
            {
              'id': 'o-gone',
              'work_id': 'MP-GONE1',
              'status': 'in_progress',
              'service_title': 'Test xizmat',
              'created_at': '2026-11-10T10:00:00Z',
            },
          ],
        ),
      );
      await _scrollTap(tester, find.byType(HomeOrderCard));
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text(l.ordersMissingTitle), findsOneWidget);

      await _tap(tester, find.text(l.ordersBackToList));
      expect(find.byType(OrderDetailScreen), findsNothing);
      expect(router.state.uri.path, Routes.orders);
      expect(find.byType(OrdersScreen), findsOneWidget);
      expect(_selectedTab(tester), 3);
      expect(router.canPop(), isFalse);
    });

    testWidgets('documents catalog ↔ "Yuridik hujjatlarim" go back and forth without stacking copies', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      router.push(Routes.documents);
      await tester.pumpAndSettle();
      expect(find.byType(DocumentsCatalogScreen), findsOneWidget);

      for (var i = 0; i < 2; i++) {
        await _tap(tester, find.byType(DocMyDocumentsCard));
        expect(find.byType(DocumentRequestsScreen), findsOneWidget);
        // "Hujjat tanlash" — ostidagi katalogga qaytadi.
        await _tap(tester, find.byTooltip(l.documentsBrowse));
        expect(find.byType(DocumentRequestsScreen, skipOffstage: false), findsNothing);
        expect(find.byType(DocumentsCatalogScreen, skipOffstage: false), findsOneWidget);
      }
      // Bitta "orqaga" — bosh sahifa.
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
      expect(router.canPop(), isFalse);

      // Teskari yo'l (profil yoki yon menyudagi "Yuridik hujjatlarim"): ro'yxat → katalog → kartasi —
      // ostidagi ro'yxatga qaytadi.
      router.push(Routes.documentRequests);
      await tester.pumpAndSettle();
      await _tap(tester, find.byTooltip(l.documentsBrowse));
      expect(find.byType(DocumentsCatalogScreen), findsOneWidget);
      await _tap(tester, find.byType(DocMyDocumentsCard));
      expect(find.byType(DocumentsCatalogScreen, skipOffstage: false), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
    });

    // 2026-11-21 (egasi): bosh sahifadagi "Avtoavariya (YTH)" kartasi ("Mutaxassislar" o'rnida) — darhol "YTH bo'yicha
    // konsultatsiya" sahifasi (Xizmatlar tabidagi YTH kartasi bilan bir xil), pastki menyu ustida; "orqaga" — bosh sahifa.
    testWidgets('Home → "Avtoavariya (YTH)" card → the YTH duty service page above the tab bar → back → Home', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      expect(router.state.uri.path, Routes.clientHome);
      await _tap(tester, find.descendant(of: find.byType(ServiceGrid), matching: find.text(l.homeLegalTraffic)));
      expect(find.byType(UrgentFormScreen), findsOneWidget);
      expect(
        tester.widget<UrgentFormScreen>(find.byType(UrgentFormScreen)).serviceKind,
        'traffic_accident_consultation',
      );
      expect(router.state.uri.toString(), Routes.urgentNew('traffic_accident_consultation'));
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
      expect(find.byType(UrgentFormScreen, skipOffstage: false), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('urgent catalog → "Mening so\'rovlarim" → back, twice, without stacking copies', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      router.push(Routes.urgent);
      await tester.pumpAndSettle();
      expect(find.byType(UrgentScreen), findsOneWidget);

      for (var i = 0; i < 2; i++) {
        await _tap(tester, find.byTooltip(l.urgentMine));
        expect(find.byType(MyUrgentRequestsScreen), findsOneWidget);
        await _tap(tester, find.byType(BackButton));
        expect(find.byType(MyUrgentRequestsScreen, skipOffstage: false), findsNothing);
        expect(find.byType(UrgentScreen, skipOffstage: false), findsOneWidget);
      }
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);

      // Profildagi "Tezkor Advokat so'rovlarim" — ro'yxat; "orqaga" — ochilgan joyga.
      router.push(Routes.urgentRequests);
      await tester.pumpAndSettle();
      expect(find.byType(MyUrgentRequestsScreen), findsOneWidget);
      expect(find.byType(UrgentScreen, skipOffstage: false), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
    });

    // 2026-11-21 (INT-1): advokat so'ragan hujjatlar va uchrashuv yozuvlari —
    // ildiz navigatorida, pastki menyu ustida; "orqaga" — ochilgan joyga.
    testWidgets('"So\'ralgan hujjatlar" (?focus=) and "Uchrashuv yozuvlari" open above the tab bar', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi(), extra: _recordings());
      // Yo'l router'da — kirish nuqtalari (profil qatori, bosh sahifa kartasi) chiziladi.
      expect(DocRequestRoutes.registered(tester.element(find.byType(HomeScreen)), Routes.requestedDocs), isTrue);
      router.push(Routes.requestedDoc('w1'));
      await tester.pumpAndSettle();
      expect(tester.widget<RequestedDocsScreen>(find.byType(RequestedDocsScreen)).focus, 'w1');
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
      expect(router.canPop(), isFalse);

      router.push(Routes.recordings);
      await tester.pumpAndSettle();
      expect(find.byType(RecordingsScreen), findsOneWidget);
      expect(find.text(l.recordingsEmptyTitle), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);

      // Advokatning sahifasi mijozga yopiq — bosh sahifa.
      router.go(Routes.sellerDocRequestsFor(client: 'u-c'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientHome);
      expect(find.byType(SellerDocRequestsScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Profile → "Uchrashuv yozuvlari" → back to the Profile tab', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi(), extra: _recordings());
      await _tap(tester, _tab(l.shellProfile));
      await _scrollTap(tester, find.text(l.recordingsMenu));
      expect(find.byType(RecordingsScreen), findsOneWidget);
      expect(router.state.uri.path, Routes.recordings);
      await _tap(tester, find.byType(BackButton));
      expect(find.byType(RecordingsScreen), findsNothing);
      expect(router.state.uri.path, Routes.clientProfile);
      expect(_selectedTab(tester), 4);
      expect(tester.takeException(), isNull);
    });

    // 2026-11-23 (w3-account): "Xato va takliflar" — Profil → Ilova guruhi; sahifa
    // menyu ustida (`/support/new?kind=feedback`), orqaga — Profil tabi.
    testWidgets('Profile → "Xato va takliflar" → the feedback form above the tab bar → back to the Profile tab', (
      tester,
    ) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      await _tap(tester, _tab(l.shellProfile));
      await _scrollTap(tester, find.text(l.supportFbTitle));
      expect(find.byType(SupportFeedbackScreen), findsOneWidget);
      expect(router.state.uri.toString(), Routes.supportFeedback);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'a page above the tab bar');
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.clientProfile);
      expect(_selectedTab(tester), 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a client cannot open seller workspace pages; an invite join is open (like a call)', (tester) async {
      final router = await _pumpApp(tester, session: () => _Session('client'), api: _clientApi());
      for (final path in [Routes.sellerClients, Routes.sellerCalendar, Routes.sellerTasks, Routes.meetings]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, Routes.clientHome, reason: path);
      }
      router.push(Routes.meetingJoin('r1', 'c1'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.meetingJoinPath);
      expect(tester.takeException(), isNull);
    });
  });
}

/// "Uchrashuv yozuvlari" diskka tegmasin: xotiradagi bo'sh ombor.
List<Override> _recordings() => [
  recordingsStoreProvider.overrideWithValue(MemRecordingsStore(const [])),
  recordingFilesProvider.overrideWithValue(FakeRecordingFiles()),
];
