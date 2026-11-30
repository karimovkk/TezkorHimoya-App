import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/achievements_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyer_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_header.dart';

import '../profile/fake_api.dart';

final _seller = {
  'user_id': 'u-adv',
  'lawyer_name': 'Test Advokat',
  'seller_type': 'advokat',
  'lexgo_verified': true,
  'region': 'tashkent',
  'rating': 4.8,
  'reviews_count': 9,
  'experience_years': 8,
  'total_cases': 10,
  'success_rate': 80,
  'online_now': true,
  'languages': ['uz', 'ru'],
  'specializations': ['labor-disputes'],
  'categories': [
    {'id': 'c1', 'title': 'Меҳнат ва иш ҳақи', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61'},
  ],
  'services': [
    {
      'service_id': 'svc-1',
      'title': "Ishdan bo'shatish bo'yicha maslahat",
      'category_id': 'c1',
      'category_title': 'Меҳнат ва иш ҳақи',
      'delivery_minutes': 120,
    },
  ],
  'reviews': [
    {'id': 'r1', 'rating': 5, 'comment': 'Zo\'r', 'author_name': 'Ali', 'created_at': '2026-10-01T09:00:00Z'},
  ],
};

/// `GET /service-categories` (production'dagi 4 tasi, tartibi aralash) va
/// yashiriladiganlar: o'chirilgani va xizmatsizi.
const _categories = <Map<String, dynamic>>[
  {
    'id': 'c1',
    'slug': 'cat-mehnat-va-ish-haqi-3131530f61',
    'title': 'Меҳнат ва иш ҳақи',
    'description': 'Ишдан бўшатиш, иш ҳақи ва меҳнат низолари.',
    'sort_order': 27,
    'is_active': true,
    'services_count': 6,
  },
  {
    'id': 'c-oila',
    'slug': 'cat-oila-nikoh-va-ajrashish-812e4cbf94',
    'title': 'Оила, никоҳ ва ажрашиш',
    'sort_order': 21,
    'is_active': true,
    'services_count': 11,
  },
  {
    'id': 'c-sos',
    'slug': 'cat-shoshilinch-yordam-sos-0a47680773',
    'title': 'Шошилинч ёрдам (SOS)',
    'sort_order': 19,
    'is_active': true,
    'services_count': 5,
  },
  {
    'id': 'c-off',
    'slug': 'cat-yopiq-0000000000',
    'title': 'Ёпиқ',
    'sort_order': 1,
    'is_active': false,
    'services_count': 3,
  },
  {'id': 'c-empty', 'slug': 'bosh', 'title': 'Бўш', 'sort_order': 2, 'is_active': true, 'services_count': 0},
  {
    'id': 'c-uy',
    'slug': 'uy-joy-va-kochmas-mulk',
    'title': 'Уй-жой ва кўчмас мулк',
    'sort_order': 2,
    'is_active': true,
    'services_count': 12,
  },
];

/// Kartalar (sahifada ko'ringan tartibda): "Tezkor navbatchi advokat" va kategoriyalar.
List<String> _gridKeys(WidgetTester tester) => [
  for (final e
      in find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                ((w.key! as ValueKey<String>).value.startsWith('category-') ||
                    (w.key! as ValueKey<String>).value == 'service-urgent'),
            skipOffstage: false,
          )
          .evaluate())
    (e.widget.key! as ValueKey<String>).value,
];

/// Xizmatlar tabi, xizmat sahifasi, Tezkor navbatchi advokat va SOS yo'llari
/// (oxirgi ikkisi — belgi).
GoRouter _lawyersRouter({String initial = Routes.lawyers}) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: Routes.lawyers,
      builder: (_, _) => const LawyersScreen(),
      routes: [
        GoRoute(
          path: 'service/:serviceId',
          builder: (_, s) => ServiceDetailScreen(lawyerId: '', serviceId: s.pathParameters['serviceId']!),
        ),
      ],
    ),
    GoRoute(
      path: Routes.urgent,
      builder: (_, _) => const Scaffold(body: Text('URGENT')),
      routes: [
        GoRoute(
          path: 'new',
          builder: (_, s) => Scaffold(body: Text('URGENT_NEW ${s.uri.queryParameters['kind']}')),
        ),
      ],
    ),
    GoRoute(
      path: Routes.sos,
      builder: (_, _) => const Scaffold(body: Text('SOS')),
    ),
  ],
);

/// Profili marketplace'dan olib tashlangan mutaxassis (`GET /marketplace/lawyers/{id}` → 404).
class _GoneSellerRepo extends _FakeRepo {
  @override
  Future<MarketSellerDetail> seller(String userId) async =>
      throw ApiError(404, message: 'Mutaxassis topilmadi', code: 'lawyer_not_found');
}

/// Hali xizmati ham, sharhi ham yo'q mutaxassis.
class _BareSellerRepo extends _FakeRepo {
  static final _bare = {..._seller, 'services': const <Object>[], 'reviews': const <Object>[], 'reviews_count': 0};

  @override
  Future<MarketSellerDetail> seller(String userId) async => MarketSellerDetail.fromJson(_bare);

  @override
  Future<List<MarketService>> sellerServices(String userId) async => const [];
}

/// Sarlavhadagi "Xabarlar" tugmasi hisoblagichi tarmoqsiz.
class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// Hech qayerga ulanmaydigan mijoz: kutilmagan har qanday so'rov testni yiqitadi
/// (production'ga hech narsa ketmaydi).
ApiClient _noNetworkApi() => FakeApi((method, path, _) => throw StateError('no network in tests: $method $path'));

/// HTTP'siz repozitoriy: faqat ekranlar chaqiradigan metodlar. Asosidagi
/// mijoz hech qayerga ulanmaydi — override qilinmagan metod testni yiqitadi.
class _FakeRepo extends LawyersRepository {
  _FakeRepo() : super(_noNetworkApi());

  final sorts = <String>[];

  /// Mavjud xususiy chat xonasi (null — yo'q).
  PrivateChatRoom? chatRoom;

  @override
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) async {
    sorts.add(sort);
    return MarketListPage.fromJson({
      'items': [
        _seller,
        {'user_id': 'u-x', 'name': 'Tasdiqlanmagan', 'is_verified': false},
      ],
      'total': 2,
      'meta': {
        'sort_options': ['recommended', 'rating'],
      },
    });
  }

  @override
  Future<MarketAiResult> aiSearch(
    String query, {
    String region = '',
    String sellerType = '',
    CancelToken? cancelToken,
  }) async => throw ApiError(405);

  @override
  Future<List<CategoryNode>> categoryTree() async => const [];

  /// Tezkor navbatchi advokat katalogidagi turlar (production katalogi kabi — 6 ta).
  Set<String> dutyKinds = const {
    'video_consultation',
    'express_video_consultation',
    'traffic_accident_consultation',
    'chat_consultation',
    'second_opinion_single',
    'second_opinion_group',
  };

  /// Berilsa — katalogni o'qib bo'lmadi.
  ApiError? dutyKindsError;

  @override
  Future<Set<String>> dutyServiceKinds() async => dutyKindsError == null ? dutyKinds : throw dutyKindsError!;

  /// Berilsa, kategoriyalar shu tugaguncha kutadi; [categoriesError] — xato bilan.
  Completer<void>? categoriesGate;
  ApiError? categoriesError;
  int categoryReads = 0;

  @override
  Future<List<ServiceCategory>> serviceCategories() async {
    categoryReads++;
    await categoriesGate?.future;
    if (categoriesError != null) throw categoriesError!;
    return ServiceCategory.listFromJson(_categories);
  }

  @override
  Future<MarketSellerDetail> seller(String userId) async => MarketSellerDetail.fromJson(_seller);

  @override
  Future<List<MarketService>> sellerServices(String userId) async =>
      MarketSellerDetail.fromJson(_seller).seller.services;

  @override
  Future<AchievementsPage> achievements(String userId, {int offset = 0, int limit = 20}) async =>
      AchievementsPage.fromJson({
        'items': [
          {
            'id': 'a1',
            'process_stage_label': 'Sud',
            'category_title': 'Жиноят ишлари',
            'year': 2024,
            'lexgo_verified': true,
          },
        ],
      });

  @override
  Future<SellerRating> rating(String userId) async => SellerRating.fromJson({
    'rating_status': 'rated',
    'public_rating': 4.8,
    'reviews_count': 9,
    'components': {'client_reviews': 90},
    'metrics': {'completed_orders': 3, 'terminal_orders': 4, 'average_response_seconds': 4000},
  });

  @override
  Future<PrivateChatRoom?> privateChat(String sellerUserId) async => chatRoom;

  /// Xizmat pasporti (xizmat sahifasi): svc-1 — 3 ta hujjat, boshqasi — 404.
  @override
  Future<ServicePassport?> servicePassport(String serviceId) async => serviceId != 'svc-1'
      ? null
      : ServicePassport.fromJson({
          'service': {'id': 'svc-1', 'description': "Bo'shatish qonuniyligini tekshiramiz."},
          'passport': {
            'format': 'online',
            'required_documents': ['Mehnat shartnomasi', "Bo'shatish buyrug'i", 'Mehnat daftarchasi'],
          },
        });
}

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Mijoz'}),
  );
}

class _QuietSocket implements UserSocket {
  @override
  Stream<Map<String, dynamic>> get events => const Stream.empty();

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [api] — to'g'ridan-to'g'ri `apiClientProvider` ni o'qiydiganlar uchun;
/// berilmasa har qanday so'rov testni yiqitadi. [extra] — qo'shimcha override'lar.
Widget _app(Widget child, {_FakeRepo? repo, ApiClient? api, List<Override> extra = const []}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    lawyersRepositoryProvider.overrideWithValue(repo ?? _FakeRepo()),
    apiClientProvider.overrideWithValue(api ?? _noNetworkApi()),
    sessionProvider.overrideWith(_ClientSession.new),
    userSocketProvider.overrideWithValue(_QuietSocket()),
    badgesProvider.overrideWith(_NoBadges.new),
    ...extra,
  ],
  child: MaterialApp(
    locale: const Locale('uz'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

Widget _routerApp(GoRouter router, _FakeRepo repo) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    lawyersRepositoryProvider.overrideWithValue(repo),
    apiClientProvider.overrideWithValue(_noNetworkApi()),
    sessionProvider.overrideWith(_ClientSession.new),
    userSocketProvider.overrideWithValue(_QuietSocket()),
    badgesProvider.overrideWith(_NoBadges.new),
  ],
  child: MaterialApp.router(
    locale: const Locale('uz'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  ),
);

/// Telefon o'lchami (393 × 852): yo'nalish kartalari bitta ekranga sig'adi.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('LawyersScreen shows verified sellers only, in the backend order', (tester) async {
    _phone(tester);
    final repo = _FakeRepo();
    await tester.pumpWidget(_app(const LawyersScreen(), repo: repo));
    await tester.pumpAndSettle();
    // Avval kartalar; "Barcha mutaxassislar" — ro'yxat.
    await tester.tap(find.byKey(const ValueKey('category-all')));
    await tester.pumpAndSettle();
    expect(find.text('Test Advokat'), findsOneWidget);
    expect(find.text('Tasdiqlanmagan'), findsNothing);
    expect(find.byIcon(AppIcons.sort), findsNothing, reason: 'sort_options values are not confirmed: no sort menu');
    expect(repo.sorts, ['recommended']);

    // "Filtrlar" — qidiruv yonidagi belgili tugma.
    await tester.tap(find.byIcon(AppIcons.filters));
    await tester.pumpAndSettle();
    expect(find.text('Filtrlar'), findsOneWidget, reason: 'the sheet title');
    expect(find.text('1 ta natijani ko\'rsatish'), findsOneWidget);
    await tester.tap(find.text('1 ta natijani ko\'rsatish'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Test Advokat'), findsNothing);
  });

  testWidgets('Xizmatlar: the duty lawyer card first, then backend categories (sort_order, Latin names), '
      'then "All specialists"; inactive and empty categories are hidden', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    expect(_gridKeys(tester), [
      'service-urgent',
      'category-uy_joy_va_kochmas_mulk',
      'category-shoshilinch_yordam_sos',
      'category-oila_nikoh_va_ajrashish',
      'category-mehnat_va_ish_haqi',
      'category-all',
    ]);
    // Backend nomi faqat kirillda — ilova yozuvida (eski lotin) ko'rsatiladi.
    expect(find.text("Uy-joy va ko'chmas mulk"), findsOneWidget);
    expect(find.text('Mehnat va ish haqi'), findsOneWidget);
    expect(find.text('Меҳнат ва иш ҳақи'), findsNothing);
    // Ajratilgan karta: "Tezkor navbatchi advokat" va "24/7".
    expect(find.text(l.lawyersDutyLawyer), findsOneWidget);
    expect(find.text(l.lawyersDutyBadge), findsOneWidget);
    expect(find.text('Test Advokat'), findsNothing, reason: 'the cards first, no specialists list');
    expect(find.byType(BackButton), findsNothing, reason: 'the cards are the root');
    expect(find.text(l.lawyersServicesTitle), findsOneWidget);
  });

  testWidgets('a category shows ITS services (exact category_id), back returns to the cards', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
    await tester.pumpAndSettle();
    // Boshi: nomi va tavsifi (lotinda); ostida shu kategoriyaning xizmati.
    expect(find.text('Mehnat va ish haqi'), findsOneWidget);
    expect(find.text("Ishdan bo'shatish, ish haqi va mehnat nizolari."), findsOneWidget);
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
    expect(find.text("Ishdan bo'shatish bo'yicha maslahat"), findsOneWidget);
    expect(find.textContaining(l.lawyersCount(1), findRichText: true), findsOneWidget);
    // Boshqa kategoriyadagi xizmat (kalit so'zlari mos kelsa ham) — yo'q.
    expect(find.text('Aliment undirish'), findsNothing);
    expect(find.text('Test Advokat'), findsNothing);

    // Yo'nalish tanlangan: filtrlar oynasida yo'nalish qatori yo'q (takrorlanmaydi).
    await tester.tap(find.byIcon(AppIcons.filters));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('filter-category')), findsNothing);
    expect(find.byKey(const ValueKey('filter-region')), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Sarlavhadagi "orqaga" — kartalar.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_gridKeys(tester), contains('category-all'));

    // Tizim "orqaga"si ham (Android): kategoriya → kartalar.
    await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_gridKeys(tester), contains('category-all'));
  });

  testWidgets('a category: "Specialists" lists who works in it, back returns to its services; '
      'a category nobody offers — empty state with "All specialists"', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.lawyersCategorySpecialists));
    await tester.pumpAndSettle();
    expect(find.text('Test Advokat'), findsOneWidget);
    expect(find.text(l.lawyersSpecialistsTitle), findsOneWidget);
    // Filtrlar oynasida endi yo'nalish qatori bor (mutaxassislar ro'yxati).
    await tester.tap(find.byIcon(AppIcons.filters));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('filter-category')), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget, reason: 'back to the category services');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('category-oila_nikoh_va_ajrashish')));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersAreaNoServices), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, l.lawyersAllSpecialists));
    await tester.pumpAndSettle();
    expect(find.text('Test Advokat'), findsOneWidget);
  });

  testWidgets('a category lower in the grid opens at its top; back returns the grid where it was', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 330 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable)).first;
    double offset() => tester.state<ScrollableState>(list).position.pixels;

    // Karta pastda (Tezkor xizmatlari kartalaridan keyin) — unga qadar suriladi.
    final card = find.byKey(const ValueKey('category-mehnat_va_ish_haqi'));
    await tester.scrollUntilVisible(card, 80, scrollable: list);
    await tester.pumpAndSettle();
    final scrolled = offset();
    expect(scrolled, greaterThan(0));
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(CategoryHeader), findsOneWidget);
    expect(offset(), 0, reason: 'the category page starts at its header');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(offset(), scrolled, reason: 'the cards keep their scroll position');
  });

  testWidgets('each category card asks for its own one-colour icon by slug key (hash ignored)', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final images = [
      for (final e in find.byType(Image, skipOffstage: false).evaluate())
        if ((e.widget as Image).image case final AssetImage a) a.assetName,
    ];
    expect(images, [
      'assets/images/services/urgent.png',
      // Navbatchi advokatning 6 ta xizmati (Tezkor sahifasidagi bilan bir xil belgilar).
      'assets/images/services/urgent.png',
      'assets/images/services/duty_traffic.png',
      'assets/images/services/duty_video.png',
      'assets/images/services/duty_chat.png',
      'assets/images/glyphs/scales.png',
      'assets/images/services/duty_second_opinion.png',
      'assets/images/categories/uy_joy_va_kochmas_mulk.png',
      'assets/images/categories/shoshilinch_yordam_sos.png',
      'assets/images/categories/oila_nikoh_va_ajrashish.png',
      'assets/images/categories/mehnat_va_ish_haqi.png',
      'assets/images/services/specialists.png',
    ]);
  });

  testWidgets('categories: loading — skeleton cards; error — the duty lawyer card still works, "Retry" reloads', (
    tester,
  ) async {
    _phone(tester);
    final repo = _FakeRepo()..categoriesGate = Completer<void>();
    await tester.pumpWidget(_app(const LawyersScreen(), repo: repo));
    await tester.pump();
    expect(find.byType(Skeleton), findsWidgets);
    expect(_gridKeys(tester), isEmpty);

    repo.categoriesError = ApiError(500);
    repo.categoriesGate!.complete();
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(_gridKeys(tester), ['service-urgent', 'category-all']);
    expect(find.text(l.commonRetry), findsOneWidget);

    repo.categoriesError = null;
    // Navbatchi advokatning 6 ta kartasidan keyin — xato va "Qayta urinish" (pastroqda).
    await tester.ensureVisible(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(_gridKeys(tester), contains('category-mehnat_va_ish_haqi'));
    expect(repo.categoryReads, 2);
  });

  testWidgets('LawyerDetailScreen renders profile, services and sections', (tester) async {
    await tester.pumpWidget(_app(const LawyerDetailScreen(lawyerId: 'u-adv')));
    await tester.pumpAndSettle();
    expect(find.text('Test Advokat'), findsWidgets);
    await tester.scrollUntilVisible(find.text("Ishdan bo'shatish bo'yicha maslahat"), 300);
    expect(find.text("Ishdan bo'shatish bo'yicha maslahat"), findsOneWidget);
  });

  testWidgets('LawyerDetailScreen: no services and no reviews show live state icons, not static tiles', (tester) async {
    await tester.pumpWidget(_app(const LawyerDetailScreen(lawyerId: 'u-adv'), repo: _BareSellerRepo()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    // 2026-11-19 (foydalanuvchi): ma'lumot yo'qligi sabab chiqadigan belgi jonli — `IconBadge`.
    Finder badge(IconData icon) =>
        find.byWidgetPredicate((w) => w is IconBadge && w.icon == icon && w.animate, skipOffstage: false);
    for (final (text, icon) in [(l.lawyersServicesEmpty, AppIcons.store), (l.lawyersReviewsEmpty, AppIcons.star)]) {
      await tester.scrollUntilVisible(find.text(text), 300);
      final row = find.ancestor(of: find.text(text), matching: find.byType(Row)).first;
      expect(
        find.descendant(of: row, matching: badge(icon)),
        findsOneWidget,
        reason: text,
      );
      expect(
        find.descendant(of: row, matching: find.byType(IconTile)),
        findsNothing,
        reason: text,
      );
    }
  });

  testWidgets('LawyerDetailScreen: no prices and no buy buttons; a service row opens its info page', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.pumpWidget(_app(const LawyerDetailScreen(lawyerId: 'u-adv')));
    await tester.pumpAndSettle();
    expect(find.textContaining("so'm"), findsNothing);
    expect(find.byKey(const ValueKey('lawyer-private-chat')), findsNothing, reason: 'no existing chat — no button');
    await tester.scrollUntilVisible(find.text("Ishdan bo'shatish bo'yicha maslahat"), 300);
    expect(find.widgetWithText(FilledButton, l.lawyersServicesTitle), findsNothing);
  });

  testWidgets('LawyerDetailScreen: an existing private chat — "Open chat" at the bottom', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _FakeRepo()..chatRoom = const PrivateChatRoom(id: 'room-7', status: 'active');
    await tester.pumpWidget(_app(const LawyerDetailScreen(lawyerId: 'u-adv'), repo: repo));
    await tester.pumpAndSettle();
    final chat = find.byKey(const ValueKey('lawyer-private-chat'));
    expect(chat, findsOneWidget);
    expect(find.descendant(of: chat, matching: find.text(l.lawyersPrivateChatOpen)), findsOneWidget);
  });

  testWidgets('category service: a tap opens the information page (no order button)', (tester) async {
    _phone(tester);
    final router = _lawyersRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, _FakeRepo()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Ishdan bo'shatish bo'yicha maslahat"));
    await tester.pumpAndSettle();
    final page = tester.widget<ServiceDetailScreen>(find.byType(ServiceDetailScreen));
    expect((page.lawyerId, page.serviceId), ('', 'svc-1'));
    expect(find.text(l.lawyersServiceDocsCount(3)), findsOneWidget);
    expect(find.byKey(const ValueKey('service-cta')), findsNothing);
    expect(find.textContaining("so'm"), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
  });

  testWidgets('the duty lawyer card opens the urgent lawyer screen; the SOS category opens SOS', (tester) async {
    _phone(tester);
    final router = _lawyersRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, _FakeRepo()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('service-urgent')));
    await tester.pumpAndSettle();
    expect(find.text('URGENT'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('category-shoshilinch_yordam_sos')));
    await tester.pumpAndSettle();
    expect(find.text('SOS'), findsOneWidget);
  });

  // 2026-11-21 (v3, egasi qarori): navbatchi advokatning 6 ta xizmati — har biri alohida karta,
  // "Tezkor navbatchi advokat" sahifasidagi tartibda.
  testWidgets('Xizmatlar: the duty lawyer\'s six services follow its card, each marked "Navbatchi advokat" (no 24/7)', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_app(const LawyersScreen()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    const order = [
      'service-urgent',
      'duty-express',
      'duty-traffic',
      'duty-video',
      'duty-chat',
      'duty-secondSingle',
      'duty-secondGroup',
      'category-uy_joy_va_kochmas_mulk',
    ];
    final at = [for (final k in order) tester.getTopLeft(find.byKey(ValueKey(k)))];
    for (var i = 1; i < at.length; i++) {
      final sameRow = (at[i].dy - at[i - 1].dy).abs() < 1;
      expect(
        sameRow ? at[i].dx > at[i - 1].dx : at[i].dy > at[i - 1].dy,
        isTrue,
        reason: '${order[i]} after ${order[i - 1]}',
      );
    }
    // Nomlar — Tezkor sahifasidagi kartalar bilan bir xil; har birida "Navbatchi advokat".
    final names = {
      'duty-express': l.urgentKindExpress,
      'duty-traffic': l.urgentKindTraffic,
      'duty-video': l.urgentKindVideo,
      'duty-chat': l.urgentKindChat,
      'duty-secondSingle': l.urgentKindSecondSingle,
      'duty-secondGroup': l.urgentKindSecondGroup,
    };
    for (final MapEntry(:key, :value) in names.entries) {
      final card = find.byKey(ValueKey(key));
      expect(
        find.descendant(of: card, matching: find.text(value)),
        findsOneWidget,
        reason: key,
      );
      expect(
        find.descendant(of: card, matching: find.text(l.urgentDutyMark)),
        findsOneWidget,
        reason: key,
      );
    }
    // "24/7" faqat Tezkor kartasining o'zida.
    expect(find.text(l.lawyersDutyBadge), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const ValueKey('service-urgent')), matching: find.text(l.lawyersDutyBadge)),
      findsOneWidget,
    );
  });

  testWidgets('a duty service missing from the catalog is hidden; a card opens its own service page, back returns', (
    tester,
  ) async {
    _phone(tester);
    final repo = _FakeRepo()..dutyKinds = const {'chat_consultation', 'second_opinion_group'};
    final router = _lawyersRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, repo));
    await tester.pumpAndSettle();

    for (final hidden in ['duty-express', 'duty-traffic', 'duty-video', 'duty-secondSingle']) {
      expect(find.byKey(ValueKey(hidden)), findsNothing, reason: hidden);
    }
    expect(find.byKey(const ValueKey('duty-chat')), findsOneWidget);

    // Har karta darhol o'z xizmatini ochadi (sahifa ichida tur tanlanmaydi).
    await tester.tap(find.byKey(const ValueKey('duty-secondGroup')));
    await tester.pumpAndSettle();
    expect(find.text('URGENT_NEW second_opinion_group'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('duty-chat')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('duty-chat')));
    await tester.pumpAndSettle();
    expect(find.text('URGENT_NEW chat_consultation'), findsOneWidget);
  });

  testWidgets('every duty card opens its own kind; the cards stay when the catalog cannot be read', (tester) async {
    _phone(tester);
    final repo = _FakeRepo()..dutyKindsError = ApiError(503);
    final router = _lawyersRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, repo));
    await tester.pumpAndSettle();

    const kinds = {
      'duty-express': 'express_video_consultation',
      'duty-traffic': 'traffic_accident_consultation',
      'duty-video': 'video_consultation',
      'duty-chat': 'chat_consultation',
      'duty-secondSingle': 'second_opinion_single',
      'duty-secondGroup': 'second_opinion_group',
    };
    for (final MapEntry(:key, :value) in kinds.entries) {
      final card = find.byKey(ValueKey(key));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('URGENT_NEW $value'), findsOneWidget, reason: key);
      router.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('links from Home: view=all lists every specialist, view=areas shows the cards, '
      'category=<key> opens that category (the hash in the slug does not matter)', (tester) async {
    _phone(tester);
    final router = _lawyersRouter(initial: Routes.lawyersFiltered(view: 'all'));
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, _FakeRepo()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    // "Mutaxassislar" kartasi: darhol ro'yxat, havola parametrsiz yo'lga qaytadi.
    expect(find.text('Test Advokat'), findsOneWidget);
    expect(_gridKeys(tester), isEmpty);
    expect(router.routeInformationProvider.value.uri.toString(), Routes.lawyers);

    // "Xizmatlar" kartasi: kartalar (ro'yxatdan qaytadi).
    router.go(Routes.lawyersFiltered(view: 'areas'));
    await tester.pumpAndSettle();
    expect(_gridKeys(tester), contains('category-all'));
    expect(find.text('Test Advokat'), findsNothing);

    // Bosh sahifadagi "Mehnat huquqi": kategoriya kaliti bo'yicha shu kategoriya.
    router.go(Routes.lawyersFiltered(category: 'mehnat_va_ish_haqi', area: 'labor'));
    await tester.pumpAndSettle();
    expect(find.text('Mehnat va ish haqi'), findsOneWidget);
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
    expect(find.text(l.lawyersLegalLabor), findsNothing, reason: 'the category, not the keyword area');

    // Kalit topilmasa — avvalgi yo'l: yo'nalish so'zlari bo'yicha.
    router.go(Routes.lawyersFiltered(category: 'yoq_kategoriya', area: 'labor'));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersLegalLabor), findsOneWidget);
    expect(find.text("Ishdan bo'shatish bo'yicha maslahat"), findsOneWidget);
  });

  testWidgets('a link to a category waits for the categories (skeleton), then opens it', (tester) async {
    _phone(tester);
    final repo = _FakeRepo()..categoriesGate = Completer<void>();
    final router = _lawyersRouter(
      initial: Routes.lawyersFiltered(category: 'mehnat_va_ish_haqi', area: 'labor'),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, repo));
    await tester.pump();
    await tester.pump();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.text(l.lawyersLegalLabor), findsNothing, reason: 'no flash of the keyword area');
    repo.categoriesGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Mehnat va ish haqi'), findsOneWidget);
  });

  testWidgets('a removed profile opened directly: "All specialists" opens the list of all specialists', (tester) async {
    _phone(tester);
    final router = GoRouter(
      initialLocation: Routes.lawyer('u-gone'),
      routes: [
        GoRoute(
          path: Routes.lawyers,
          builder: (_, s) => Scaffold(body: Text('route:${s.uri}')),
        ),
        GoRoute(
          path: '${Routes.lawyers}/:id',
          builder: (_, s) => LawyerDetailScreen(lawyerId: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(router, _GoneSellerRepo()));
    await tester.pumpAndSettle();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.lawyersDetailNotFound), findsOneWidget);
    await tester.tap(find.text(l.lawyersDetailBack));
    await tester.pumpAndSettle();
    expect(find.text('route:${Routes.lawyers}?view=all'), findsOneWidget);
  });
}
