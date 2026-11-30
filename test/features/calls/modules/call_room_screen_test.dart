import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_chat_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_invite_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_more_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_people_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';

import '../call_fakes.dart' show FakeCallsRepository, FakeUserSocket;
import 'module_fakes.dart';

// Qo'ng'iroq ekranidagi modullar (haqiqiy `CallHost` va `CallScreen`):
// qolgan vaqt va pauza, 2 daqiqa ogohlantirishi, "Uchrashuv vaqti tugadi",
// "Yana" (pauza, uzaytirish, tugatish, o'zim chiqish), mijozga uzaytirish
// kartasi, ishtirokchilar (ovozsiz qilish, chiqarish), taklif (qisman xato),
// uchrashuv chati (o'qilmaganlar). Tarmoq — soxta ApiClient.

const _peer = CallPeer(identity: 'u-client', name: 'Aziz', speaking: false, micMuted: false);

class _Tones extends CallTones {
  _Tones() : super(enabled: false);

  final log = <String>[];

  @override
  Future<bool> tone(CallTone kind) async {
    log.add('tone:${kind.wire}');
    return true;
  }

  @override
  Future<bool> vibrate(CallVibration pattern) async {
    log.add('vibrate:${pattern.name}');
    return true;
  }
}

class _Call extends ScriptedCall {
  _Call(super.session, super.initial, this.log);

  final List<String> log;

  @override
  Future<void> hangUp() async {
    log.add('hangUp');
    await super.hangUp();
  }
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

class _Clock {
  _Clock(this.now);

  DateTime now;
}

class _Room {
  _Room(this.tester, this.container, this.api, this.data, this.tones, this.log, this.clock, this.session);

  final WidgetTester tester;
  final ProviderContainer container;
  final FakeCallApi api;
  final FakeDataChannel data;
  final _Tones tones;
  final List<String> log;
  final _Clock clock;
  final CallSession session;

  AppLocalizations get l => AppLocalizations.of(tester.element(find.byType(CallHost)));
  ScriptedCall get ctrl => container.read(callControllerProvider(session).notifier) as ScriptedCall;
  CallMetaController get meta => container.read(callMetaProvider(session).notifier);

  /// Soxta vaqt va taymerlar birga.
  Future<void> advance(Duration d) async {
    clock.now = clock.now.add(d);
    await tester.pump(d);
  }

  Future<void> settle([Duration d = const Duration(milliseconds: 500)]) async {
    await tester.pump();
    await tester.pump(d);
  }

  Future<void> tapText(String text) async {
    await tester.tap(find.text(text));
    await settle();
  }

  Future<void> openMore() async {
    await tester.tap(find.byType(CallMoreButton));
    await settle();
  }
}

Future<_Room> _open(
  WidgetTester tester, {
  CallInfo? info,
  CallViewState? state,
  String me = 'u-adv',
  String role = 'advokat',
  bool caller = true,
  List<InviteCandidate> candidates = const [],
  List<String> permissions = const ['meetings.manage'],
}) async {
  final api = FakeCallApi();
  final data = FakeDataChannel();
  final tones = _Tones();
  final log = <String>[];
  final clock = _Clock(DateTime(2026, 11, 23, 14));
  final session = moduleSession(caller: caller);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/s/chats/:id',
        builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/c/chats/:id',
        builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['id']}')),
      ),
    ],
  );
  final initial =
      state ??
      CallViewState(
        phase: CallPhase.live,
        micOn: true,
        canSwitchSpeaker: true,
        startedAt: DateTime.now().subtract(const Duration(minutes: 1)),
        peers: const [_peer],
      );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...moduleOverrides(
          api: api,
          data: data,
          info: info,
          me: me,
          role: role,
          now: () => clock.now,
          controller: (s) => _Call(s, initial, log),
          // Tashkilotchi advokat uchrashuvga odam qo'sha oladi (tashqi advokatda — yo'q, MOBILE §6).
          permissions: role == 'client' ? const [] : permissions,
        ),
        userSocketProvider.overrideWithValue(FakeUserSocket()),
        callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
        incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
        callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
        callTonesProvider.overrideWithValue(tones),
        inviteSearchProvider.overrideWith((ref) => FakeInviteSearch(candidates)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (_, child) => CallVideoScope(
          builder: (_, _) => const ColoredBox(color: AppColors.callShade),
          child: CallHost(navigatorKey: router.routerDelegate.navigatorKey, child: child!),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.text('home')), listen: false);
  unawaited(container.read(activeCallProvider.notifier).open(session));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return _Room(tester, container, api, data, tones, log, clock, session);
}

Color? _colorOf(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('a timed meeting: "Qoldi 10:00" instead of the elapsed time, ticking; a pause freezes it', (
    tester,
  ) async {
    final room = await _open(tester, info: callInfo(remaining: 600));
    await room.settle();
    expect(find.text('Qoldi 10:00'), findsOneWidget);
    await room.advance(const Duration(seconds: 1));
    expect(find.text('Qoldi 09:59'), findsOneWidget);
    room.meta.publish(callInfo(paused: true, pausedRemaining: 250));
    await room.settle();
    expect(find.text("To'xtatildi · 04:10"), findsOneWidget);
    await room.advance(const Duration(seconds: 3));
    expect(find.text("To'xtatildi · 04:10"), findsOneWidget, reason: 'frozen while paused');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two minutes left: the countdown turns red, one toast, the warning tone and a vibration', (tester) async {
    final room = await _open(tester, info: callInfo(remaining: 125));
    await room.settle();
    expect(find.text('Qoldi 02:05'), findsOneWidget);
    expect(_colorOf(tester, 'Qoldi 02:05'), isNot(AppColors.callMissed));
    await room.advance(const Duration(seconds: 5));
    await room.settle();
    expect(find.text(room.l.callRoomTimeWarningHost), findsOneWidget, reason: 'the host is told where to extend');
    expect(room.tones.log, ['tone:warning', 'vibrate:alert']);
    expect(_colorOf(tester, 'Qoldi 02:00'), AppColors.callMissed);
    await room.advance(const Duration(seconds: 30));
    expect(room.tones.log, hasLength(2), reason: 'once');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a client is warned without the extension hint', (tester) async {
    final room = await _open(
      tester,
      info: callInfo(remaining: 100, permissions: const {}),
      me: 'u-client',
      role: 'client',
      caller: false,
    );
    await room.settle();
    expect(find.text(room.l.callRoomTimeWarning), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the backend ends the meeting when the time is up: "Uchrashuv vaqti tugadi"', (tester) async {
    final room = await _open(tester, info: callInfo(remaining: 5));
    await room.settle();
    await room.advance(const Duration(seconds: 6));
    room.ctrl.emit(room.ctrl.state.copyWith(phase: CallPhase.ended, endReason: CallEndReason.remoteEnded));
    await tester.pump();
    expect(find.text(room.l.callRoomTimeUp), findsOneWidget);
    await room.settle(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"More" for the host: pause → POST …/pause, toast; the free +3 min; rows by permission', (tester) async {
    final room = await _open(tester, info: callInfo(remaining: 900));
    room.api.on('POST', '$callPath/pause', (_) => callJson(paused: true, pausedRemaining: 880));
    room.api.on('POST', '$callPath/free-extend', (_) => ApiError(409, message: 'faqat 1 marta'));
    await room.settle();
    await room.openMore();
    final l = room.l;
    for (final row in [
      l.callRoomPeopleCount(2),
      l.callRoomInvite,
      l.callRoomPause(5),
      l.callRoomFreeExtend(3),
      l.callRoomEndAll,
      l.callRoomLeave,
    ]) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
    await room.tapText(l.callRoomFreeExtend(3));
    expect(find.byType(CallMoreSheet), findsNothing);
    expect(find.text(l.callRoomFreeUsed), findsOneWidget);
    await room.openMore();
    expect(find.text(l.callRoomFreeExtend(3)), findsNothing, reason: '409 — gone');
    await room.tapText(l.callRoomPause(5));
    expect(room.api.routes.last, 'POST $callPath/pause');
    expect(find.byType(CallMoreSheet), findsNothing);
    expect(find.text(l.callRoomPausedToast), findsOneWidget);
    expect(find.text("To'xtatildi · 14:40"), findsOneWidget);
    await room.openMore();
    expect(find.text(l.callRoomResume), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a client in a 1:1 call sees only the participants in "More"', (tester) async {
    final room = await _open(
      tester,
      info: callInfo(permissions: const {}, participants: people.take(2).toList()),
      me: 'u-client',
      role: 'client',
      caller: false,
    );
    await room.settle();
    await room.openMore();
    final l = room.l;
    expect(find.text(l.callRoomPeopleCount(2)), findsOneWidget);
    for (final row in [l.callRoomInvite, l.callRoomPause(5), l.callRoomEndAll, l.callRoomLeave]) {
      expect(find.text(row), findsNothing, reason: row);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('participants: mute, then remove after the confirmation inside the sheet', (tester) async {
    final room = await _open(tester, info: callInfo());
    room.api.on('PATCH', '$callPath/participants/u-client', (_) => const {'ok': true});
    await room.settle();
    await room.openMore();
    await room.tapText(room.l.callRoomPeopleCount(2));
    expect(find.byType(CallPeopleSheet), findsOneWidget);
    expect(find.text(room.l.callRoomYouSuffix('Dilnoza Rahimova')), findsOneWidget);
    expect(find.text(room.l.callRoomStatusInvited), findsOneWidget);
    await tester.tap(find.text(room.l.callRoomMute).first);
    await room.settle();
    expect(room.api.sent.last.body, {'mic_enabled': false});
    await tester.tap(find.text(room.l.callRoomRemove).first);
    await room.settle();
    expect(find.text(room.l.callRoomRemoveTitle('Aziz Karimov')), findsOneWidget);
    await tester.tap(find.text(room.l.callRoomRemove).last);
    await room.settle();
    expect(room.api.sent.last.body, {'status': 'removed'});
    expect(find.text(room.l.callRoomRemoveTitle('Aziz Karimov')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('add people: search, pick two, one fails — "1 ta taklif yuborilmadi" and Retry', (tester) async {
    final room = await _open(
      tester,
      info: callInfo(),
      candidates: const [
        InviteCandidate(id: 'u-7', name: 'Nodira Saidova', role: InviteRole.advokat, publicId: '1007'),
        InviteCandidate(id: 'u-8', name: 'Nodir Aliyev', role: InviteRole.client, maskedPhone: '+998 90 *** ** 67'),
      ],
    );
    room.api.on('POST', '$callPath/participants', (body) {
      return (body! as Map)['user_id'] == 'u-8' ? ApiError(500) : const {'ok': true};
    });
    await room.settle();
    await room.openMore();
    await room.tapText(room.l.callRoomInvite);
    expect(find.byType(CallInviteSheet), findsOneWidget);
    expect(find.text(room.l.callRoomInviteStart), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nod');
    await room.settle();
    await room.tapText('Nodira Saidova');
    await room.tapText('Nodir Aliyev');
    expect(find.text(room.l.callRoomInviteSendN(2)), findsOneWidget);
    await room.tapText(room.l.callRoomInviteSendN(2));
    expect(find.text(room.l.callRoomInviteFailed), findsOneWidget);
    room.api.on('POST', '$callPath/participants', (_) => const {'ok': true});
    await room.tapText(room.l.commonRetry);
    expect(find.byType(CallInviteSheet), findsNothing);
    expect(find.text(room.l.callRoomInviteSent), findsOneWidget);
    expect([for (final s in room.api.sent) (s.body! as Map)['user_id']], ['u-7', 'u-8', 'u-8']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('meeting chat: unread on the Chat button, read when opened, contacts are not sent', (tester) async {
    final room = await _open(tester, info: callInfo());
    await room.settle();
    room.data.receive('u-client', {'t': 'chat', 'text': 'Salom', 'at': 1});
    room.data.receive('u-client', {'t': 'chat', 'text': 'Eshityapsizmi?', 'at': 2});
    await room.settle();
    expect(find.text('2'), findsOneWidget, reason: 'the unread badge');
    await tester.tap(find.byTooltip(room.l.callsChat));
    await room.settle();
    expect(find.byType(CallChatSheet), findsOneWidget);
    expect(find.text('Eshityapsizmi?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Mening raqamim 90 123 45 67');
    await room.settle();
    expect(find.text(room.l.callRoomChatContacts), findsOneWidget);
    await tester.enterText(find.byType(TextField), "Hujjatni ko'rdim");
    await room.settle();
    await tester.tap(find.byTooltip(room.l.commonSend));
    await room.settle();
    expect(room.data.sentMessages.single['text'], "Hujjatni ko'rdim");
    expect(find.text("Hujjatni ko'rdim"), findsOneWidget);
    Navigator.of(tester.element(find.byType(CallChatSheet))).pop();
    await room.settle();
    expect(find.text('2'), findsNothing, reason: 'read');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Leave the meeting" (caller of a 3-person meeting): the screen closes without ending it', (
    tester,
  ) async {
    final room = await _open(tester, info: callInfo());
    await room.settle();
    await room.openMore();
    await room.tapText(room.l.callRoomLeave);
    await room.settle();
    expect(room.log, isEmpty, reason: 'no hangUp — the controller sends only "leave" when it closes');
    expect(room.container.read(activeCallProvider), isNull);
    expect(find.byType(CallScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"End for everyone" (the caller) hangs up', (tester) async {
    final room = await _open(tester, info: callInfo());
    await room.settle();
    await room.openMore();
    await room.tapText(room.l.callRoomEndAll);
    expect(room.log, ['hangUp']);
    await room.settle(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
  });
}
