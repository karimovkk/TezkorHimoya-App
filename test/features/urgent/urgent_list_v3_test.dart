import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/my_urgent_requests_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_active_footer.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_compact_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_searching_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'urgent_live_fakes.dart';
import 'urgent_request_fixtures.dart' show StubCallHost;

// "Mening so'rovlarim" — v3 (2026-11-21, egasi tasdiqlagan
// `build/previews/urgent_v3/list*.png`): faol so'rov kartasining BITTA pastki
// joyi Tezkor advokat bosh sahifasidagi faol so'rov bilan umumiy
// (`UrgentActiveFooter`): jonli qo'ng'iroqda "Uchrashuvga kirish", advokat
// qidirilayotganda — egasi tasdiqlagan 48 pt jonli lupa va kutish vaqti,
// belgilangan uchrashuvda — vaqt va qancha qolgani, advokat olgan chatda —
// "Chatni ochish". Qolgan ro'yxat qoidalari — `urgent_screens_test.dart`.

final _now = DateTime.utc(2026, 11, 21, 12);

String _at(Duration d) => _now.add(d).toIso8601String();

const _final = ['completed', 'cancelled', 'expired'];

Map<String, dynamic> _row(
  String id,
  String status, {
  String kind = UrgentKinds.video,
  String lawyer = '',
  Duration created = const Duration(minutes: -30),
  Map<String, dynamic> payload = const {},
}) => {
  'id': id,
  'work_id': 'LGT-20261121-${'${id.toUpperCase()}00000000'.substring(0, 8)}',
  'service_kind': kind,
  'status': status,
  'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
  if (lawyer.isNotEmpty) 'assigned_lawyer': {'id': 'u-adv', 'name': lawyer},
  'lifecycle': {
    'next_statuses': _final.contains(status) ? <String>[] : ['completed', 'cancelled'],
    'final_statuses': _final,
  },
  'created_at': _at(created),
  'payload': payload,
};

/// Shoshilinch — audio qo'ng'iroq davom etmoqda.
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
  },
);

/// YTH — advokat qidirilmoqda (3 daqiqadan beri).
final _searching = _row(
  'wait',
  'open_pool',
  kind: UrgentKinds.traffic,
  created: const Duration(minutes: -3),
  payload: const {'immediate_call': true},
);

/// Uchrashuv 22 soatdan keyin.
final _scheduled = _row(
  'sched',
  'scheduled',
  kind: UrgentKinds.secondSingle,
  lawyer: 'Malika Tursunova',
  payload: {'channel': 'video', 'secure_chat_room_id': 'room-sched', 'scheduled_at': _at(const Duration(hours: 22))},
);

/// Uchrashuv 45 daqiqadan keyin.
final _soon = _row(
  'soon',
  'scheduled',
  lawyer: 'Malika Tursunova',
  payload: {'scheduled_at': _at(const Duration(minutes: 45))},
);

/// Belgilangan vaqt o'tib ketgan (backend hali holatni o'zgartirmagan).
final _late = _row(
  'late',
  'scheduled',
  lawyer: 'Malika Tursunova',
  payload: {'scheduled_at': _at(const Duration(minutes: -10))},
);

/// Advokat olgan chat konsultatsiya — xavfsiz chat ochiq.
final _claimed = _row(
  'chat',
  'claimed',
  kind: UrgentKinds.chat,
  lawyer: 'Jasur Karimov',
  payload: const {'channel': 'chat', 'secure_chat_room_id': 'room-chat'},
);

/// Jarayonda, xonasiz — pastki joy yo'q.
final _bare = _row('bare', 'in_progress', lawyer: 'Jasur Karimov');

/// Yakunlangan (faol emas).
final _done = _row('done', 'completed', lawyer: 'Malika Tursunova');

class _Socket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  @override
  Stream<Map<String, dynamic>> get events => const Stream.empty();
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
  Future<void> dispose() async {}
}

/// Tarmoqqa chiqmaydigan API: ro'yxat — [rows]; join-token — LiveKit ma'lumoti; qolgani 404.
class _Api implements UrgentApi {
  _Api(this.rows);

  final List<Map<String, dynamic>> rows;
  final joined = <(String, String)>[];

  @override
  Future<dynamic> mine() async => {'items': rows};
  @override
  Future<dynamic> joinToken(String roomId, String callId) async {
    joined.add((roomId, callId));
    return {'livekit_url': 'https://lk.example', 'livekit_token': 'tok', 'livekit_room': 'lk-room'};
  }

  @override
  Future<dynamic> catalog() async => throw ApiError(404);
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

/// `app_router.dart` dagi kabi: ro'yxat Tezkor advokat bosh sahifasi ostida; so'rov, chat va qo'ng'iroq — soxta.
GoRouter _router() => GoRouter(
  initialLocation: Routes.urgentRequests,
  routes: [
    GoRoute(
      path: '/c',
      builder: (_, _) => const Scaffold(body: Text('home')),
      routes: [
        GoRoute(
          path: 'urgent',
          builder: (_, _) => const Scaffold(body: Text('landing')),
          routes: [
            GoRoute(
              path: 'requests',
              builder: (_, _) => const MyUrgentRequestsScreen(),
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

Future<(GoRouter, AppLocalizations, _Api)> _pump(
  WidgetTester tester,
  List<Map<String, dynamic>> rows, {
  double width = 393,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width * 3, 3000 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final api = _Api(rows);
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(_Session.new),
        userSocketProvider.overrideWithValue(_Socket()),
        urgentRepositoryProvider.overrideWithValue(UrgentRepository(api)),
        urgentLiveActivityProvider.overrideWith(FakeUrgentLive.new),
      ],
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: StubCallHost(router: router, child: child!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (router, AppLocalizations.of(tester.element(find.byType(MyUrgentRequestsScreen))), api);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// So'rov kartasi ichidagi vidjetlar.
Finder _inCard(String id, Finder matching) => find.descendant(of: find.byKey(ValueKey(id)), matching: matching);

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => UrgentCaseCard.debugClock = () => _now);
  tearDown(() => UrgentCaseCard.debugClock = null);

  testWidgets('every active card has the landing\'s one footer: join, magnifier, meeting time, chat or nothing', (
    tester,
  ) async {
    final (router, l, api) = await _pump(tester, [_bare, _claimed, _scheduled, _searching, _live, _done]);
    expect(find.byType(UrgentCaseCard), findsNWidgets(5));
    expect(find.byType(UrgentCompactCard), findsOneWidget);
    expect(find.byType(UrgentActiveFooter), findsNWidgets(4), reason: 'the in-progress card without a chat has none');

    final join = _inCard('live', find.byType(WideButton));
    expect(tester.widget<WideButton>(join).label, l.urgentJoinMeeting);
    expect(tester.widget<WideButton>(join).icon, AppIcons.callFill);
    expect(_inCard('wait', find.byType(UrgentSearchingBar)), findsOneWidget);
    // Qidirilayotgan va belgilangan — so'rov sahifasidagi holat qatorining o'zi (izohsiz).
    for (final id in ['wait', 'sched']) {
      expect(tester.widget<UrgentStatusHead>(_inCard(id, find.byType(UrgentStatusHead))).brief, isTrue, reason: id);
    }
    expect(find.text(l.urgentReqV3SearchingCall), findsNothing, reason: 'no explanation on a list card');
    final meeting = tester.widget<StateBar>(_inCard('sched', find.byType(StateBar)));
    expect(meeting.title, l.urgentHeadScheduled);
    expect(meeting.text, formatDateTime(_now.add(const Duration(hours: 22))));
    expect(meeting.time, l.ordersDueHours(22));
    expect(tester.widget<WideButton>(_inCard('chat', find.byType(WideButton))).label, l.urgentOpenChat);
    expect(_inCard('bare', find.byType(UrgentActiveFooter)), findsNothing);

    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(api.joined, [('room-live', 'call-live')]);
    expect(find.text('call:${l.urgentKindExpress} · LGT-20261121-LIVE0000'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(_inCard('chat', find.byType(WideButton)));
    await tester.pumpAndSettle();
    expect(find.text('chat:room-chat'), findsOneWidget);
    await _close(tester);
  });

  testWidgets(
    'searching: the approved 48 pt live magnifier, the waiting time beside the title — under it when narrow',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final (_, l, _) = await _pump(tester, [_searching]);
      final badge = find.descendant(of: find.byType(UrgentSearchingBar), matching: find.byType(IconBadge));
      expect(tester.widget<IconBadge>(badge).icon, AppIcons.duoSearch);
      expect(tester.getSize(badge), const Size.square(UrgentSearchingBar.badge));
      // So'rov sahifasidagi qator bilan bir o'lchamda: StateBar glifi joyida (34 pt), cheti hoshiyaga chiqadi.
      final slot = find.ancestor(of: badge, matching: find.byType(OverflowBox));
      expect(tester.getSize(slot), const Size.square(UrgentSearchingBar.glyph));
      final title = tester.getRect(find.text(l.urgentHeadOpenPool));
      final time = tester.getRect(find.text('03:00'));
      expect(time.left, greaterThan(title.right), reason: 'the time is on the right');
      expect((time.center.dy - title.center.dy).abs(), lessThan(6), reason: 'on the same line');
      // Ekran o'quvchi: holat va kutish vaqti bitta yozuv.
      expect(
        find.bySemanticsLabel(RegExp('${l.urgentHeadOpenPool}.*${l.urgentReqWaitTime} 03:00', dotAll: true)),
        findsOneWidget,
      );
      await _close(tester);

      // Juda tor joy va katta matn: vaqt nom ostiga tushadi (hech narsa kesilmaydi).
      await _pump(tester, [_searching], width: 320, scale: 2);
      final title2 = tester.getRect(find.text(l.urgentHeadOpenPool));
      final time2 = tester.getRect(find.text('03:00'));
      expect(time2.top, greaterThanOrEqualTo(title2.bottom - 1), reason: 'the time moves under the title');
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await _close(tester);
    },
  );

  testWidgets('meeting time: minutes tick when it is close; nothing is counted once the time has passed', (
    tester,
  ) async {
    final (_, l, _) = await _pump(tester, [_soon, _late]);
    StateBar bar(String id) => tester.widget<StateBar>(_inCard(id, find.byType(StateBar)));
    expect(bar('soon').time, l.ordersDueMinutes(45));
    expect(bar('late').time, '', reason: 'the time has passed — just the date');

    UrgentCaseCard.debugClock = () => _now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(bar('soon').time, l.ordersDueMinutes(44));
    await _close(tester);
  });

  test('kindOf: one footer per state — the same on the landing and in the list', () {
    UrgentFooterKind kind(Map<String, dynamic> m) => UrgentActiveFooter.kindOf(UrgentRequest.fromJson(m));
    expect(kind(_live), UrgentFooterKind.join);
    expect(kind(_searching), UrgentFooterKind.searching);
    expect(kind(_scheduled), UrgentFooterKind.scheduled);
    expect(kind(_claimed), UrgentFooterKind.chat);
    expect(kind(_bare), UrgentFooterKind.none);
    // Vaqtsiz belgilangan uchrashuv, xona bor — chat; qo'ng'iroq tugagan uchrashuv — chat.
    expect(kind(_row('x', 'scheduled', payload: const {'secure_chat_room_id': 'r'})), UrgentFooterKind.chat);
    final ended = _row(
      'e',
      'meeting_active',
      payload: const {'secure_chat_room_id': 'r', 'meeting_call_id': 'c', 'call_status': 'ended'},
    );
    expect(kind(ended), UrgentFooterKind.chat);
    expect(UrgentActiveFooter.of(UrgentRequest.fromJson(_bare)), isNull);
  });
}
