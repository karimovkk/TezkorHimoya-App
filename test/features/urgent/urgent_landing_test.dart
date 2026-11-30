import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_banner.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_searching_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_grid.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_head.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_tile.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'urgent_live_fakes.dart';
import 'urgent_request_fixtures.dart' show StubCallHost;

// "Tezkor navbatchi advokat" bosh sahifasi — `/c/urgent` (2026-11-21, egasi
// tasdiqlagan v3): AppBar ("Mening so'rovlarim" va faol so'rovlar soni), ko'k
// banner, eng muhim faol so'rov (ish kartasi va bitta pastki joy), 2 ustunli
// xizmat kartalari (har biri — o'z formasi). Haqiqiy sahifa, router va
// shriftlar; soxta ombor (tarmoq yo'q). Forma — alohida sahifa, o'z testlarida.

final _now = DateTime.utc(2026, 11, 21, 12);

String _at(Duration d) => _now.add(d).toIso8601String();

/// docs/backend_samples/urgent-advokat_catalog.json (production javobi).
const _catalogJson = '''
{"title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","meeting_minutes":30,"variant":"ordinary"},{"key":"express_video_consultation","meeting_minutes":30,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","meeting_minutes":30,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","meeting_minutes":0},{"key":"second_opinion_single","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

const _final = ['completed', 'cancelled', 'expired'];

/// `GET /urgent-advokat/requests/me` qatori (haqiqiy 21 belgili LGT raqami bilan).
Map<String, dynamic> _row(
  String id,
  String status, {
  String kind = 'video_consultation',
  String lawyer = '',
  Map<String, dynamic>? rating,
  Duration created = const Duration(minutes: -30),
  Map<String, dynamic> payload = const {},
  List<Map<String, dynamic>> group = const [],
}) => {
  'id': id,
  'work_id': 'LGT-20261121-${'${id.toUpperCase()}00000000'.substring(0, 8)}',
  'service_kind': kind,
  'status': status,
  'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
  if (lawyer.isNotEmpty) 'assigned_lawyer': {'id': 'u-adv', 'name': lawyer},
  if (group.isNotEmpty) 'group_lawyers': group,
  'rating': ?rating,
  'lifecycle': {
    'next_statuses': _final.contains(status) ? <String>[] : ['completed', 'cancelled'],
    'final_statuses': _final,
  },
  'created_at': _at(created),
  'payload': payload,
};

/// Shoshilinch: navbatchi advokat bilan audio qo'ng'iroq davom etmoqda (kirish mumkin).
final _live = _row(
  'live',
  'meeting_active',
  kind: UrgentKinds.express,
  lawyer: 'Dilshod Rahimov',
  payload: const {
    'secure_chat_room_id': 'room-live',
    'meeting_call_id': 'call-live',
    'call_status': 'active',
    'call_channel': 'audio',
    'immediate_call': true,
  },
);

/// YTH: bo'sh navbatchi advokat qidirilmoqda (3 daqiqadan beri).
final _searching = _row(
  'wait',
  'open_pool',
  kind: UrgentKinds.traffic,
  created: const Duration(minutes: -3),
  payload: const {'immediate_call': true, 'assignment_mode': 'direct_on_duty_call'},
);

/// Guruh ikkinchi fikr: uchrashuv 22 soatdan keyin.
final _group = _row(
  'group',
  'scheduled',
  kind: UrgentKinds.secondGroup,
  group: const [
    {'id': 'u-a', 'name': 'Malika Tursunova'},
    {'id': 'u-b', 'name': 'Jasur Karimov'},
    {'id': 'u-c', 'name': 'Nodira Saidova'},
  ],
  payload: {'channel': 'video', 'secure_chat_room_id': 'room-group', 'scheduled_at': _at(const Duration(hours: 22))},
);

/// Chat konsultatsiya: advokat oldi, xavfsiz chat ochiq.
final _claimed = _row(
  'chat',
  'claimed',
  kind: UrgentKinds.chat,
  lawyer: 'Jasur Karimov',
  payload: const {'channel': 'chat', 'secure_chat_room_id': 'room-chat'},
);

/// Yakunlangan, baholash oynasi ochiq (faol emas).
final _done = _row(
  'done',
  'completed',
  lawyer: 'Malika Tursunova',
  rating: {'available': true, 'submitted': false, 'deadline_at': _at(const Duration(minutes: 10))},
  payload: {'channel': 'video', 'completed_at': _at(const Duration(minutes: -5))},
);

/// Bekor qilingan.
final _cancelled = _row(
  'old',
  'cancelled',
  kind: UrgentKinds.chat,
  created: const Duration(days: -3),
  payload: {'cancel_reason': "Muammo hal bo'ldi", 'cancelled_at': _at(const Duration(days: -3, hours: 1))},
);

/// `/ws/users/me` o'rniga: test hodisalarni o'zi yuboradi.
class _Socket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();

  void emit(String event) => _events.add({'event': event});

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<Map<String, dynamic>> on(String prefix) => events.where((m) => str(m['event']).startsWith(prefix));
  @override
  Stream<void> get reconnected => const Stream.empty();
  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();
  @override
  bool get isOpen => true;
  @override
  void start() {}
  @override
  void stop() {}
  @override
  Future<void> reconnectNow() async {}
  @override
  Future<void> dispose() => _events.close();
}

/// Tarmoqqa chiqmaydigan API: katalog — [catalogJson] (yoki [catalogError]),
/// ro'yxat — [rows]; join-token — LiveKit ma'lumoti; qolgani 404.
class _Api implements UrgentApi {
  _Api(this.rows, {this.catalogJson = _catalogJson});

  List<Map<String, dynamic>> rows;
  String catalogJson;

  /// Katalog so'rovi shu xato bilan tugaydi (null — javob).
  Object? catalogError;

  /// Berilsa — katalog javobi shu tugaguncha kutadi.
  Completer<void>? catalogGate;

  /// Ro'yxat so'rovi shu xato bilan tugaydi.
  Object? mineError;
  int catalogCalls = 0;
  int mineCalls = 0;
  final joined = <(String, String)>[];

  @override
  Future<dynamic> catalog() async {
    catalogCalls++;
    final gate = catalogGate;
    if (gate != null) await gate.future;
    final error = catalogError;
    if (error != null) throw error;
    return jsonDecode(catalogJson);
  }

  @override
  Future<dynamic> mine() async {
    mineCalls++;
    final error = mineError;
    if (error != null) throw error;
    return {'items': rows};
  }

  @override
  Future<dynamic> joinToken(String roomId, String callId) async {
    joined.add((roomId, callId));
    return {'livekit_url': 'https://lk.example', 'livekit_token': 'tok', 'livekit_room': 'lk-room'};
  }

  @override
  Future<dynamic> request(String id) async => throw ApiError(404);
  @override
  Future<dynamic> cancel(String id, String reason) async => throw ApiError(404);
  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) async => throw ApiError(404);
  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) async => throw ApiError(404);
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-client', 'role': 'client', 'name': 'Aziz'}),
  );
}

/// Haqiqiy katalog va ro'yxat controller'lari (ombor va socket soxta).
List<Override> _overrides(_Api api, _Socket socket) => [
  sessionProvider.overrideWith(_Session.new),
  userSocketProvider.overrideWithValue(socket),
  urgentRepositoryProvider.overrideWithValue(UrgentRepository(api)),
  urgentLiveActivityProvider.overrideWith(FakeUrgentLive.new),
];

/// `app_router.dart` dagi kabi: `/c/urgent` boshqa sahifa ustida (AppBar'da
/// "orqaga"), ostida forma, ro'yxat va so'rov; chat va qo'ng'iroq — soxta sahifalar.
GoRouter _router() => GoRouter(
  initialLocation: Routes.urgent,
  routes: [
    GoRoute(
      path: '/c',
      builder: (_, _) => const Scaffold(body: Text('home')),
      routes: [
        GoRoute(
          path: 'urgent',
          builder: (_, _) => const UrgentScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, s) => Scaffold(body: Text('form:${s.uri.queryParameters['kind']}')),
            ),
            GoRoute(
              path: 'requests',
              builder: (_, _) => const Scaffold(body: Text('requests-page')),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, s) => Scaffold(body: Text('request:${s.pathParameters['id']}')),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: 'chats/:room',
          builder: (_, s) => Scaffold(body: Text('chat:${s.pathParameters['room']}')),
        ),
      ],
    ),
  ],
);

/// Bosh sahifani ilova temasi, tili va matn kattaligida ochadi.
Future<(GoRouter, AppLocalizations)> _pump(
  WidgetTester tester,
  _Api api, {
  _Socket? socket,
  double width = 393,
  double height = 2400,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool reduceMotion = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda sana ham shu yozuvda.
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: _overrides(api, socket ?? _Socket()),
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
          child: StubCallHost(router: router, child: child!),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  return (router, AppLocalizations.of(tester.element(find.byType(UrgentScreen))));
}

/// Daraxt yopiladi: jonli belgilar va soatlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Bo'linmas bo'shliq.
const _nb = '\u00A0';

/// Kartalar ekrandagi tartibda (qatorma-qator, chapdan o'ngga).
List<String> _tileOrder(WidgetTester tester) {
  final tiles = [
    for (final e in find.byType(UrgentServiceTile).evaluate())
      (
        (e.widget.key! as ValueKey<String>).value.replaceFirst('urgent-service-', ''),
        tester.getTopLeft(find.byWidget(e.widget)),
      ),
  ]..sort((a, b) => a.$2.dy != b.$2.dy ? a.$2.dy.compareTo(b.$2.dy) : a.$2.dx.compareTo(b.$2.dx));
  return [for (final t in tiles) t.$1];
}

/// Kartalar nechta ustunda.
int _columns(WidgetTester tester) =>
    {for (final e in find.byType(UrgentServiceTile).evaluate()) tester.getTopLeft(find.byWidget(e.widget)).dx.round()}
        .length;

/// Hech bir matn kesilmagan ("…" yo'q), so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Bosiladigan joylar ≥ 48 pt: AppBar tugmalari, "Barchasi", xizmat kartalari, to'liq enli tugmalar.
void _expectTargets(WidgetTester tester, AppLocalizations l, String where) {
  Size size(Finder f) => tester.getSize(f);
  // Tooltip faqat 40 pt ko'rinadigan doirani o'raydi — bosish joyi IconButton'ning o'zi (48 pt).
  final buttons = [
    find.descendant(of: find.byType(BackButton), matching: find.byType(IconButton)),
    find.ancestor(of: find.byTooltip(l.urgentMine), matching: find.byType(IconButton)),
  ];
  for (final f in buttons) {
    expect(f, findsOneWidget, reason: where);
    final s = size(f);
    expect(s.width, greaterThanOrEqualTo(48), reason: '$where: AppBar button');
    expect(s.height, greaterThanOrEqualTo(48), reason: '$where: AppBar button');
  }
  final seeAll = find.ancestor(of: find.text(l.urgentSeeAll), matching: find.byType(InkWell)).first;
  expect(size(seeAll).height, greaterThanOrEqualTo(48), reason: '$where: "See all"');
  expect(size(seeAll).width, greaterThanOrEqualTo(48), reason: '$where: "See all"');
  for (final e in find.byType(UrgentServiceTile).evaluate()) {
    final s = size(find.byWidget(e.widget));
    expect(s.height, greaterThanOrEqualTo(48), reason: '$where: service tile');
    expect(s.width, greaterThanOrEqualTo(48), reason: '$where: service tile');
  }
  for (final e in find.descendant(of: find.byType(WideButton), matching: find.byType(FilledButton)).evaluate()) {
    expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: button');
  }
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => UrgentCaseCard.debugClock = () => _now);
  tearDown(() => UrgentCaseCard.debugClock = null);

  testWidgets('AppBar, banner, the most important active request with one action, six services in order', (
    tester,
  ) async {
    final api = _Api([_searching, _cancelled, _claimed, _live, _done]);
    final (_, l) = await _pump(tester, api);

    // AppBar: nom va "Mening so'rovlarim" — faol so'rovlar soni (3), ko'k nishonda.
    expect(find.descendant(of: find.byType(AppBar), matching: find.text(l.urgentTitle)), findsOneWidget);
    expect(find.byTooltip(l.urgentMine), findsOneWidget);
    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.isLabelVisible, isTrue);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('3')), findsOneWidget);
    expect(badge.backgroundColor, Theme.of(tester.element(find.byType(UrgentScreen))).colorScheme.primary);

    // Banner: 24/7, sarlavha va izoh (oxirgi ikki so'z birga — yolg'iz so'z qolmaydi).
    expect(find.byType(UrgentBanner), findsOneWidget);
    expect(find.text(l.urgentLandingBadge), findsOneWidget);
    expect(find.text(l.urgentLandingBannerTitle), findsOneWidget);
    expect(find.text(UrgentServiceHead.keepTail(l.urgentLandingBannerText)), findsOneWidget);

    // Faol so'rovlar: sarlavha va son, bitta karta — jonli qo'ng'iroq (eng muhimi), bitta tugma.
    expect(find.text('${l.urgentActiveTitle}$_nb·${_nb}3'), findsOneWidget);
    expect(find.text(l.urgentSeeAll), findsOneWidget);
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    final card = tester.widget<UrgentCaseCard>(find.byType(UrgentCaseCard));
    expect(card.request.id, 'live');
    expect(card.inline, isTrue, reason: '"ISH #LGT-…" on one line, like the home card');
    final join = find.widgetWithText(WideButton, l.urgentJoinMeeting);
    expect(join, findsOneWidget);
    expect(tester.widget<WideButton>(join).icon, AppIcons.callFill, reason: 'express — an audio call');
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.text(l.urgentKindExpress), findsWidgets);

    // Xizmatlar: 6 ta alohida karta, egasi bergan tartibda, 2 ustunda, narxsiz.
    expect(find.text(l.urgentServicesTitle), findsOneWidget);
    expect(find.byType(UrgentServiceTile), findsNWidgets(6));
    expect(_tileOrder(tester), UrgentScreen.serviceOrder);
    expect(_columns(tester), 2);
    expect(find.textContaining("so'm"), findsNothing);
    // Kartalar bir xil balandlikda; eski bo'laklar yo'q.
    final heights = {
      for (final e in find.byType(UrgentServiceTile).evaluate()) tester.getSize(find.byWidget(e.widget)).height,
    };
    expect(heights, hasLength(1), reason: 'every tile is as tall as the others');
    expect(find.text(l.urgentDutyMark.toUpperCase()), findsNothing);
    expect(find.text(l.urgentHowTitle), findsNothing);
    await _close(tester);
  });

  testWidgets('a tile opens the form of exactly that service (no kind sheet); back returns here', (tester) async {
    final (router, l) = await _pump(tester, _Api([]));
    for (final kind in [UrgentKinds.secondGroup, UrgentKinds.express, UrgentKinds.chat]) {
      await tester.tap(find.byKey(UrgentServiceGrid.tileKey(kind)));
      await tester.pumpAndSettle();
      expect(find.text('form:$kind'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(UrgentScreen), findsOneWidget);
    }
    expect(find.text(l.urgentServicesTitle), findsOneWidget);
    await _close(tester);
  });

  testWidgets('"See all" and the AppBar button open "My requests"; the card opens its request', (tester) async {
    final (router, l) = await _pump(tester, _Api([_live, _searching]));
    await tester.tap(find.text(l.urgentSeeAll));
    await tester.pumpAndSettle();
    expect(find.text('requests-page'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(l.urgentMine));
    await tester.pumpAndSettle();
    expect(find.text('requests-page'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(UrgentCaseCard), matching: find.text(l.urgentKindExpress)));
    await tester.pumpAndSettle();
    expect(find.text('request:live'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('live call: "Join the meeting" gets a join token, opens the call, reloads the list after it', (
    tester,
  ) async {
    final api = _Api([_live]);
    final (router, l) = await _pump(tester, api);
    final before = api.mineCalls;
    await tester.tap(find.widgetWithText(WideButton, l.urgentJoinMeeting));
    await tester.pumpAndSettle();
    expect(api.joined, [('room-live', 'call-live')]);
    expect(find.text('call:${l.urgentKindExpress} · LGT-20261121-LIVE0000'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(api.mineCalls, greaterThan(before), reason: 'the record usually changes after a meeting');
    await _close(tester);
  });

  testWidgets('only a searching request: the approved live magnifier and the waiting time; no lawyer block', (
    tester,
  ) async {
    final (_, l) = await _pump(tester, _Api([_searching, _done]));
    expect(find.byType(UrgentSearchingBar), findsOneWidget);
    final badge = tester.widget<IconBadge>(find.byType(IconBadge));
    expect(badge.icon, AppIcons.duoSearch);
    expect(StateGlyphs.of(badge.icon).motion, StateMotion.search);
    expect(find.text(l.urgentHeadOpenPool), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    expect(find.text(l.ordersCaseAssigning), findsNothing, reason: 'the magnifier already says it');
    expect(find.byType(WideButton), findsNothing, reason: 'nothing to press while searching');
    expect(find.text('${l.urgentActiveTitle}$_nb·${_nb}1'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('scheduled group or a claimed chat: the meeting time, or "Open chat"', (tester) async {
    final (_, l) = await _pump(tester, _Api([_group]));
    expect(find.text(l.urgentHeadScheduled), findsOneWidget);
    expect(find.text(l.ordersDueHours(22)), findsOneWidget);
    expect(find.textContaining('Malika Tursunova'), findsOneWidget);
    expect(find.textContaining('+2'), findsOneWidget);
    expect(find.text(l.urgentCardLawyers), findsOneWidget);
    await _close(tester);

    final (_, l2) = await _pump(tester, _Api([_claimed]));
    await tester.tap(find.widgetWithText(WideButton, l2.urgentOpenChat));
    await tester.pumpAndSettle();
    expect(find.text('chat:room-chat'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('no active request: no section and no count — services right after the banner', (tester) async {
    final (_, l) = await _pump(tester, _Api([_cancelled, _done]));
    expect(find.byType(UrgentCaseCard), findsNothing);
    expect(find.textContaining(l.urgentActiveTitle), findsNothing);
    expect(find.text(l.urgentSeeAll), findsNothing);
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    expect(find.byTooltip(l.urgentMine), findsOneWidget, reason: 'the list is still one tap away');
    expect(find.byType(UrgentServiceTile), findsNWidgets(6));
    await _close(tester);
  });

  testWidgets('the catalog fails: AppBar, banner and the active request stay; "Retry" brings the services', (
    tester,
  ) async {
    final api = _Api([_live])..catalogError = ApiError(500);
    final (_, l) = await _pump(tester, api);
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.byTooltip(l.urgentMine), findsOneWidget);
    expect(find.byType(UrgentBanner), findsOneWidget);
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.urgentJoinMeeting), findsOneWidget);
    expect(find.byType(UrgentServiceTile), findsNothing);

    api.catalogError = null;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(UrgentServiceTile), findsNWidgets(6));
    await _close(tester);
  });

  testWidgets('an empty catalog: the bolt badge, a message and "Retry"', (tester) async {
    final api = _Api([], catalogJson: '{"services":[]}');
    final (_, l) = await _pump(tester, api);
    final empty = tester.widget<EmptyView>(find.byType(EmptyView));
    expect(empty.icon, AppIcons.duoBolt);
    expect(empty.message, l.urgentLandingNoServices);
    final calls = api.catalogCalls;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(api.catalogCalls, calls + 1);
    await _close(tester);
  });

  testWidgets('loading: tile skeletons under the banner, then the tiles', (tester) async {
    final api = _Api([])..catalogGate = Completer<void>();
    await _pump(tester, api, settle: false);
    expect(find.byType(UrgentServiceGridSkeleton), findsOneWidget);
    expect(find.byType(UrgentBanner), findsOneWidget);
    expect(find.byType(UrgentServiceTile), findsNothing);
    api.catalogGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(UrgentServiceGridSkeleton), findsNothing);
    expect(find.byType(UrgentServiceTile), findsNWidgets(6));
    await _close(tester);
  });

  testWidgets('pull to refresh: the catalog and the list reload; a failed refresh keeps the tiles with a snack', (
    tester,
  ) async {
    final api = _Api([_searching]);
    await _pump(tester, api, height: 1200);
    final (catalogs, lists) = (api.catalogCalls, api.mineCalls);
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 800), 1200);
    await tester.pumpAndSettle();
    expect(api.catalogCalls, catalogs + 1);
    expect(api.mineCalls, lists + 1);
    expect(find.byType(SnackBar), findsNothing);

    api.catalogError = ApiError(500);
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 800), 1200);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(UrgentServiceTile), findsNWidgets(6), reason: 'the tiles stay');
    expect(find.byType(ErrorView), findsNothing);
    await _close(tester);
  });

  testWidgets('socket: an urgent_advokat.* event quietly updates the card (searching → live call)', (tester) async {
    final api = _Api([_searching]);
    final socket = _Socket();
    final (_, l) = await _pump(tester, api, socket: socket);
    expect(find.byType(UrgentSearchingBar), findsOneWidget);

    api.rows = [_live];
    socket.emit('urgent_advokat.meeting_created');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentSearchingBar), findsNothing);
    expect(find.widgetWithText(WideButton, l.urgentJoinMeeting), findsOneWidget);
    await _close(tester);
  });

  testWidgets('"Reduce motion": everything is in place at once', (tester) async {
    final (_, l) = await _pump(tester, _Api([_live]), reduceMotion: true, settle: false);
    expect(find.byType(UrgentServiceTile), findsNWidgets(6));
    expect(find.widgetWithText(WideButton, l.urgentJoinMeeting), findsOneWidget);
    final fades = find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition));
    expect(fades, findsWidgets);
    for (final e in fades.evaluate()) {
      expect((e.widget as FadeTransition).opacity.value, 1, reason: 'no fade-in with reduced motion');
    }
    await _close(tester);
  });

  test('servicesOf: the owner\'s order; kinds missing from the catalog are skipped, a new kind comes last', () {
    final catalog = UrgentCatalog.fromJson({
      'services': [
        {'key': UrgentKinds.chat},
        {'key': 'new_kind'},
        {'key': UrgentKinds.video},
        {'key': UrgentKinds.express},
      ],
    });
    expect(
      [for (final s in UrgentScreen.servicesOf(catalog)) s.key],
      [UrgentKinds.express, UrgentKinds.video, UrgentKinds.chat, 'new_kind'],
    );
    final full = UrgentCatalog.fromJson(jsonDecode(_catalogJson));
    expect([for (final s in UrgentScreen.servicesOf(full)) s.key], UrgentScreen.serviceOrder);
  });

  test('topActive: a live call first, then searching, then the rest in list order; closed ones never', () {
    UrgentRequest r(Map<String, dynamic> m) => UrgentRequest.fromJson(m);
    expect(UrgentScreen.topActive([r(_claimed), r(_searching), r(_live)])?.id, 'live');
    expect(UrgentScreen.topActive([r(_claimed), r(_group), r(_searching)])?.id, 'wait');
    expect(UrgentScreen.topActive([r(_group), r(_claimed)])?.id, 'group');
    expect(UrgentScreen.topActive([r(_done), r(_cancelled)]), isNull);
    expect(UrgentScreen.topActive(const []), isNull);
  });

  group('layout', () {
    const widths = [320.0, 375.0, 393.0, 430.0];
    const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
    const scales = [1.0, 1.3, 2.0];
    for (final width in widths) {
      for (final lang in langs) {
        for (final scale in scales) {
          testWidgets('nothing cut, taps ≥ 48 pt ($width pt, $lang, text ×$scale)', (tester) async {
            final (_, l) = await _pump(
              tester,
              _Api([_live, _searching, _group, _done]),
              width: width,
              lang: lang,
              scale: scale,
              height: 2600 * scale + 600,
            );
            expect(find.byType(UrgentServiceTile), findsNWidgets(6), reason: 'every tile is built');
            expect(find.byType(UrgentCaseCard), findsOneWidget);
            // Oddiy matnda — doim 2 ustun (tasdiqlangan ko'rinish); 320 pt va ×2 da — 1 ustun (so'z sig'sin).
            if (scale == 1) expect(_columns(tester), 2, reason: 'two columns with normal text');
            if (scale == 2 && width == 320) expect(_columns(tester), 1, reason: 'one column for very large text');
            _expectWhole(tester, 'landing $width $lang ×$scale');
            _expectTargets(tester, l, 'landing $width $lang ×$scale');
            await _close(tester);
          });
        }
      }
    }

    testWidgets('other states: no active request, catalog error, loading (320 pt, every language, ×1 and ×2)', (
      tester,
    ) async {
      for (final lang in [...langs, 'uz_Latn']) {
        for (final scale in [1.0, 2.0]) {
          await _pump(tester, _Api([_done]), width: 320, lang: lang, scale: scale, height: 2600 * scale);
          _expectWhole(tester, 'no active $lang ×$scale');
          await _close(tester);

          await _pump(tester, _Api([_searching])..catalogError = ApiError(0), width: 320, lang: lang, scale: scale);
          expect(find.byType(ErrorView), findsOneWidget);
          _expectWhole(tester, 'error $lang ×$scale');
          await _close(tester);

          await _pump(
            tester,
            _Api([])..catalogGate = Completer<void>(),
            width: 320,
            lang: lang,
            scale: scale,
            settle: false,
          );
          expect(find.byType(UrgentServiceGridSkeleton), findsOneWidget);
          _expectWhole(tester, 'loading $lang ×$scale');
          await _close(tester);
        }
      }
    });

    testWidgets('dark theme: nothing cut (393 pt ×1, 320 pt ×2)', (tester) async {
      for (final (width, scale) in [(393.0, 1.0), (320.0, 2.0)]) {
        await _pump(
          tester,
          _Api([_live, _searching]),
          width: width,
          scale: scale,
          dark: true,
          height: 2600 * scale + 600,
        );
        expect(find.byType(UrgentServiceTile), findsNWidgets(6));
        _expectWhole(tester, 'dark $width ×$scale');
        await _close(tester);
      }
    });

    testWidgets('the banner glyph steps aside for large text so the title stays within three lines', (tester) async {
      await _pump(tester, _Api([]), width: 393);
      expect(find.descendant(of: find.byType(UrgentBanner), matching: find.byType(Image)), findsNWidgets(2));
      await _close(tester);
      await _pump(tester, _Api([]), width: 320, scale: 2, height: 3000);
      // Faqat xira TH qalqoni qoladi — matnga joy.
      expect(find.descendant(of: find.byType(UrgentBanner), matching: find.byType(Image)), findsOneWidget);
      _expectWhole(tester, 'banner 320 ×2');
      await _close(tester);
    });
  });
}
