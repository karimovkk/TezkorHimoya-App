import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';

import 'module_fakes.dart';

// Tashkilotchi amallari (web `CallRoom.tsx`): ruxsatlar jadvali, pauza va
// uzaytirish so'rovlari (yo'l va tana), 403/404/405/409 da tugma yo'qolishi,
// ovozsiz qilish, chiqarish, qisman taklif xatosi. Haqiqiy
// `CallActionsRepository` — soxta ApiClient bilan (production'ga so'rov yo'q).

/// Kirgan foydalanuvchi ruxsatlari bilan: tashkilotchi advokat — `meetings.manage`
/// (call-markaz yoki xodim kabi); tashqi (marketplace) advokatda — yo'q
/// (2026-11-21, MOBILE §6).
class _SignedIn extends SessionController {
  _SignedIn(this.id, this.role, this.permissions, {this.roles = const []});

  final String id;
  final String role;
  final List<String> permissions;
  final List<String> roles;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': id,
      'role': role,
      'roles': roles,
      'name': id == 'u-adv' ? 'Dilnoza Rahimova' : 'Aziz Karimov',
      'permissions': permissions,
    }),
  );
}

void main() {
  late FakeCallApi api;
  late FakeDataChannel data;
  final session = moduleSession();

  ProviderContainer start({
    CallInfo? info,
    String me = 'u-adv',
    String role = 'advokat',
    List<String> permissions = const ['meetings.manage'],
    List<String> roles = const [],
  }) {
    api = FakeCallApi();
    data = FakeDataChannel();
    final c = ProviderContainer(
      overrides: [
        // Modul soxtalari, sessiya — ruxsatlari bilan (o'zimizniki).
        for (final o in moduleOverrides(api: api, data: data, info: info, me: me, role: role))
          if (o.origin != sessionProvider) o,
        sessionProvider.overrideWith(() => _SignedIn(me, role, permissions, roles: roles)),
      ],
    );
    addTearDown(c.dispose);
    // Modullar tirik tursin (ekrandagidek).
    c.listen(callHostViewProvider(session), (_, _) {});
    return c;
  }

  CallHostView view(ProviderContainer c) => c.read(callHostViewProvider(session));
  CallHostToolsController tools(ProviderContainer c) => c.read(callHostToolsProvider(session).notifier);

  group('permissions table', () {
    test('the advocate host of a timed meeting gets every tool', () {
      final c = start(info: callInfo());
      final v = view(c);
      expect(v.loaded, isTrue);
      expect(v.caller, isTrue);
      expect(v.approver, isTrue);
      expect([v.canInvite, v.canMute, v.canKick, v.canEnd], everyElement(isTrue));
      expect(v.showPause, isTrue);
      expect(v.canExtend, isTrue);
      expect(v.freeOffered, isTrue);
      expect(v.freeMinutes, 3);
      expect(v.multiParty, isTrue);
      expect(v.none, isFalse);
    });

    // 2026-11-21 (MOBILE §6): tashqi advokat faqat buyurtma mijozi bilan
    // gaplasha oladi — mijoz allaqachon qo'ng'iroqda, "Odam qo'shish" yo'q.
    test('an external (marketplace) lawyer without meetings.manage: no invite even if the server says can_invite', () {
      final c = start(info: callInfo(), permissions: const []);
      final v = view(c);
      expect(v.canInvite, isFalse);
      expect([v.canMute, v.canKick, v.canEnd], everyElement(isTrue), reason: 'the rest follows the server');
      expect(v.none, isFalse);
      final yurist = start(info: callInfo(), role: 'yurist', permissions: const []);
      expect(view(yurist).canInvite, isFalse);
      // Call-markaz advokati — ruxsatsiz ham taklif qila oladi.
      final staff = start(info: callInfo(), permissions: const [], roles: const ['call_center_lawyer']);
      expect(view(staff).canInvite, isTrue);
      // Mijozga baribir yo'q (server bermaydi), qoida unga tegmaydi.
      final client = start(info: callInfo(), me: 'u-client', role: 'client', permissions: const []);
      expect(view(client).canInvite, isTrue, reason: 'the client rule is the server\'s, not this one');
    });

    test('a client gets nothing — even if the backend handed out can_end by mistake', () {
      final plain = start(
        info: callInfo(permissions: const {}),
        me: 'u-client',
        role: 'client',
      );
      expect(view(plain).none, isTrue);
      expect(view(plain).showPause, isFalse);
      expect(view(plain).approver, isFalse);
      final odd = start(
        info: callInfo(permissions: const {'can_end': true}),
        me: 'u-client',
        role: 'client',
      );
      expect(view(odd).canEnd, isTrue);
      expect(view(odd).showPause, isFalse, reason: 'pausing is for advocates, lawyers and staff');
    });

    test('no time limit: no extension, but the pause stays (urgent meetings)', () {
      final c = start(info: callInfo(max: 0, remaining: 0));
      expect(view(c).canExtend, isFalse);
      expect(view(c).freeOffered, isFalse);
      expect(view(c).showPause, isTrue);
    });

    test('not read yet (or not a room member): nothing but the caller flag', () {
      final c = start();
      expect(view(c).loaded, isFalse);
      expect(view(c).none, isTrue);
      expect(view(c).caller, isTrue);
    });
  });

  group('pause', () {
    test('Pause: POST …/pause {minutes: 5, reason: ""}; the answer is applied; Resume: POST …/resume {}', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/pause', (_) => callJson(paused: true, pausedRemaining: 540));
      api.on('POST', '$callPath/resume', (_) => callJson(remaining: 540));
      expect(await tools(c).togglePause(), CallHostResult.done);
      expect(api.sent.single.body, {'minutes': 5, 'reason': ''});
      expect(c.read(callMetaProvider(session))!.limits.paused, isTrue);
      expect(view(c).paused, isTrue);
      expect(await tools(c).togglePause(), CallHostResult.done);
      expect(api.routes.last, 'POST $callPath/resume');
      expect(api.sent.last.body, isEmpty);
      expect(view(c).paused, isFalse);
    });

    for (final status in [403, 404, 405]) {
      test('$status: the Pause button goes away', () async {
        final c = start(info: callInfo());
        api.on('POST', '$callPath/pause', (_) => ApiError(status, message: 'Not Found'));
        expect(await tools(c).togglePause(), CallHostResult.gone);
        expect(view(c).showPause, isFalse);
        expect(view(c).canEnd, isTrue, reason: 'only the pause goes');
      });
    }

    test('any other error keeps the button and offers a retry', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/pause', (_) => ApiError(500));
      expect(await tools(c).togglePause(), CallHostResult.failed);
      expect(view(c).showPause, isTrue);
      expect(c.read(callHostToolsProvider(session)).errorOf(CallHostAction.pause), isA<ApiError>());
      tools(c).clearError();
      expect(c.read(callHostToolsProvider(session)).failed, isNull);
    });

    test('a second tap while the first is running is ignored', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/pause', (_) => callJson(paused: true, pausedRemaining: 500));
      api.gate = Completer<void>();
      final first = tools(c).togglePause();
      await pumpEventQueue();
      expect(c.read(callHostToolsProvider(session)).isBusy(CallHostAction.pause), isTrue);
      expect(await tools(c).togglePause(), CallHostResult.busy);
      api.gate!.complete();
      expect(await first, CallHostResult.done);
      expect(api.sent, hasLength(1));
    });
  });

  group('extensions', () {
    test('free: POST …/free-extend {minutes: free_extension_max_minutes}', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/free-extend', (_) => callJson(remaining: 780, freeUsed: true, freeAvailable: false));
      expect(await tools(c).extendFree(), CallHostResult.done);
      expect(api.sent.single.body, {'minutes': 3});
      expect(view(c).freeOffered, isFalse, reason: 'used once');
    });

    test('free: 409 — already used, the button goes; a network error keeps it', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/free-extend', (_) => ApiError.network());
      expect(await tools(c).extendFree(), CallHostResult.failed);
      expect(view(c).freeOffered, isTrue);
      api.on('POST', '$callPath/free-extend', (_) => ApiError(409, message: 'faqat 1 marta'));
      expect(await tools(c).extendFree(), CallHostResult.spent);
      expect(view(c).freeOffered, isFalse);
    });

    test('free: 403 — not this account\'s meeting: pause, extensions and "end for all" go', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/free-extend', (_) => ApiError(403));
      expect(await tools(c).extendFree(), CallHostResult.gone);
      expect(view(c).canEnd, isFalse);
      expect(view(c).showPause, isFalse);
      expect(view(c).canExtend, isFalse);
      expect(view(c).canInvite, isTrue, reason: 'other permissions stay');
    });

    test('404/405 — that route is missing, only that button goes', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/free-extend', (_) => ApiError(405));
      expect(await tools(c).extendFree(), CallHostResult.gone);
      expect(view(c).freeOffered, isFalse);
      expect(view(c).canEnd, isTrue);
    });
  });

  group('participants', () {
    test('mute / unmute: PATCH …/participants/{user} {mic_enabled}; 403 — the button goes', () async {
      final c = start(info: callInfo());
      api.on('PATCH', '$callPath/participants/u-client', (_) => const {'ok': true});
      expect(await tools(c).setMic('u-client', enabled: false), CallHostResult.done);
      expect(api.sent.single.body, {'mic_enabled': false});
      expect(await tools(c).setMic('u-client', enabled: true), CallHostResult.done);
      expect(api.sent.last.body, {'mic_enabled': true});
      api.on('PATCH', '$callPath/participants/u-client', (_) => ApiError(403));
      expect(await tools(c).setMic('u-client', enabled: false), CallHostResult.gone);
      expect(view(c).canMute, isFalse);
      expect(view(c).canKick, isTrue);
    });

    test('remove: hidden at once, PATCH {status: removed}; 403 brings the row back and drops Remove', () async {
      final c = start(info: callInfo());
      api.on('PATCH', '$callPath/participants/u-3', (_) => const {'ok': true});
      api.gate = Completer<void>();
      final done = tools(c).remove('u-3');
      await pumpEventQueue();
      expect(c.read(callHostToolsProvider(session)).removed, contains('u-3'));
      expect(c.read(callHostToolsProvider(session)).busyPeople, contains('u-3'));
      api.gate!.complete();
      api.gate = null;
      expect(await done, CallHostResult.done);
      expect(api.sent.single.body, {'status': 'removed'});
      expect(c.read(callHostToolsProvider(session)).busyPeople, isEmpty);

      api.on('PATCH', '$callPath/participants/u-client', (_) => ApiError(403));
      expect(await tools(c).remove('u-client'), CallHostResult.gone);
      expect(c.read(callHostToolsProvider(session)).removed, isNot(contains('u-client')));
      expect(view(c).canKick, isFalse);
    });

    test('invite: one by one; a partial failure keeps the failed ones', () async {
      final c = start(info: callInfo());
      final bodies = <Object?>[];
      api.on('POST', '$callPath/participants', (body) {
        bodies.add(body);
        return (body! as Map)['user_id'] == 'u-9' ? ApiError(500) : const {'ok': true};
      });
      final out = await tools(c).invite(['u-7', 'u-9', 'u-8', 'u-7']);
      expect(out.result, CallHostResult.failed);
      expect(out.failed, ['u-9']);
      expect(bodies, [
        {'user_id': 'u-7', 'role': 'participant'},
        {'user_id': 'u-9', 'role': 'participant'},
        {'user_id': 'u-8', 'role': 'participant'},
      ]);
      api.on('POST', '$callPath/participants', (_) => const {'ok': true});
      final retry = await tools(c).invite(out.failed);
      expect(retry.result, CallHostResult.done);
      expect(retry.failed, isEmpty);
    });

    test('invite: 403 — inviting is not this account\'s: the button goes, the rest is not sent', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/participants', (_) => ApiError(403));
      final out = await tools(c).invite(['u-7', 'u-8']);
      expect(out.result, CallHostResult.gone);
      expect(out.failed, ['u-7', 'u-8']);
      expect(api.sent, hasLength(1));
      expect(view(c).canInvite, isFalse);
    });

    test('end for everyone (a host who is not the caller): POST …/end', () async {
      final c = start(info: callInfo());
      api.on('POST', '$callPath/end', (_) => const {'ok': true});
      expect(await tools(c).endMeeting(), CallHostResult.done);
      expect(api.sent.single.body, isEmpty);
    });
  });
}
