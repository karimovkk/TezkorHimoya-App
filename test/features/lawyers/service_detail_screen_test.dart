import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show MethodCall, MethodChannel, SystemChannels;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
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
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyer_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_about_sheet.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_detail_skeleton.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_info_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_reviews_sheet.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../profile/fake_api.dart';

/// Xizmat sahifasi (2026-11-19, namuna `design/references/image copy 38.png`).
/// Faqat ma'lumot. Tarmoq yo'q: repozitoriy soxta, `ApiClient` har so'rovda
/// testni yiqitadi — sahifa hech narsa yubormaydi.

const _serviceTitle = "Ishdan bo'shatish bo'yicha maslahat";

/// Sharh (matritsa uchun — uzun ism va mutaxassis javobi bilan ham).
Map<String, dynamic> _review(String id, String author, {String reply = ''}) => {
  'id': id,
  'rating': 5,
  'comment': "Zo'r",
  'author_name': author,
  'created_at': '2026-10-01T09:00:00Z',
  if (reply.isNotEmpty) 'reply': reply,
};

/// Ko'p sharh: "Batafsil" (hamma sharhlar oynasi) ko'rinadi.
final _manyReviews = [
  _review('r1', 'Ali'),
  _review('r2', 'Abdurahmonova Gulchehra Xudoyberdiyevna', reply: 'Rahmat! Muammo hal bo\'lganidan xursandman.'),
  _review('r3', 'Bobur'),
  _review('r4', 'Dilshod'),
];

Map<String, dynamic> _sellerJson({
  bool verified = true,
  int deliveryMinutes = 120,
  String userId = 'u-adv',
  String name = 'Test Advokat',
  List<Map<String, dynamic>>? reviews,
}) => {
  'user_id': userId,
  'lawyer_name': name,
  'seller_type': 'advokat',
  'lexgo_verified': verified,
  'region': 'tashkent',
  'rating': 4.8,
  'reviews_count': 9,
  'online_now': true,
  'categories': [
    {'id': 'c1', 'title': 'Меҳнат ва иш ҳақи', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61'},
  ],
  'services': [
    {
      'service_id': 'svc-1',
      'title': _serviceTitle,
      'category_id': 'c1',
      'category_title': 'Меҳнат ва иш ҳақи',
      'delivery_minutes': deliveryMinutes,
      'experience_note': "10 yildan beri mehnat nizolari bilan ishlayman.",
    },
  ],
  'reviews': reviews ?? [_review('r1', 'Ali')],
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
];

/// `GET /services/svc-1/passport`: katalog muddati (mutaxassis tanlanmaganda shu
/// ko'rinadi; mutaxassisniki ustun), shoshilinch muddat (ko'rsatilmaydi), 3 ta hujjat.
const _passport = <String, dynamic>{
  'service': {'id': 'svc-1', 'description': "Bo'shatish qonuniyligini tekshiramiz va keyingi qadamlarni aytamiz."},
  'passport': {
    'standard_duration': '3-5',
    'urgent_duration': '1',
    'format': 'online',
    'executor_types': ['yurist', 'advokat'],
    'required_documents': ['Mehnat shartnomasi', "Bo'shatish to'g'risidagi buyruq", 'Mehnat daftarchasi'],
  },
};

ApiClient _noNetworkApi() => FakeApi((method, path, _) => throw StateError('no network in tests: $method $path'));

/// HTTP'siz repozitoriy: sahifa va uning ostidagi ekranlar chaqiradigan o'qishlar.
class _Repo extends LawyersRepository {
  _Repo() : super(_noNetworkApi());

  Map<String, dynamic> sellerBody = _sellerJson();

  /// Ro'yxatdagi boshqa mutaxassislar.
  List<Map<String, dynamic>> moreSellers = const [];

  /// Berilsa, profil javobi shu tugaguncha kutadi.
  Completer<void>? detailGate;
  ApiError? detailError;
  bool sellerGone = false;

  /// null — pasport yo'q (404).
  Map<String, dynamic>? passport = _passport;

  /// Berilsa, pasport shu tugaguncha kutadi.
  Completer<void>? passportGate;

  int passportReads = 0;
  int sellerReads = 0;
  int listReads = 0;

  List<MarketService> get _services => MarketSellerDetail.fromJson(sellerBody).seller.services;

  @override
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) async {
    listReads++;
    return MarketListPage.fromJson({
      'items': [
        sellerBody,
        ...moreSellers,
        {'user_id': 'u-x', 'name': 'Tasdiqlanmagan', 'is_verified': false},
      ],
      'total': 2 + moreSellers.length,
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

  @override
  Future<List<ServiceCategory>> serviceCategories() async => ServiceCategory.listFromJson(_categories);

  @override
  Future<MarketSellerDetail> seller(String userId) async {
    sellerReads++;
    await detailGate?.future;
    if (detailError case final e?) throw e;
    if (sellerGone) throw ApiError(404, message: 'Mutaxassis topilmadi', code: 'lawyer_not_found');
    return MarketSellerDetail.fromJson(sellerBody);
  }

  @override
  Future<List<MarketService>> sellerServices(String userId) async {
    await detailGate?.future;
    return _services;
  }

  @override
  Future<AchievementsPage> achievements(String userId, {int offset = 0, int limit = 20}) async =>
      AchievementsPage.fromJson({'items': const <Object>[]});

  @override
  Future<SellerRating> rating(String userId) async =>
      SellerRating.fromJson({'rating_status': 'rated', 'public_rating': 4.8, 'reviews_count': 9});

  @override
  Future<PrivateChatRoom?> privateChat(String sellerUserId) async => null;

  @override
  Future<ServicePassport?> servicePassport(String serviceId) async {
    passportReads++;
    await passportGate?.future;
    final body = serviceId == 'svc-1' ? passport : null;
    return body == null ? null : ServicePassport.fromJson(body);
  }
}

class _Session extends SessionController {
  _Session(this.role);

  final String role;

  @override
  SessionState build() =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'u-me', 'role': role, 'name': 'Sinov'}));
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

/// Xizmatlar tabi, mutaxassis profili va xizmat sahifalari (ilova routeridagidek).
GoRouter _router(String initial) => GoRouter(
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
        GoRoute(
          path: ':id',
          builder: (_, s) => LawyerDetailScreen(lawyerId: s.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'services/:serviceId',
              builder: (_, s) =>
                  ServiceDetailScreen(lawyerId: s.pathParameters['id']!, serviceId: s.pathParameters['serviceId']!),
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Ilova temasi va tarjimalari bilan: [router] (navigatsiya) yoki [home] (sahifa o'zi).
Widget _app(
  _Repo repo, {
  GoRouter? router,
  Widget? home,
  String role = 'client',
  Locale locale = const Locale('uz'),
  double scale = 1,
  bool dark = false,
  bool reduceMotion = false,
}) {
  Widget scaled(BuildContext context, Widget? child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion, reduceMotion: reduceMotion),
    child: child ?? const SizedBox(),
  );
  const delegates = [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      lawyersRepositoryProvider.overrideWithValue(repo),
      apiClientProvider.overrideWithValue(_noNetworkApi()),
      sessionProvider.overrideWith(() => _Session(role)),
      userSocketProvider.overrideWithValue(_QuietSocket()),
      badgesProvider.overrideWith(_NoBadges.new),
    ],
    child: router != null
        ? MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: delegates,
            builder: scaled,
            routerConfig: router,
          )
        : MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: delegates,
            builder: scaled,
            home: home,
          ),
  );
}

void _phone(WidgetTester tester, {double width = 393, double height = 852}) {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Sahifaning o'zi (routersiz) — ochilib, yuklanib bo'lgach.
Future<void> _pumpPage(
  WidgetTester tester,
  _Repo repo, {
  String lawyerId = 'u-adv',
  String serviceId = 'svc-1',
  String role = 'client',
  Locale locale = const Locale('uz'),
  double scale = 1,
  bool dark = false,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    _app(
      repo,
      home: ServiceDetailScreen(lawyerId: lawyerId, serviceId: serviceId),
      role: role,
      locale: locale,
      scale: scale,
      dark: dark,
      reduceMotion: reduceMotion,
    ),
  );
  await tester.pumpAndSettle();
}

/// Router bilan [location] dan.
Future<GoRouter> _pumpRouter(WidgetTester tester, _Repo repo, String location) async {
  final router = _router(location);
  addTearDown(router.dispose);
  await tester.pumpWidget(_app(repo, router: router));
  await tester.pumpAndSettle();
  return router;
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va balandlikda siqilmagan.
void _expectNothingCut(WidgetTester tester, String why) {
  for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
    final text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$why: a word of "$text" is split',
    );
    expect(
      p.getMinIntrinsicHeight(p.size.width),
      lessThanOrEqualTo(p.size.height + 0.5),
      reason: '$why: "$text" is clipped',
    );
  }
}

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    // Haqiqiy shriftlar (Onest, Inter): sig'ish so'z kengligiga bog'liq.
    await loadPreviewFonts();
    await initializeDateFormatting();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  group('auto (Tezkor Himoya picks the specialist)', () {
    testWidgets('information only: header, who does it, time and documents, offers; no button, no price, no share', (
      tester,
    ) async {
      _phone(tester);
      await _pumpPage(tester, _Repo(), lawyerId: '');
      expect(find.text(_serviceTitle), findsOneWidget);
      expect(find.text('Mehnat va ish haqi'), findsOneWidget);
      expect(find.text(l.lawyersServiceAutoSeller), findsOneWidget);
      expect(find.byKey(const ValueKey('service-cta')), findsNothing);
      expect(find.byKey(const ValueKey('service-row-price')), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.textContaining("so'm"), findsNothing);
      expect(find.byTooltip(l.lawyersServiceShare), findsNothing, reason: 'no public page for an unassigned service');
      expect(
        find.descendant(of: find.byKey(const ValueKey('service-row-term')), matching: find.text('3-5 kun ichida')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('service-row-docs')),
          matching: find.text(l.lawyersServiceDocsCount(3)),
        ),
        findsOneWidget,
      );
      // Pastda — shu xizmatni taklif qilayotgan mutaxassislar.
      expect(find.byKey(const ValueKey('service-offer-u-adv')), findsOneWidget);
      expect(find.byKey(const ValueKey('service-offer-u-x')), findsNothing, reason: 'unverified sellers are hidden');
      expect(tester.takeException(), isNull);
    });

    testWidgets('category → service page → back → category', (tester) async {
      _phone(tester);
      final router = await _pumpRouter(tester, _Repo(), Routes.lawyers);
      await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_serviceTitle));
      await tester.pumpAndSettle();
      final page = tester.widget<ServiceDetailScreen>(find.byType(ServiceDetailScreen));
      expect((page.lawyerId, page.serviceId), ('', 'svc-1'));
      expect(router.state.uri.toString(), Routes.serviceDetail('svc-1'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceDetailScreen), findsNothing);
      expect(find.text(l.lawyersCardServicesCount(1)), findsOneWidget);
    });

    testWidgets('"All" in the offers: the specialists of this service; back — the category', (tester) async {
      _phone(tester);
      await _pumpRouter(tester, _Repo(), Routes.lawyers);
      await tester.tap(find.byKey(const ValueKey('category-mehnat_va_ish_haqi')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_serviceTitle));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text(l.commonAll));
      expect(find.byType(ServiceDetailScreen), findsNothing);
      expect(find.text('Test Advokat'), findsOneWidget);
    });

    testWidgets('an offer opens that specialist\'s page for the same service', (tester) async {
      _phone(tester);
      final router = await _pumpRouter(tester, _Repo(), Routes.serviceDetail('svc-1'));
      final offer = find.byKey(const ValueKey('service-offer-u-adv'));
      await _tapVisible(tester, offer);
      expect(router.state.uri.toString(), Routes.lawyerService('u-adv', 'svc-1'));
      final page = tester.widget<ServiceDetailScreen>(find.byType(ServiceDetailScreen).last);
      expect((page.lawyerId, page.serviceId), ('u-adv', 'svc-1'));
    });

    testWidgets('the offers count follows the active filters, like the category card', (tester) async {
      _phone(tester);
      final repo = _Repo()
        ..moreSellers = [_sellerJson(userId: 'u-two', name: 'Ikkinchi Advokat')..['region'] = 'samarkand'];
      final router = await _pumpRouter(tester, repo, Routes.serviceDetail('svc-1'));
      expect(find.byKey(const ValueKey('service-offer-u-two')), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(LawyersScreen)));
      container.read(lawyersFilterProvider.notifier).set(const LawyersFilter().copyWith(region: 'tashkent'));
      router.push(Routes.serviceDetail('svc-1'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('service-offer-u-adv')), findsOneWidget);
      expect(find.byKey(const ValueKey('service-offer-u-two')), findsNothing);
    });
  });

  group('rows', () {
    testWidgets('documents open into the list; a single time fact is a static row (no chevron)', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo(), lawyerId: '');
      Finder chevronIn(String key) =>
          find.descendant(of: find.byKey(ValueKey(key)), matching: find.byIcon(AppIcons.expand));
      expect(chevronIn('service-row-docs'), findsOneWidget);
      expect(chevronIn('service-row-term'), findsNothing);
      expect(find.text('Mehnat shartnomasi'), findsNothing);
      await _tapVisible(tester, find.text(l.lawyersServiceDocsTitle));
      expect(find.text('Mehnat shartnomasi'), findsOneWidget);
      expect(find.text("Bo'shatish to'g'risidagi buyruq"), findsOneWidget);
      expect(find.text('Mehnat daftarchasi'), findsOneWidget);
    });

    testWidgets('specialist: one time — the specialist\'s (catalog only without it); no urgent time', (tester) async {
      _phone(tester);
      final repo = _Repo()
        ..passport = {
          'passport': {'standard_duration': '3-5', 'urgent_duration': '1', 'required_documents': <Object>[]},
        };
      await _pumpPage(tester, repo);
      final term = find.byKey(const ValueKey('service-row-term'));
      expect(find.descendant(of: term, matching: find.text('2 soat ichida')), findsOneWidget);
      // Bitta qiymat — qator ochilmaydi; katalog va shoshilinch muddat yo'q.
      expect(find.descendant(of: term, matching: find.byIcon(AppIcons.expand)), findsNothing);
      expect(find.text('3-5 kun ichida'), findsNothing);
      expect(find.text('1 kun ichida'), findsNothing);

      // Mutaxassis muddat belgilamagan — katalogdagi odatiy muddat.
      await tester.pumpWidget(const SizedBox());
      repo.sellerBody = _sellerJson(deliveryMinutes: 0);
      await _pumpPage(tester, repo);
      expect(find.descendant(of: term, matching: find.text('3-5 kun ichida')), findsOneWidget);
      // Ro'yxat bo'sh — "talab qilinmaydi", qator ochilmaydi.
      final docs = find.byKey(const ValueKey('service-row-docs'));
      expect(find.descendant(of: docs, matching: find.text(l.lawyersServiceDocsNone)), findsOneWidget);
      expect(find.descendant(of: docs, matching: find.byIcon(AppIcons.expand)), findsNothing);
    });

    testWidgets('auto: the time row waits for the catalog time; no time in the passport — no row', (tester) async {
      _phone(tester);
      final repo = _Repo()..passportGate = Completer<void>();
      await tester.pumpWidget(
        _app(
          repo,
          home: const ServiceDetailScreen(lawyerId: '', serviceId: 'svc-1'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(_serviceTitle), findsOneWidget);
      // Mutaxassisning "2 soat ichida" si ko'rsatilmaydi (uni Tezkor Himoya tanlaydi).
      expect(find.byKey(const ValueKey('service-row-term')), findsNothing);
      repo.passportGate!.complete();
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byKey(const ValueKey('service-row-term')), matching: find.text('3-5 kun ichida')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await _pumpPage(
        tester,
        _Repo()
          ..passport = {
            'passport': {'required_documents': <Object>[]},
          },
        lawyerId: '',
      );
      expect(find.byKey(const ValueKey('service-row-term')), findsNothing);
      expect(find.text('2 soat ichida'), findsNothing);
    });
  });

  group('passport', () {
    testWidgets('"More about the service" opens the sheet with the description, format, performer and note', (
      tester,
    ) async {
      _phone(tester);
      await _pumpPage(tester, _Repo());
      await _tapVisible(tester, find.byKey(const ValueKey('service-about')));
      expect(find.byType(ServiceAboutSheet), findsOneWidget);
      expect(find.text("Bo'shatish qonuniyligini tekshiramiz va keyingi qadamlarni aytamiz."), findsOneWidget);
      expect(find.text(l.lawyersServiceFormatOnline), findsOneWidget);
      // Yurist va advokat birga — bitta odamcha qiymat (GM, 2026-11-23).
      expect(find.text(l.lawyersServiceExecAny), findsOneWidget);
      // Mutaxassis izohi — o'zi yozgan matn, o'girilmaydi.
      expect(find.text(l.lawyersServiceSellerNote), findsOneWidget);
      expect(find.text('10 yildan beri mehnat nizolari bilan ishlayman.'), findsOneWidget);
    });

    testWidgets('no passport (404): no documents row, no "more" link, no error', (tester) async {
      _phone(tester);
      final repo = _Repo()..passport = null;
      await _pumpPage(tester, repo, lawyerId: '');
      expect(repo.passportReads, 1);
      expect(find.byKey(const ValueKey('service-row-docs')), findsNothing);
      expect(find.byKey(const ValueKey('service-about')), findsNothing);
      // Mutaxassis tanlanmagan: muddat faqat katalogdan — pasport yo'q, qator ham yo'q.
      expect(find.byKey(const ValueKey('service-row-term')), findsNothing);
      expect(find.text(l.commonRetry), findsNothing);
    });

    testWidgets('the raw performer code "multi" is never shown: a human label instead (A2, GM 2026-11-23)', (
      tester,
    ) async {
      _phone(tester);
      final repo = _Repo()
        ..passport = {
          'service': {'id': 'svc-1', 'description': 'Tavsif.'},
          'passport': {'executor_type': 'multi'},
        };
      await _pumpPage(tester, repo);
      await _tapVisible(tester, find.byKey(const ValueKey('service-about')));
      expect(find.text(l.lawyersServiceExecutor), findsOneWidget);
      expect(find.text(l.lawyersServiceExecMulti), findsOneWidget);
      expect(find.text('multi'), findsNothing);
    });

    testWidgets('an unknown performer code hides the row; nothing else to show — no "more" link', (tester) async {
      _phone(tester);
      final repo = _Repo()
        ..passport = {
          'service': {'id': 'svc-1'},
          'passport': {'executor_type': 'group_lawyer', 'standard_duration': '3'},
        };
      // Mutaxassis tanlanmagan: izoh yo'q — oynada ko'rsatadigan narsa qolmaydi.
      await _pumpPage(tester, repo, lawyerId: '');
      expect(find.byKey(const ValueKey('service-about')), findsNothing);
      expect(find.text('group_lawyer'), findsNothing);
    });

    testWidgets('specialist without passport: the seller note alone still opens "more"', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo()..passport = null);
      await _tapVisible(tester, find.byKey(const ValueKey('service-about')));
      expect(find.text('10 yildan beri mehnat nizolari bilan ishlayman.'), findsOneWidget);
    });
  });

  group('specialist', () {
    testWidgets('the seller line, the reviews section and share', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo());
      final line = find.byKey(const ValueKey('service-seller'));
      expect(find.descendant(of: line, matching: find.text('Test Advokat')), findsOneWidget);
      expect(find.descendant(of: line, matching: find.text('4,8 · ${l.lawyersCardReviews(9)}')), findsOneWidget);
      expect(find.byTooltip(l.lawyersServiceShare), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Ali'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(l.lawyersServiceReviewsTitle), findsOneWidget);
      expect(find.text("Zo'r"), findsOneWidget);
      expect(find.text('4,8'), findsOneWidget);
    });

    testWidgets('profile row (with "›") → the page; the seller line goes back to the profile below', (tester) async {
      _phone(tester);
      final router = await _pumpRouter(tester, _Repo(), Routes.lawyer('u-adv'));
      await tester.scrollUntilVisible(find.text(_serviceTitle), 300, scrollable: find.byType(Scrollable).first);
      // Qator sahifa ochishini "›" bildiradi; bosilsa — xizmat sahifasi.
      expect(find.descendant(of: find.byType(InkWell), matching: find.byIcon(AppIcons.chevronRight)), findsWidgets);
      await tester.tap(find.text(_serviceTitle));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceDetailScreen), findsOneWidget);
      expect(router.state.uri.toString(), Routes.lawyerService('u-adv', 'svc-1'));
      // Bitta sharh — hammasi shu yerda, "Batafsil" yo'q.
      expect(find.text(l.commonDetails), findsNothing);

      // Mutaxassis qatori — ostidagi profilga qaytadi (yangi profil ochilmaydi).
      await tester.tap(find.byKey(const ValueKey('service-seller')));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceDetailScreen), findsNothing);
      expect(find.byType(LawyerDetailScreen), findsOneWidget);
      expect(router.state.uri.toString(), Routes.lawyer('u-adv'));
    });

    testWidgets('more reviews than shown: "Details" opens all of them in a sheet', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo()..sellerBody = _sellerJson(reviews: _manyReviews));
      expect(find.text('Dilshod'), findsNothing, reason: 'the page shows 3');
      await _tapVisible(tester, find.text(l.commonDetails));
      expect(find.byType(ServiceReviewsSheet), findsOneWidget);
      for (final name in ['Ali', 'Bobur', 'Dilshod']) {
        await tester.scrollUntilVisible(
          find.descendant(of: find.byType(ServiceReviewsSheet), matching: find.text(name)),
          200,
          scrollable: find.descendant(of: find.byType(ServiceReviewsSheet), matching: find.byType(Scrollable)),
        );
      }
      expect(find.byType(LawyerDetailScreen), findsNothing);
    });

    testWidgets('share: the specialist\'s public link; no share sheet — copied', (tester) async {
      _phone(tester);
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      final shared = <MethodCall>[];
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        shared.add(call);
        return 'dev.fluttercommunity.plus/share/success';
      });
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await _pumpPage(tester, _Repo());
      await tester.tap(find.byTooltip(l.lawyersServiceShare));
      await tester.pumpAndSettle();
      final text = (shared.single.arguments as Map)['text'] as String;
      expect(text, contains(_serviceTitle));
      expect(text, contains('Test Advokat'));
      expect(text, endsWith('${Env.webBase}/uz/lawyers/u-adv'));
      expect(text, isNot(contains('buy')));
      expect(copied, isNull);

      // Tizim oynasi ochilmadi — matn nusxalanadi.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => throw Exception('no'));
      await tester.tap(find.byTooltip(l.lawyersServiceShare));
      await tester.pumpAndSettle();
      expect(copied, text);
      expect(find.text(l.commonCopied), findsOneWidget);
    });

    testWidgets('a specialist service: information only — no order button, no price, no sticky bar', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo());
      expect(find.byKey(const ValueKey('service-cta')), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.textContaining("so'm"), findsNothing);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsNothing);
    });

    for (final role in ['advokat', 'client']) {
      testWidgets('no purchase notice for any account ($role)', (tester) async {
        _phone(tester);
        await _pumpPage(tester, _Repo()..sellerBody = _sellerJson(verified: false), role: role);
        expect(find.byIcon(AppIcons.lock), findsNothing);
        expect(find.text(_serviceTitle), findsOneWidget);
      });
    }
  });

  group('states', () {
    testWidgets('loading — skeleton; then the page', (tester) async {
      _phone(tester);
      final repo = _Repo()..detailGate = Completer<void>();
      await tester.pumpWidget(
        _app(
          repo,
          home: const ServiceDetailScreen(lawyerId: 'u-adv', serviceId: 'svc-1'),
        ),
      );
      await tester.pump();
      expect(find.byType(ServiceDetailSkeleton), findsOneWidget);
      repo.detailGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ServiceDetailSkeleton), findsNothing);
      expect(find.text(_serviceTitle), findsOneWidget);
    });

    testWidgets('error — "Retry" loads the page', (tester) async {
      _phone(tester);
      final repo = _Repo()..detailError = ApiError.network();
      await _pumpPage(tester, repo);
      expect(find.text(l.commonRetry), findsOneWidget);
      repo.detailError = null;
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text(_serviceTitle), findsOneWidget);
    });

    testWidgets('a removed specialist (404) — not found', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo()..sellerGone = true);
      expect(find.text(l.lawyersDetailNotFound), findsOneWidget);
      expect(find.text(l.commonBack), findsOneWidget);
    });

    testWidgets('the service is gone: the specialist\'s and the unassigned texts', (tester) async {
      _phone(tester);
      await _pumpPage(tester, _Repo(), serviceId: 'svc-gone');
      expect(find.text(l.lawyersServiceStale), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await _pumpPage(tester, _Repo(), lawyerId: '', serviceId: 'svc-gone');
      expect(find.text(l.lawyersServiceGone), findsOneWidget);
    });
  });

  group('refresh, title, tap targets', () {
    testWidgets('pull to refresh re-reads the page; a failed refresh keeps it and says why', (tester) async {
      _phone(tester);
      final repo = _Repo();
      await _pumpPage(tester, repo);
      expect((repo.sellerReads, repo.passportReads), (1, 1));
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect((repo.sellerReads, repo.passportReads), (2, 2));

      repo.detailError = ApiError.network();
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text(_serviceTitle), findsOneWidget, reason: 'the old page stays');
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('auto: pull to refresh reloads the specialists list (offers)', (tester) async {
      _phone(tester);
      final repo = _Repo();
      await _pumpPage(tester, repo, lawyerId: '');
      final before = repo.listReads;
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(repo.listReads, before + 1);
    });

    testWidgets('the service name appears in the top bar once the header scrolls away', (tester) async {
      _phone(tester, height: 560);
      await _pumpPage(tester, _Repo()..sellerBody = _sellerJson(reviews: _manyReviews));
      final bar = find.byKey(const ValueKey('service-bar-title'));
      expect(bar, findsNothing);
      await _tapVisible(tester, find.text(l.lawyersServiceDocsTitle));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(bar, findsOneWidget);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text(_serviceTitle)), findsOneWidget);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 1200));
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
    });

    for (final auto in [false, true]) {
      testWidgets('tap targets are at least 48 pt (${auto ? 'auto' : 'specialist'})', (tester) async {
        _phone(tester, height: 2200);
        final semantics = tester.ensureSemantics();
        await _pumpPage(
          tester,
          _Repo()..sellerBody = _sellerJson(reviews: _manyReviews),
          lawyerId: auto ? '' : 'u-adv',
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });

  testWidgets('dark theme: renders without errors', (tester) async {
    _phone(tester);
    await _pumpPage(tester, _Repo(), dark: true);
    await _tapVisible(tester, find.text(l.lawyersServiceDocsTitle));
    expect(tester.takeException(), isNull);
    expect(find.byType(ServiceInfoRow), findsNWidgets(2));
  });

  // Hech narsa kesilmaydi va so'z o'rtasidan bo'linmaydi: sahifa (qatorlar ochiq,
  // sharhlarda uzun ism va mutaxassis javobi), `AppBar` dagi nom,
  // "Batafsil" sharhlar oynasi va "Xizmat haqida" oynasi — haqiqiy shriftlar bilan.
  final langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  for (final (mode, widths) in [
    ('specialist', [320.0, 375.0, 393.0, 430.0]),
    ('auto', [320.0, 430.0]),
  ]) {
    for (final width in widths) {
      for (final lang in langs) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('fits: $mode, $width pt, $lang, text ×$scale', (tester) async {
            _phone(tester, width: width, height: 800);
            final locale = previewLocale(lang);
            if (locale.scriptCode != null) {
              Intl.defaultLocale = locale.toString();
              addTearDown(() => Intl.defaultLocale = null);
            }
            final t = await AppLocalizations.delegate.load(locale);
            await _pumpPage(
              tester,
              _Repo()..sellerBody = _sellerJson(reviews: _manyReviews),
              lawyerId: mode == 'auto' ? '' : 'u-adv',
              locale: locale,
              scale: scale,
            );
            final why = '$mode $width $lang ×$scale';
            expect(tester.takeException(), isNull, reason: why);
            await _tapVisible(tester, find.text(t.lawyersServiceDocsTitle));
            expect(tester.takeException(), isNull, reason: why);
            _expectNothingCut(tester, why);

            // Sahifa oxirigacha (uzun bo'lsa — `AppBar` da nom).
            await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
            await tester.pumpAndSettle();
            _expectNothingCut(tester, '$why (scrolled)');

            // "Batafsil" — hamma sharhlar oynasi (mutaxassis xizmatida).
            if (mode != 'auto') {
              await _tapVisible(tester, find.text(t.commonDetails));
              expect(find.byType(ServiceReviewsSheet), findsOneWidget, reason: why);
              expect(tester.takeException(), isNull, reason: why);
              _expectNothingCut(tester, '$why (reviews)');
              Navigator.of(tester.element(find.byType(ServiceReviewsSheet))).pop();
              await tester.pumpAndSettle();
            }

            // "Xizmat haqida" oynasi.
            await _tapVisible(tester, find.byKey(const ValueKey('service-about')));
            expect(find.byType(ServiceAboutSheet), findsOneWidget);
            expect(tester.takeException(), isNull, reason: why);
            _expectNothingCut(tester, '$why (sheet)');
          });
        }
      }
    }
  }
}
