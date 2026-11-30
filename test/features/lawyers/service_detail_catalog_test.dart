import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../profile/fake_api.dart';

/// Kategoriya katalogi (2026-11-21, MOBILE §10) Xizmatlar tabida va xizmat
/// sahifasida: hech kim taklif qilmagan katalog xizmati ko'rinadi (faqat
/// ma'lumot). Tarmoq yo'q.

const _cat = <String, dynamic>{
  'id': 'c1',
  'slug': 'cat-mehnat-va-ish-haqi-3131530f61',
  'title': 'Меҳнат ва иш ҳақи',
  'title_i18n': {'uz_latn': 'Mehnat va ish haqi', 'uz_cyrl': 'Меҳнат ва иш ҳақи'},
  'sort_order': 1,
  'is_active': true,
  'services_count': 3,
  'services_url': '/services?category_id=c1&catalog_only=true&summary=true',
};

/// `services_url` javobi: taklif qilingan, taklifsiz va hujjat shabloni qatori.
const _catalog = <Map<String, dynamic>>[
  {'id': 'svc-1', 'category_id': 'c1', 'title': 'Ишдан бўшатиш бўйича маслаҳат'},
  {
    'id': 'svc-2',
    'category_id': 'c1',
    'category_title': 'Меҳнат ва иш ҳақи',
    'title': 'Меҳнат низосида судда вакиллик',
  },
  {'id': 'svc-doc', 'category_id': 'c1', 'title': 'Меҳнат шартномаси шаблони', 'document_template_id': 'tpl-1'},
];

final _seller = {
  'user_id': 'u-adv',
  'lawyer_name': 'Test Advokat',
  'seller_type': 'advokat',
  'lexgo_verified': true,
  'region': 'tashkent',
  'rating': 4.8,
  'reviews_count': 9,
  'categories': [
    {'id': 'c1', 'title': 'Меҳнат ва иш ҳақи', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61'},
  ],
  'services': [
    {
      'service_id': 'svc-1',
      'title': 'Ишдан бўшатиш бўйича маслаҳат',
      'category_id': 'c1',
      'category_title': 'Меҳнат ва иш ҳақи',
    },
  ],
};

ApiClient _noNetworkApi() => FakeApi((method, path, _) => throw StateError('no network in tests: $method $path'));

class _Repo extends LawyersRepository {
  _Repo() : super(_noNetworkApi());

  ApiError? catalogError;
  final catalogAsked = <String>[];

  @override
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) async =>
      MarketListPage.fromJson({
        'items': [_seller],
        'total': 1,
      });

  @override
  Future<MarketAiResult> aiSearch(
    String query, {
    String region = '',
    String sellerType = '',
    CancelToken? cancelToken,
  }) async => throw ApiError(405);

  @override
  Future<List<CategoryNode>> categoryTree() async => const [];

  @override
  Future<List<ServiceCategory>> serviceCategories() async => ServiceCategory.listFromJson([_cat]);

  @override
  Future<List<CatalogService>> categoryServices(ServiceCategory category) async {
    catalogAsked.add(category.servicesUrl);
    if (catalogError case final e?) throw e;
    return CatalogService.listFromJson(_catalog);
  }

  @override
  Future<Set<String>> dutyServiceKinds() async => const {};

  @override
  Future<MarketSellerDetail> seller(String userId) async => MarketSellerDetail.fromJson(_seller);

  @override
  Future<List<MarketService>> sellerServices(String userId) async =>
      MarketSellerDetail.fromJson(_seller).seller.services;

  @override
  Future<PrivateChatRoom?> privateChat(String sellerUserId) async => null;

  @override
  Future<ServicePassport?> servicePassport(String serviceId) async => null;
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-me', 'role': 'client', 'name': 'Sinov'}),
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

class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

GoRouter _router() => GoRouter(
  initialLocation: Routes.lawyers,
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
  ],
);

Future<(GoRouter, ProviderContainer)> _pump(
  WidgetTester tester,
  _Repo repo, {
  String lang = 'uz',
  double width = 393,
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        lawyersRepositoryProvider.overrideWithValue(repo),
        apiClientProvider.overrideWithValue(_noNetworkApi()),
        sessionProvider.overrideWith(_Session.new),
        userSocketProvider.overrideWithValue(_QuietSocket()),
        badgesProvider.overrideWith(_NoBadges.new),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (router, ProviderScope.containerOf(tester.element(find.byType(LawyersScreen))));
}

Future<void> _openCategory(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
  await tester.pumpAndSettle();
}

Finder _tile(String id) => find.byKey(ValueKey('service-$id'));

void _expectWhole(WidgetTester tester, String why) {
  expect(tester.takeException(), isNull, reason: why);
  for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
    final text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$why: "$text"');
    expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: '$why: "$text"');
  }
}

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  testWidgets('category: the catalog is the base — a service nobody offers is listed, no price', (tester) async {
    final repo = _Repo();
    await _pump(tester, repo);
    await _openCategory(tester);
    expect(repo.catalogAsked, ['/services?category_id=c1&catalog_only=true&summary=true']);
    expect(find.text(l.lawyersCardServicesCount(2)), findsOneWidget, reason: 'the template row is not a service');
    // Taklif qilingan — mutaxassislar soni.
    expect(find.descendant(of: _tile('svc-1'), matching: find.text(l.lawyersCount(1))), findsOneWidget);
    // Taklifsiz — "Mutaxassisni Tezkor Himoya tanlaydi", "0 ta" yo'q; narx hech qayerda yo'q.
    expect(find.descendant(of: _tile('svc-2'), matching: find.text(l.lawyersCatalogAutoPick)), findsOneWidget);
    expect(find.textContaining("so'm"), findsNothing);
    expect(find.text(l.lawyersCount(0)), findsNothing);
    expect(_tile('svc-doc'), findsNothing);
  });

  testWidgets('a catalog-only service page: information only — who does it, no order button, no offers', (
    tester,
  ) async {
    final repo = _Repo();
    final (router, _) = await _pump(tester, repo);
    await _openCategory(tester);
    await tester.tap(_tile('svc-2'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), Routes.serviceDetail('svc-2'));
    expect(find.text(l.lawyersServiceAutoSeller), findsOneWidget);
    expect(find.byKey(const ValueKey('service-cta')), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text(l.lawyersServiceOffersTitle), findsNothing);
    expect(find.textContaining("so'm"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an offered service lists the specialists who offer it', (tester) async {
    final repo = _Repo();
    await _pump(tester, repo);
    await _openCategory(tester);
    await tester.tap(_tile('svc-1'));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyersServiceOffersTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('service-offer-u-adv')), findsOneWidget);
  });

  testWidgets('catalog failed — the list from the offers stays (as before)', (tester) async {
    final repo = _Repo()..catalogError = ApiError.network();
    await _pump(tester, repo);
    await _openCategory(tester);
    expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
    expect(_tile('svc-1'), findsOneWidget);
    expect(_tile('svc-2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a specialist filter (region) keeps only offered services', (tester) async {
    final repo = _Repo();
    final (_, container) = await _pump(tester, repo);
    await _openCategory(tester);
    final filters = container.read(lawyersFilterProvider.notifier);
    filters.set(const LawyersFilter().copyWith(category: 'c1', region: 'tashkent'));
    await tester.pumpAndSettle();
    expect(_tile('svc-1'), findsOneWidget);
    expect(_tile('svc-2'), findsNothing);
    filters.set(const LawyersFilter().copyWith(category: 'c1'));
    await tester.pumpAndSettle();
    expect(_tile('svc-2'), findsOneWidget);
  });

  group('layout', () {
    for (final width in [320.0, 375.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('category list with a catalog-only service is whole ($width pt, $lang, ×$scale)', (tester) async {
            await _pump(tester, _Repo(), lang: lang, width: width, scale: scale);
            await _openCategory(tester);
            expect(_tile('svc-2'), findsOneWidget);
            _expectWhole(tester, '$width $lang ×$scale');
          });
        }
      }
    }

    testWidgets('dark', (tester) async {
      await _pump(tester, _Repo(), dark: true);
      await _openCategory(tester);
      _expectWhole(tester, 'dark');
    });
  });
}
