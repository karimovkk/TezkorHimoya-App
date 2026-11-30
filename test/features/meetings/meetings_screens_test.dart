import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/call_history_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_join_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_new_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meetings_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_people_sheet.dart';

import 'meetings_fakes.dart';

/// «Uchrashuvlar», «Yangi uchrashuv», «Qo'ng'iroqlar tarixi» va taklif bo'yicha
/// qo'shilish — soxta repository va qo'ng'iroq bilan (tarmoqsiz, LiveKit'siz).

const _aziz = InviteCandidate(
  id: 'u-client',
  name: 'Aziz Karimov',
  maskedPhone: '+998 90 *** ** 67',
  role: InviteRole.client,
);
const _malika = InviteCandidate(id: 'u-yur', name: 'Malika Yusupova', role: InviteRole.yurist);

/// Tashqi advokat izohi (`meetingsOrderCallsHint`).
const _orderCallsHint = "Mijoz bilan qo'ng'iroqni buyurtma chatidan boshlang.";

/// Odam qidirish shu sessiyada allaqachon yopilgan.
class _ClosedSearch extends PeopleSearchClosed {
  @override
  bool build() => true;
}

class _App {
  _App(this.tester, this.repo, this.calls, this.router);

  final WidgetTester tester;
  final FakeMeetingsRepository repo;
  final FakeActiveCall calls;
  final GoRouter router;
}

Future<_App> _pump(
  WidgetTester tester, {
  FakeMeetingsRepository? repo,
  FakeActiveCall? calls,
  SessionController Function()? session,
  String initial = '/m',
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = const Size(393, 852) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final r = repo ?? FakeMeetingsRepository();
  final c = calls ?? FakeActiveCall();
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(path: '/m', builder: (_, _) => const MeetingsScreen()),
      GoRoute(path: '/new', builder: (_, _) => const MeetingNewScreen()),
      GoRoute(path: '/history', builder: (_, _) => const CallHistoryScreen()),
      GoRoute(
        path: '/join',
        builder: (_, s) =>
            MeetingJoinScreen(roomId: s.uri.queryParameters['room'] ?? '', callId: s.uri.queryParameters['call'] ?? ''),
      ),
      GoRoute(
        path: '/s/cabinet',
        builder: (_, _) => const Scaffold(body: Text('CABINET')),
      ),
      GoRoute(
        path: '/s/chats/:id',
        builder: (_, s) => Scaffold(body: Text('CHAT ${s.pathParameters['id']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      // Har chaqiruv — yangi konteyner (boshqa soxtalar bilan).
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        ...meetingsOverrides(repo: r, calls: c, session: session),
        ...extra,
      ],
      child: MaterialApp.router(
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
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return _App(tester, r, c, router);
}

void main() {
  group('Meetings screen', () {
    testWidgets('closed for an unverified seller — nothing is requested', (tester) async {
      final app = await _pump(tester, session: () => SignedInSeller(limited: true));
      expect(find.text('Uchrashuvlar hisobingiz tasdiqlangandan keyin ochiladi.'), findsOneWidget);
      expect(app.repo.listCalls, 0);
      expect(find.byTooltip('Qo\'ng\'iroqlar tarixi'), findsNothing);
    });

    testWidgets('an invite: Join → join-token as a participant → the call opens → the list refreshes', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [meeting('a', status: 'invited', caller: 'u-op', callerName: 'Operator Olim', people: 4)],
      );
      final app = await _pump(tester, repo: repo);
      expect(find.text('Ish bo\'yicha maslahat'), findsOneWidget);
      expect(find.text('Tashkilotchi: Operator Olim'), findsOneWidget);
      expect(find.text('4\u00A0ishtirokchi'), findsOneWidget, reason: 'the number stays with its word');
      expect(find.text('Faol'), findsWidgets);
      await tester.tap(find.widgetWithText(WideButton, 'Qo\'shilish'));
      await tester.pumpAndSettle();
      expect(app.repo.joins.single.isCaller, isFalse);
      expect(app.repo.joins.single.roomId, 'room-a');
      final session = app.calls.opened.single;
      expect(session.sessionId, 'call-a');
      expect(session.isCaller, isFalse);
      expect(session.autoEnd, isFalse);
      expect(app.repo.listCalls, 2, reason: 'after the call the list is read again');
    });

    testWidgets('my own meeting: Rejoin as the host (caller_user_id == me)', (tester) async {
      final app = await _pump(
        tester,
        repo: FakeMeetingsRepository(items: [meeting('a', status: 'joined')]),
      );
      expect(find.text('Siz tashkilotchisiz'), findsOneWidget);
      await tester.tap(find.widgetWithText(WideButton, 'Qayta kirish'));
      await tester.pumpAndSettle();
      expect(app.repo.joins.single.isCaller, isTrue);
      expect(app.calls.opened.single.isCaller, isTrue);
    });

    testWidgets('already in that call: «Back to call» shows the screen, no new join', (tester) async {
      final ongoing = OngoingCall(
        const CallSession(sessionId: 'call-a', url: 'wss://x', token: 't', room: 'r', callType: 'video'),
      );
      final app = await _pump(
        tester,
        repo: FakeMeetingsRepository(items: [meeting('a')]),
        calls: ongoing,
      );
      await tester.tap(find.widgetWithText(WideButton, 'Qo\'ng\'iroqqa qaytish'));
      await tester.pump();
      expect(ongoing.shown, 1);
      expect(app.repo.joins, isEmpty);
    });

    testWidgets('scheduled: "opens at", no button yet; can_start_now false: "can\'t join now"', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [
          meeting(
            's',
            callStatus: 'scheduled',
            caller: 'u-op',
            status: 'invited',
            startedAt: meetingsNow.add(const Duration(minutes: 40)),
          ),
          meeting(
            'c',
            callStatus: 'scheduled',
            caller: 'u-op',
            status: 'invited',
            startedAt: meetingsNow,
            canStartNow: false,
          ),
        ],
      );
      await _pump(tester, repo: repo);
      expect(
        tester.widget<CapsuleFilterBar<MeetingFilter?>>(find.byType(CapsuleFilterBar<MeetingFilter?>)).value,
        isNull,
        reason: '2026-11-24: opens on «Hammasi» — no auto-picked filter',
      );
      expect(find.text('Rejalashtirilgan\u00A0· 2'), findsOneWidget, reason: 'the scheduled group with its count');
      expect(find.textContaining('da ochiladi'), findsOneWidget);
      expect(find.text('40 daqiqadan keyin'), findsOneWidget);
      expect(find.text('Hozir qo\'shilib bo\'lmaydi'), findsOneWidget);
      expect(find.widgetWithText(WideButton, 'Qo\'shilish'), findsNothing, reason: 'the state bar says why');
    });

    testWidgets('declined and removed meetings are hidden; filters show counts; past is compact', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [
          meeting('a'),
          meeting('d', status: 'declined', caller: 'u-op'),
          meeting('p', callStatus: 'ended', duration: 754, endedAt: meetingsNow.subtract(const Duration(hours: 2))),
          meeting('x', callStatus: 'cancelled', caller: 'u-op', status: 'invited'),
          meeting('r', callStatus: 'ended', status: 'removed', caller: 'u-op'),
        ],
      );
      await _pump(tester, repo: repo);
      expect(find.byKey(const ValueKey('card-call-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('card-call-d')), findsNothing);
      // «Hammasi»: faol va o'tganlar birga (rad etilgani va chiqarilgani yo'q).
      expect(find.byKey(const ValueKey('past-call-p')), findsOneWidget);
      expect(
        tester
            .widget<CapsuleFilterBar<MeetingFilter?>>(find.byType(CapsuleFilterBar<MeetingFilter?>))
            .items
            .map((i) => i.count),
        [3, 1, 0, 2],
      );
      final past = find.descendant(of: find.byType(CapsuleFilterBar<MeetingFilter?>), matching: find.text('O\'tgan'));
      await tester.ensureVisible(past);
      await tester.pumpAndSettle();
      await tester.tap(past);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('card-call-a')), findsNothing);
      expect(find.byKey(const ValueKey('past-call-p')), findsOneWidget);
      expect(find.textContaining('Tugagan · 13\u00A0daq'), findsOneWidget, reason: 'web fmtDuration: minutes rounded');
      expect(find.byKey(const ValueKey('past-call-x')), findsOneWidget);
      expect(find.textContaining('Bekor qilingan'), findsOneWidget);
      expect(find.byKey(const ValueKey('past-call-r')), findsNothing);
      expect(find.widgetWithText(WideButton, 'Qo\'shilish'), findsNothing, reason: 'nothing to join in the past');
    });

    testWidgets('an empty filter is a glyph card, not a lone line', (tester) async {
      await _pump(tester, repo: FakeMeetingsRepository(items: [meeting('a')]));
      final scheduled = find.descendant(
        of: find.byType(CapsuleFilterBar<MeetingFilter?>),
        matching: find.text('Rejalashtirilgan'),
      );
      await tester.ensureVisible(scheduled);
      await tester.pumpAndSettle();
      await tester.tap(scheduled);
      await tester.pumpAndSettle();
      expect(find.text('Rejalashtirilgan uchrashuv yo\'q.'), findsOneWidget);
      expect(
        find.ancestor(of: find.text('Rejalashtirilgan uchrashuv yo\'q.'), matching: find.byType(AppCard)),
        findsOneWidget,
      );
      expect(find.byType(FilterSwitcher), findsOneWidget);
    });

    testWidgets('a live meeting I left: «Still going — rejoin?» on top', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [meeting('l', status: 'left', caller: 'u-op', title: 'Sud tayyorgarligi')],
      );
      final app = await _pump(tester, repo: repo);
      expect(find.text('Uchrashuv davom etmoqda. Qaytasizmi?'), findsOneWidget);
      await tester.tap(find.widgetWithText(WideButton, 'Qaytish'));
      await tester.pumpAndSettle();
      expect(app.calls.opened.single.sessionId, 'call-l');
    });

    testWidgets('empty, not available, error with retry', (tester) async {
      final repo = FakeMeetingsRepository();
      await _pump(tester, repo: repo);
      expect(find.text('Hali uchrashuv yo\'q'), findsOneWidget);
      expect(find.widgetWithText(WideButton, 'Yangi uchrashuv'), findsOneWidget);

      final missing = FakeMeetingsRepository()..listError = ApiError(404, message: 'Not Found');
      await _pump(tester, repo: missing);
      expect(find.text('Uchrashuvlar hozircha mavjud emas'), findsOneWidget);

      final failing = FakeMeetingsRepository()..listError = ApiError(500);
      await _pump(tester, repo: failing);
      expect(find.byType(ErrorView), findsOneWidget);
      failing
        ..listError = null
        ..items = [meeting('a')];
      await tester.tap(find.text('Qayta urinish'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('card-call-a')), findsOneWidget);
    });

    testWidgets('no hosting right: no «New meeting», the list still works', (tester) async {
      await _pump(
        tester,
        repo: FakeMeetingsRepository(
          items: [meeting('a', caller: 'u-op', status: 'invited')],
        ),
        session: () => SignedInSeller(permissions: const []),
      );
      expect(find.widgetWithText(WideButton, 'Yangi uchrashuv'), findsNothing);
      expect(find.widgetWithText(WideButton, 'Qo\'shilish'), findsOneWidget);
      // 2026-11-21 (MOBILE §6): tashqi advokat — "Yangi uchrashuv" o'rnida izoh.
      expect(find.text(_orderCallsHint), findsOneWidget);
    });

    testWidgets('external lawyer, nothing yet: the empty view carries the one-line hint, no button', (tester) async {
      await _pump(
        tester,
        repo: FakeMeetingsRepository(),
        session: () => SignedInSeller(permissions: const []),
      );
      expect(find.text('Hali uchrashuv yo\'q'), findsOneWidget);
      expect(find.text(_orderCallsHint), findsOneWidget);
      expect(find.widgetWithText(WideButton, 'Yangi uchrashuv'), findsNothing);
    });

    testWidgets('a host (meetings.manage) sees «New meeting» and no hint', (tester) async {
      await _pump(tester, repo: FakeMeetingsRepository(items: [meeting('a')]));
      expect(find.widgetWithText(WideButton, 'Yangi uchrashuv'), findsOneWidget);
      expect(find.text(_orderCallsHint), findsNothing);
    });

    testWidgets('history opens from the app bar', (tester) async {
      await _pump(tester, repo: FakeMeetingsRepository(items: [meeting('a')]));
      await tester.tap(find.byTooltip('Qo\'ng\'iroqlar tarixi'));
      await tester.pumpAndSettle();
      expect(find.byType(CallHistoryScreen), findsOneWidget);
    });
  });

  group('New meeting', () {
    List<Override> search() => [
      inviteSearchProvider.overrideWith((ref) => FakeInviteSearch(const [_aziz, _malika])),
    ];

    Future<void> pickAziz(WidgetTester tester) async {
      await tester.tap(find.text('Ishtirokchi qo\'shish'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Aziz');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aziz Karimov'));
      await tester.pump();
      await tester.tap(find.text('Tayyor · 1'));
      await tester.pumpAndSettle();
    }

    // 2026-11-21 (MOBILE §6): odam qidirish hisobga yopiq — qidiruv maydonisiz sabab.
    testWidgets('people search closed for the account: the reason, no search field; «Close» keeps the picks', (
      tester,
    ) async {
      await _pump(
        tester,
        initial: '/new',
        extra: [...search(), peopleSearchClosedProvider.overrideWith(_ClosedSearch.new)],
      );
      await tester.tap(find.text('Ishtirokchi qo\'shish'));
      await tester.pumpAndSettle();
      expect(find.text('Odam qidirish hisobingiz uchun yopiq.'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.byType(TextField)),
        findsNothing,
        reason: 'qidiruv maydoni yo\'q',
      );
      expect(find.text('Tayyor'), findsNothing);
      await tester.tap(find.widgetWithText(WideButton, 'Yopish'));
      await tester.pumpAndSettle();
      expect(find.text('Odam qidirish hisobingiz uchun yopiq.'), findsNothing);
      expect(find.text('Ishtirokchi qo\'shish'), findsOneWidget);
    });

    testWidgets('at least one participant', (tester) async {
      final app = await _pump(tester, initial: '/new', extra: search());
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pump();
      expect(find.text('Kamida 1 ta ishtirokchi tanlang.'), findsOneWidget);
      expect(app.repo.creates, isEmpty);
    });

    testWidgets('pick → auto title → start: the host call opens and the form closes', (tester) async {
      final app = await _pump(tester, extra: search());
      await tester.tap(find.widgetWithText(WideButton, 'Yangi uchrashuv'));
      await tester.pumpAndSettle();
      await pickAziz(tester);
      expect(find.text('Aziz Karimov'), findsOneWidget);
      expect(find.text('Yozilmasa: Aziz Karimov bilan video uchrashuv'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pumpAndSettle();
      expect(app.repo.creates.single.ids, ['u-client']);
      expect(app.repo.creates.single.title, 'Aziz Karimov bilan video uchrashuv');
      expect(app.repo.creates.single.me, meMeetings);
      expect(app.calls.opened.single.isCaller, isTrue);
      expect(find.byType(MeetingNewScreen), findsNothing);
      expect(find.byType(MeetingsScreen), findsOneWidget);
    });

    testWidgets('a typed title wins; removing the last person brings the rule back', (tester) async {
      final app = await _pump(tester, extra: search());
      await tester.tap(find.widgetWithText(WideButton, 'Yangi uchrashuv'));
      await tester.pumpAndSettle();
      await pickAziz(tester);
      await tester.enterText(find.byType(TextField).first, '  Shartnoma muhokamasi ');
      await tester.tap(find.byTooltip('Olib tashlash: Aziz Karimov'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pump();
      expect(find.text('Kamida 1 ta ishtirokchi tanlang.'), findsOneWidget);
      await pickAziz(tester);
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pumpAndSettle();
      expect(app.repo.creates.single.title, 'Shartnoma muhokamasi');
    });

    testWidgets('402 — a calm line above the button, no call to action', (tester) async {
      final repo = FakeMeetingsRepository()..createError = ApiError(402);
      final app = await _pump(tester, repo: repo, initial: '/new', extra: search());
      await pickAziz(tester);
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pumpAndSettle();
      expect(find.text('Bu imkoniyat hisobingizda hozircha yoqilmagan.'), findsOneWidget);
      expect(find.text('Tarifni tanlash'), findsNothing);
      expect(app.calls.opened, isEmpty);
    });

    testWidgets('403 — the form goes away (and «New meeting» with it); 405 — not switched on', (tester) async {
      final repo = FakeMeetingsRepository()..createError = ApiError(403);
      await _pump(tester, repo: repo, initial: '/new', extra: search());
      await pickAziz(tester);
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuv ochish uchun ruxsat yo\'q.'), findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(find.byType(MeetingNewScreen)));
      expect(container.read(meetingHostRefusedProvider), isTrue);

      final off = FakeMeetingsRepository()..createError = ApiError(405);
      await _pump(tester, repo: off, initial: '/new', extra: search());
      await pickAziz(tester);
      await tester.tap(find.byKey(const ValueKey('meeting-start')));
      await tester.pumpAndSettle();
      expect(find.text('Bu imkoniyat hali yoqilmagan.'), findsOneWidget);
      expect(
        tester.widget<FormSaveBar>(find.byKey(const ValueKey('meeting-start'))).onPressed,
        isNotNull,
        reason: 'can try again',
      );
    });
  });

  group('Call history', () {
    testWidgets('kinds, durations, day headers; an ended call opens its chat, a live one joins', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [
          meeting('o', callStatus: 'ended', duration: 125, title: 'Chiquvchi uchrashuv'),
          meeting('m', callStatus: 'ended', status: 'invited', caller: 'u-op', title: '', callerName: 'Olim Operator'),
          meeting('d', callStatus: 'ended', status: 'declined', caller: 'u-op', title: 'Rad etilgani'),
          meeting('g', status: 'invited', caller: 'u-op', title: 'Hozirgi'),
        ],
      );
      final app = await _pump(tester, repo: repo, initial: '/history');
      expect(find.text('Bugun'), findsOneWidget);
      expect(find.text('Chiquvchi · Video · 2\u00A0daq'), findsOneWidget);
      expect(find.text('Olim Operator'), findsOneWidget);
      expect(find.text('Javobsiz · Video'), findsOneWidget);
      expect(find.text('Rad etilgan · Video'), findsOneWidget);
      expect(find.text('Davom etmoqda · Video'), findsOneWidget);

      await tester.tap(find.text('Hozirgi'));
      await tester.pumpAndSettle();
      expect(app.calls.opened.single.sessionId, 'call-g');

      await tester.tap(find.text('Chiquvchi uchrashuv'));
      await tester.pumpAndSettle();
      expect(find.text('CHAT room-o'), findsOneWidget);
    });

    testWidgets('empty history', (tester) async {
      await _pump(tester, initial: '/history');
      expect(find.text('Qo\'ng\'iroqlar hali yo\'q'), findsOneWidget);
    });
  });

  group('Join by invite', () {
    testWidgets('joins with the invite\'s type and title, then the page closes', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [meeting('a', status: 'invited', caller: 'u-op', type: 'audio', title: 'Hujjat uchrashuvi')],
      );
      final app = await _pump(tester, repo: repo, initial: '/');
      app.router.push('/join?room=room-a&call=call-a');
      await tester.pumpAndSettle();
      expect(app.repo.joins.single.callType, 'audio');
      expect(app.repo.joins.single.title, 'Hujjat uchrashuvi');
      expect(app.repo.joins.single.isCaller, isFalse);
      expect(app.calls.opened.single.sessionId, 'call-a');
      expect(find.byType(MeetingJoinScreen), findsNothing);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('not a room member and not in the list: video, participant; no stack — home', (tester) async {
      final app = await _pump(tester, initial: '/join?room=room-z&call=call-z');
      await tester.pumpAndSettle();
      expect(app.repo.joins.single.callType, 'video');
      expect(app.calls.opened.single.roomId, 'room-z');
      expect(find.text('CABINET'), findsOneWidget);
    });

    testWidgets('an ended meeting says so and joins nothing', (tester) async {
      final repo = FakeMeetingsRepository(
        items: [meeting('e', callStatus: 'ended', status: 'invited', caller: 'u-op')],
      );
      final app = await _pump(tester, repo: repo, initial: '/join?room=room-e&call=call-e');
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuv tugagan'), findsOneWidget);
      expect(app.repo.joins, isEmpty);
    });

    testWidgets('403/404 — not found; other errors — retry', (tester) async {
      final repo = FakeMeetingsRepository()..joinError = ApiError(403);
      await _pump(tester, repo: repo, initial: '/join?room=room-a&call=call-a');
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuv topilmadi yoki sizga ochiq emas.'), findsOneWidget);
      expect(find.byType(EmptyView), findsOneWidget);

      final failing = FakeMeetingsRepository()..joinError = ApiError(500);
      final app = await _pump(tester, repo: failing, initial: '/join?room=room-a&call=call-a');
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsOneWidget);
      failing.joinError = null;
      await tester.tap(find.text('Qayta urinish'));
      await tester.pumpAndSettle();
      expect(app.calls.opened, hasLength(1));
    });
  });
}
