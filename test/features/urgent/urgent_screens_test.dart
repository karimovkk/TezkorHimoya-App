import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_catalog_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/my_urgent_requests_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_compact_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_filter_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_skeleton.dart';

import 'urgent_live_fakes.dart';
import 'urgent_request_fixtures.dart' show StubCallHost;

// "Mening so'rovlarim" (2026-11-21, v3 — Buyurtmalar bilan bir oila): kapsula
// filtr (standart "Hammasi"), faol so'rovlar — ish kartasi va bitta pastki joy
// (`UrgentActiveFooter`: uchrashuvga kirish, qidirayotgan lupa va kutish vaqti,
// uchrashuv vaqti, chat), yopilganlari — ixcham karta (baholash oynasi bilan);
// tartib: jonli qo'ng'iroq → baholash → faol → yopilgan. v3 qo'shimchalari —
// `urgent_list_v3_test.dart`; Tezkor advokat bosh sahifasi
// (`urgent_landing_test.dart`) va so'rov sahifasi — o'z test fayllarida.

final _now = DateTime.utc(2026, 11, 20, 12);

String _at(Duration d) => _now.add(d).toIso8601String();

const _catalogJson = '''
{"title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","meeting_minutes":30,"variant":"ordinary"},{"key":"express_video_consultation","meeting_minutes":30,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","meeting_minutes":30,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","meeting_minutes":0},{"key":"second_opinion_single","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

const _final = ['completed', 'cancelled', 'expired'];

/// Ro'yxat yozuvi (`GET /urgent-advokat/requests/me` qatori).
Map<String, dynamic> _row(
  String id,
  String status, {
  String kind = 'video_consultation',
  String lawyer = '',
  String client = 'u-client',
  Map<String, dynamic>? rating,
  Duration created = const Duration(minutes: -30),
  Map<String, dynamic> payload = const {},
}) => {
  'id': id,
  'work_id': 'LGT-20261120-${id.toUpperCase().replaceAll('-', '')}',
  'service_kind': kind,
  'status': status,
  'client': {'id': client, 'name': 'Aziz'},
  if (lawyer.isNotEmpty) 'assigned_lawyer': {'id': 'u-adv', 'name': lawyer},
  'rating': ?rating,
  'lifecycle': {
    'next_statuses': _final.contains(status) ? <String>[] : ['completed', 'cancelled'],
    'final_statuses': _final,
  },
  'created_at': _at(created),
  'payload': payload,
};

String _num(String id) => '#LGT-20261120-${id.toUpperCase().replaceAll('-', '')}';

/// Holat va sana orasida: nuqta oldingi so'zga bo'linmas bo'shliq bilan yopishadi
/// (`UrgentCompactCard`: qator nuqta bilan boshlanmaydi).
const _sep = '\u00A0\u00B7 ';

/// Jonli video uchrashuv (kirish mumkin).
final _live = _row(
  'live',
  'meeting_active',
  lawyer: 'Dilshod Rahimov',
  payload: const {'secure_chat_room_id': 'room-live', 'meeting_call_id': 'call-live', 'call_channel': 'video'},
);

/// Shoshilinch YTH: bo'sh navbatchi advokat qidirilmoqda (3 daqiqadan beri).
final _searching = _row(
  'wait',
  'open_pool',
  kind: 'traffic_accident_consultation',
  created: const Duration(minutes: -3),
  payload: const {'immediate_call': true, 'assignment_mode': 'direct_on_duty_call'},
);

/// Guruh ikkinchi fikr: uchrashuv belgilangan.
final _scheduled = _row(
  'group',
  'scheduled',
  kind: 'second_opinion_group',
  payload: {'channel': 'video', 'secure_chat_room_id': 'room-group', 'scheduled_at': _at(const Duration(hours: 27))},
);

/// Advokat olgan chat konsultatsiya: xavfsiz chat ochiq.
final _claimed = _row(
  'chat',
  'claimed',
  kind: 'chat_consultation',
  lawyer: 'Jasur Karimov',
  payload: const {'channel': 'chat', 'secure_chat_room_id': 'room-chat'},
);

/// Yakunlangan, baholash oynasidan 10 daqiqa qolgan.
final _rate = _row(
  'done',
  'completed',
  lawyer: 'Malika Tursunova',
  rating: {'available': true, 'submitted': false, 'deadline_at': _at(const Duration(minutes: 10))},
  payload: {'channel': 'video', 'completed_at': _at(const Duration(minutes: -5))},
);

/// Bekor qilingan chat konsultatsiya.
final _cancelled = _row(
  'old',
  'cancelled',
  kind: 'chat_consultation',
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

/// Tarmoqqa chiqmaydigan API: ro'yxat — [rows]; qolgani 404.
class _Api implements UrgentApi {
  _Api(this.rows);

  List<Map<String, dynamic>> rows;
  int mineCalls = 0;

  /// Ro'yxat so'rovi xato bilan tugasin (status).
  int? failMine;
  final joined = <(String, String)>[];

  @override
  Future<dynamic> mine() async {
    mineCalls++;
    final status = failMine;
    if (status != null) throw ApiError(status);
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
  Future<dynamic> catalog() async => throw ApiError(404);
  @override
  Future<dynamic> cancel(String id, String reason) async => throw ApiError(404);
  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) async => throw ApiError(404);
  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) async => throw ApiError(404);
}

class _Catalog extends UrgentCatalogController {
  @override
  Future<UrgentCatalog> build() async => UrgentCatalog.fromJson(jsonDecode(_catalogJson));
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-client', 'role': 'client', 'name': 'Aziz'}),
  );
}

/// Ro'yxatning haqiqiy controller'i (socket va ombor soxta).
List<Override> _overrides(_Api api, _Socket socket) => [
  urgentCatalogProvider.overrideWith(_Catalog.new),
  sessionProvider.overrideWith(_Session.new),
  userSocketProvider.overrideWithValue(socket),
  urgentRepositoryProvider.overrideWithValue(UrgentRepository(api)),
  urgentLiveActivityProvider.overrideWith(FakeUrgentLive.new),
];

/// `app_router.dart` dagi kabi: `/c/urgent` qobiqdan tashqarida, profil
/// "Mening so'rovlarim" ni `push` bilan ochadi. So'rov, chat va qo'ng'iroq —
/// o'rniga oddiy sahifalar.
GoRouter _router() => GoRouter(
  initialLocation: Routes.clientProfile,
  routes: [
    GoRoute(
      path: Routes.clientProfile,
      builder: (_, _) => const Scaffold(body: Text('profile')),
    ),
    GoRoute(
      path: Routes.urgent,
      builder: (_, _) => const UrgentScreen(),
      routes: [
        GoRoute(
          path: 'requests',
          builder: (_, _) => const MyUrgentRequestsScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Scaffold(body: Text('request ${s.pathParameters['id']}')),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '${Routes.clientChats}/:room',
      builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['room']}')),
    ),
  ],
);

/// Profil → "Mening so'rovlarim" (`push`). Baland ekran — hamma karta quriladi.
/// [settle] = false — ro'yxat hali yuklanayotgan bo'lishi mumkin (skelet
/// to'lqini to'xtamaydi): faqat bir necha kadr.
Future<(GoRouter, AppLocalizations)> _openMine(
  WidgetTester tester,
  _Api api,
  _Socket socket, {
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: _overrides(api, socket),
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        // Qo'ng'iroq — `openCall` (GoRouter yo'li emas): soxta sahifa.
        builder: (_, child) => StubCallHost(
          router: router,
          page: (c, _) => Scaffold(body: Text('call ${c.callType} ${c.title}')),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  unawaited(router.push(Routes.urgentRequests));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  return (router, AppLocalizations.of(tester.element(find.byType(MyUrgentRequestsScreen))));
}

/// Daraxt yopiladi: jonli belgilar va sanoqlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

double _top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

/// Filtr kapsulasi (nomi bo'yicha).
Finder _pill(String label) => find.descendant(of: find.byType(UrgentFilterBar), matching: find.text(label));

/// Kapsuladagi son.
String _count(WidgetTester tester, String label) {
  final pill = find.ancestor(of: _pill(label), matching: find.byType(Row)).first;
  final texts = tester.widgetList<Text>(find.descendant(of: pill, matching: find.byType(Text))).map((t) => t.data);
  return texts.last!;
}

void main() {
  setUp(() => UrgentCaseCard.debugClock = () => _now);
  tearDown(() => UrgentCaseCard.debugClock = null);

  testWidgets('no requests: the live "empty" badge and a hint; no button, no "+", no filter', (tester) async {
    final (_, l) = await _openMine(tester, _Api([]), _Socket());
    expect(find.byType(UrgentFilterBar), findsNothing);
    expect(tester.widget<EmptyView>(find.byType(EmptyView)).icon, AppIcons.duoEmpty);
    expect(find.text(l.urgentMineEmpty), findsOneWidget);
    expect(find.text(l.urgentMineEmptyText), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byIcon(AppIcons.add), findsNothing);
    await _close(tester);
  });

  testWidgets('"All" by default with counts; live call → rating window → active → closed', (tester) async {
    // Backend tartibi aralash: bekor qilingan, qidirilmoqda, baholash, jonli, belgilangan, chat.
    final api = _Api([_cancelled, _searching, _rate, _live, _scheduled, _claimed]);
    final (_, l) = await _openMine(tester, api, _Socket());
    final bar = tester.widget<UrgentFilterBar>(find.byType(UrgentFilterBar));
    expect(bar.value, UrgentFilter.all);
    expect(_count(tester, l.urgentFilterAll), '6');
    expect(_count(tester, l.urgentFilterActive), '4');
    expect(_count(tester, l.urgentFilterDone), '2');

    // Faollar — ish kartasi, yopilganlar — ixcham karta.
    expect(find.byType(UrgentCaseCard), findsNWidgets(4));
    expect(find.byType(UrgentCompactCard), findsNWidgets(2));
    final order = [
      for (final id in ['live', 'done', 'wait', 'group', 'chat', 'old']) _top(tester, _num(id)),
    ];
    expect(order, orderedEquals([...order]..sort()), reason: 'live → rating → active (backend order) → closed');
    // Qadam nomlari — qisqa (ilova), Live Activity'niki emas.
    expect(find.text(l.urgentTrackLawyer), findsWidgets);
    expect(find.text(l.urgentStepAccepted), findsNothing);
    await _close(tester);
  });

  testWidgets('filters: "Active" — case cards only, "Completed" — compact cards; an empty tab says so', (tester) async {
    final (_, l) = await _openMine(tester, _Api([_cancelled, _searching, _rate]), _Socket());
    await tester.tap(_pill(l.urgentFilterActive));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    expect(find.byType(UrgentCompactCard), findsNothing);
    expect(find.text(_num('wait')), findsOneWidget);

    await tester.ensureVisible(_pill(l.urgentFilterDone));
    await tester.pumpAndSettle();
    await tester.tap(_pill(l.urgentFilterDone));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCaseCard), findsNothing);
    expect(find.byType(UrgentCompactCard), findsNWidgets(2));
    // Baholash oynasi ochiq — yopilganlar ichida birinchi.
    expect(_top(tester, _num('done')), lessThan(_top(tester, _num('old'))));

    await tester.ensureVisible(_pill(l.urgentFilterAll));
    await tester.pumpAndSettle();
    await tester.tap(_pill(l.urgentFilterAll));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    expect(find.byType(UrgentCompactCard), findsNWidgets(2));
    await _close(tester);

    // Faqat yopilganlar: "Faol" bo'sh — o'sha "bo'sh" belgi va izoh.
    final (_, l2) = await _openMine(tester, _Api([_cancelled]), _Socket());
    await tester.ensureVisible(_pill(l2.urgentFilterActive));
    await tester.pumpAndSettle();
    await tester.tap(_pill(l2.urgentFilterActive));
    await tester.pumpAndSettle();
    expect(find.text(l2.urgentListEmptyTab), findsOneWidget);
    expect(tester.widget<EmptyView>(find.byType(EmptyView)).icon, AppIcons.duoEmpty);
    expect(find.byType(UrgentFilterBar), findsOneWidget, reason: 'the filter stays to switch back');
    await _close(tester);
  });

  testWidgets('live call: "Join the meeting" gets a join token, opens the call, reloads the list after it', (
    tester,
  ) async {
    final api = _Api([_live]);
    final (router, l) = await _openMine(tester, api, _Socket());
    final join = find.widgetWithText(WideButton, l.urgentJoinMeeting);
    expect(join, findsOneWidget);
    expect(tester.widget<WideButton>(join).icon, AppIcons.videoFill);
    final before = api.mineCalls;

    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(api.joined, [('room-live', 'call-live')]);
    expect(find.text('call video ${l.urgentKindVideo} · LGT-20261120-LIVE'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(api.mineCalls, greaterThan(before), reason: 'the record usually changes after a meeting');
    await _close(tester);
  });

  testWidgets('searching: the approved live magnifier and a waiting time that ticks every second', (tester) async {
    final (_, l) = await _openMine(tester, _Api([_searching]), _Socket());
    final badge = tester.widget<IconBadge>(find.byType(IconBadge));
    expect(badge.icon, AppIcons.duoSearch);
    expect(StateGlyphs.of(badge.icon).motion, StateMotion.search);
    expect(find.text(l.urgentHeadOpenPool), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    // Kartada advokat bloki yo'q ("Tayinlanmoqda" lupa bilan takror bo'lardi), qadam — 1.
    expect(find.text(l.ordersCaseAssigning), findsNothing);
    expect(tester.widget<CaseStepTrack>(find.byType(CaseStepTrack)).step, 1);
    expect(find.byType(WideButton), findsNothing, reason: 'nothing to press while searching');

    UrgentCaseCard.debugClock = () => _now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('03:01'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('scheduled: the meeting time; claimed: "Open chat" opens the secure chat; no room — no button', (
    tester,
  ) async {
    final claimedNoRoom = _row('bare', 'in_progress', lawyer: 'Jasur Karimov');
    final (_, l) = await _openMine(tester, _Api([_scheduled, _claimed, claimedNoRoom]), _Socket());
    final bar = tester.widget<StateBar>(find.byType(StateBar));
    expect(bar.title, l.urgentHeadScheduled);
    expect(bar.text, formatDateTime(_now.add(const Duration(hours: 27))));
    // Bitta pastki joy: belgilangan uchrashuvda — vaqt; xonasiz ishda — hech narsa; chat faqat bittasida.
    expect(find.widgetWithText(WideButton, l.urgentOpenChat), findsOneWidget);

    await tester.tap(find.widgetWithText(WideButton, l.urgentOpenChat));
    await tester.pumpAndSettle();
    expect(find.text('chat room-chat'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('rating window: "Rate · 10:00 left" ticks and opens the request; gone when the window closes', (
    tester,
  ) async {
    final (_, l) = await _openMine(tester, _Api([_rate]), _Socket());
    expect(find.text(l.urgentListRate('10:00')), findsOneWidget);
    final node = tester.widget<CaseStepNode>(find.byType(CaseStepNode));
    expect(node.state, CaseNodeState.current);
    expect(node.ring, closeTo(10 / 15, 1e-6));

    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(l.urgentListRate('09:00')), findsOneWidget);

    await tester.tap(find.text(l.urgentListRate('09:00')));
    await tester.pumpAndSettle();
    expect(find.text('request done'), findsOneWidget);
    await _close(tester);

    // Oyna yopildi: tugma yo'q, doira — o'tilgan, sanoq to'xtaydi.
    UrgentCaseCard.debugClock = () => _now;
    await _openMine(tester, _Api([_rate]), _Socket());
    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 11));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(WideButton), findsNothing);
    expect(tester.widget<CaseStepNode>(find.byType(CaseStepNode)).state, CaseNodeState.passed);
    expect(find.text('${l.urgentListDone}$_sep${formatDate(_now.add(const Duration(minutes: -5)))}'), findsOneWidget);
    await _close(tester);
  });

  testWidgets("someone else's rating window: no button, sorted with the closed ones", (tester) async {
    final foreign = _row(
      'other',
      'completed',
      client: 'u-other',
      rating: {'available': true, 'submitted': false, 'deadline_at': _at(const Duration(minutes: 10))},
    );
    final (_, l) = await _openMine(tester, _Api([foreign, _searching]), _Socket());
    expect(find.byType(WideButton), findsNothing);
    expect(find.text(l.urgentListRate('10:00')), findsNothing);
    expect(_top(tester, _num('wait')), lessThan(_top(tester, _num('other'))));
    await _close(tester);
  });

  testWidgets('closed: rated — a gold star and the value; cancelled and expired with their own dates', (tester) async {
    final rated = _row(
      'rated',
      'completed',
      rating: {'available': false, 'submitted': true, 'value': 4},
      payload: {'completed_at': _at(const Duration(days: -2))},
    );
    final expired = _row(
      'gone',
      'expired',
      payload: {
        'status_history': [
          {'to': 'open_pool', 'changed_at': _at(const Duration(days: -5))},
          {'to': 'expired', 'changed_at': _at(const Duration(days: -4))},
        ],
      },
    );
    final (_, l) = await _openMine(tester, _Api([rated, _cancelled, expired]), _Socket());
    expect(find.text('${l.urgentListRated}$_sep${formatDate(_now.add(const Duration(days: -2)))}'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    final star = tester.widget<Icon>(find.byIcon(AppIcons.starFill));
    expect(star.color, AppColors.rating(Theme.of(tester.element(find.byType(MyUrgentRequestsScreen))).colorScheme));
    expect(
      find.text('${l.urgentListCancelled}$_sep${formatDate(_now.add(const Duration(days: -3, hours: 1)))}'),
      findsOneWidget,
    );
    expect(find.text('${l.urgentListExpired}$_sep${formatDate(_now.add(const Duration(days: -4)))}'), findsOneWidget);
    // Yakunlangan — to'q doira; bekor qilingan — kulrang "×"; muddati o'tgan — kulrang soat
    // (so'rov sahifasi boshidagi belgi bilan bir xil).
    final nodes = tester.widgetList<CaseStepNode>(find.byType(CaseStepNode)).toList();
    expect([for (final n in nodes) n.closed], [false, true, false]);
    expect(nodes.last.image, UrgentGlyphs.expired);
    expect(nodes.last.state, CaseNodeState.later);
    expect(find.byType(WideButton), findsNothing);
    await _close(tester);
  });

  test('ordered(): live call, rating window (own only), active, closed; backend order inside each group', () {
    final rows = [
      for (final m in [_cancelled, _claimed, _rate, _searching, _live, _scheduled]) UrgentRequest.fromJson(m),
    ];
    final ids = [for (final r in MyUrgentRequestsScreen.ordered(rows, now: _now, me: 'u-client')) r.id];
    expect(ids, ['live', 'done', 'chat', 'wait', 'group', 'old']);
    // Boshqa mijozning baholash oynasi — yopilganlar qatorida.
    final foreign = [for (final r in MyUrgentRequestsScreen.ordered(rows, now: _now, me: 'u-x')) r.id];
    expect(foreign, ['live', 'chat', 'wait', 'group', 'old', 'done']);
    // Oyna yopilgan — yopilganlar qatorida (kelgan tartibda).
    final later = [
      for (final r in MyUrgentRequestsScreen.ordered(rows, now: _now.add(const Duration(hours: 1)), me: 'u-client'))
        r.id,
    ];
    expect(later, ['live', 'chat', 'wait', 'group', 'old', 'done']);
    expect(MyUrgentRequestsScreen.canRateFor(UrgentRequest.fromJson(_rate), 'u-client'), isTrue);
    expect(MyUrgentRequestsScreen.canRateFor(UrgentRequest.fromJson({'id': 'x'}), 'u-client'), isTrue);
  });

  test('closedAt: own field, then the status history, then updated_at', () {
    expect(UrgentCompactCard.closedAt(UrgentRequest.fromJson(_rate)), _now.add(const Duration(minutes: -5)));
    expect(
      UrgentCompactCard.closedAt(UrgentRequest.fromJson(_cancelled)),
      _now.add(const Duration(days: -3, hours: 1)),
    );
    final history = UrgentRequest.fromJson(
      _row(
        'h',
        'cancelled',
        payload: {
          'status_history': [
            {'to': 'cancelled', 'changed_at': _at(const Duration(hours: -2))},
          ],
        },
      ),
    );
    expect(UrgentCompactCard.closedAt(history), _now.add(const Duration(hours: -2)));
    final updated = UrgentRequest.fromJson({..._row('u', 'expired'), 'updated_at': _at(const Duration(hours: -1))});
    expect(UrgentCompactCard.closedAt(updated), _now.add(const Duration(hours: -1)));
    expect(UrgentCompactCard.closedAt(UrgentRequest.fromJson(_row('n', 'expired'))), isNull);
  });

  testWidgets('loading: the list skeleton; an error offers "Retry" which loads the list', (tester) async {
    final api = _Api([_searching])..failMine = 500;
    final gate = Completer<void>();
    final slow = _SlowApi(api, gate.future);
    final (_, l) = await _openMine(tester, slow, _Socket(), settle: false);
    // Birinchi so'rov kutilmoqda — skelet.
    expect(find.byType(UrgentSkeleton), findsOneWidget);
    expect(tester.widget<UrgentSkeleton>(find.byType(UrgentSkeleton)).kind, UrgentSkeletonKind.list);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);

    api.failMine = null;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    await _close(tester);
  });

  testWidgets('pull to refresh: a failed refresh keeps the list and shows a short message', (tester) async {
    final api = _Api([_searching, _cancelled]);
    await _openMine(tester, api, _Socket());
    api.failMine = 500;
    final calls = api.mineCalls;
    // Baland ekran: yangilash uchun ko'rinish balandligining ~1/4 qismidan ko'proq tortiladi.
    await tester.fling(find.byType(Scrollable).last, const Offset(0, 1200), 1200);
    await tester.pumpAndSettle();
    expect(api.mineCalls, calls + 1);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(UrgentCaseCard), findsOneWidget);
    expect(find.byType(UrgentCompactCard), findsOneWidget);
    await _close(tester);
  });

  testWidgets('socket: an urgent_advokat.* event quietly reloads the list (searching → claimed)', (tester) async {
    final api = _Api([_searching]);
    final socket = _Socket();
    final (_, l) = await _openMine(tester, api, socket);
    expect(find.text(l.urgentHeadOpenPool), findsOneWidget);

    api.rows = [
      _row(
        'wait',
        'claimed',
        kind: 'traffic_accident_consultation',
        lawyer: 'Dilshod Rahimov',
        payload: const {'secure_chat_room_id': 'room-wait'},
      ),
    ];
    socket.emit('urgent_advokat.claimed');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(l.urgentHeadOpenPool), findsNothing);
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.widgetWithText(WideButton, l.urgentOpenChat), findsOneWidget);
    await _close(tester);
  });

  group('UrgentSkeleton', () {
    Future<void> pump(WidgetTester tester, UrgentSkeletonKind kind, {double width = 320, double scale = 1}) async {
      tester.view.physicalSize = Size(width * 3, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(body: UrgentSkeleton(kind: kind)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('page, request and list shapes build without overflow (320 and 430 pt)', (tester) async {
      for (final width in [320.0, 430.0]) {
        for (final kind in UrgentSkeletonKind.values) {
          await pump(tester, kind, width: width);
          expect(tester.takeException(), isNull, reason: '$kind $width');
        }
      }
      // Ish kartasi shakli sahifa va ro'yxatda bir xil (joylar sakramaydi).
      await pump(tester, UrgentSkeletonKind.list);
      expect(find.byType(UrgentCardSkeleton), findsNWidgets(2));
      await pump(tester, UrgentSkeletonKind.request);
      expect(find.byType(UrgentCardSkeleton), findsOneWidget);
      await _close(tester);
    });
  });
}

/// Birinchi `mine()` [gate] ochilguncha kutadi (skelet ko'rinsin).
class _SlowApi extends _Api {
  _SlowApi(this.inner, this.gate) : super(const []);

  final _Api inner;
  final Future<void> gate;
  var _first = true;

  @override
  Future<dynamic> mine() async {
    if (_first) {
      _first = false;
      await gate;
    }
    return inner.mine();
  }
}
