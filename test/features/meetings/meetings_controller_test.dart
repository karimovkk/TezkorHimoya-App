import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';

import 'meetings_fakes.dart';

/// [meetingsProvider] yangilanishi (web `MeetingLauncher`): `call.*`
/// hodisasidan 400 ms keyin (birlashtirib), qayta ulanganda va
/// rejalashtirilgan boshlanishdan 1,5 s keyin. Davriy so'rash yo'q.
void main() {
  ({ProviderContainer c, FakeMeetingsRepository repo, MeetingsSocket socket, DateTime Function() clock}) rig(
    FakeAsync async, {
    FakeMeetingsRepository? repo,
  }) {
    final r = repo ?? FakeMeetingsRepository(items: [meeting('a')]);
    final socket = MeetingsSocket();
    final start = meetingsNow;
    DateTime clock() => start.add(async.elapsed);
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: meetingsOverrides(repo: r, socket: socket, now: clock),
    );
    c.listen(meetingsProvider, (_, _) {});
    async.flushMicrotasks();
    return (c: c, repo: r, socket: socket, clock: clock);
  }

  test('loads once; call.* events refresh 400 ms later, merged; other events do not', () {
    fakeAsync((async) {
      final t = rig(async);
      expect(t.repo.listCalls, 1);
      expect(t.c.read(meetingsProvider).value?.items, hasLength(1));

      t.socket.emit({'event': 'secure_chat.message_created'});
      t.socket.emit({'event': 'notification.created'});
      async.elapse(const Duration(seconds: 2));
      expect(t.repo.listCalls, 1, reason: 'not a call event');

      t.socket.emit({'event': 'call.participant_joined', 'call_id': 'call-a'});
      async.elapse(const Duration(milliseconds: 200));
      t.socket.emit({'event': 'call.updated', 'call_id': 'call-a'});
      async.elapse(const Duration(milliseconds: 399));
      expect(t.repo.listCalls, 1, reason: 'debounced: still waiting 400 ms after the last event');
      async.elapse(const Duration(milliseconds: 2));
      expect(t.repo.listCalls, 2, reason: 'two events → one read');

      t.socket.reconnect();
      async.elapse(const Duration(milliseconds: 401));
      expect(t.repo.listCalls, 3, reason: 'socket came back → re-sync');

      async.elapse(const Duration(minutes: 10));
      expect(t.repo.listCalls, 3, reason: 'no polling');
      t.c.dispose();
    });
  });

  test('a scheduled meeting is re-read 1.5 s after it starts (within 24 h only)', () {
    fakeAsync((async) {
      final repo = FakeMeetingsRepository(
        items: [
          meeting('s', callStatus: 'scheduled', startedAt: meetingsNow.add(const Duration(minutes: 10))),
          meeting('f', callStatus: 'scheduled', startedAt: meetingsNow.add(const Duration(hours: 30))),
        ],
      );
      final t = rig(async, repo: repo);
      expect(repo.listCalls, 1);
      async.elapse(const Duration(minutes: 10, milliseconds: 1499));
      expect(repo.listCalls, 1);
      // Endi u faol — keyingi rejalashtirilgan 24 soatdan uzoq: qayta taymer yo'q.
      repo.items = [
        meeting('s'),
        meeting('f', callStatus: 'scheduled', startedAt: meetingsNow.add(const Duration(hours: 30))),
      ];
      async.elapse(const Duration(milliseconds: 2));
      expect(repo.listCalls, 2);
      expect(t.c.read(meetingsProvider).value?.items.first.callStatus, 'active');
      async.elapse(const Duration(hours: 20));
      expect(repo.listCalls, 2, reason: 'the 30 h meeting is outside the 24 h window');
      t.c.dispose();
    });
  });

  test('404/405/501 — "not available" (not an error); other errors are errors', () {
    fakeAsync((async) {
      final repo = FakeMeetingsRepository()..listError = ApiError(405);
      final t = rig(async, repo: repo);
      expect(t.c.read(meetingsProvider).value?.missing, isTrue);
      t.c.dispose();

      final failing = FakeMeetingsRepository()..listError = ApiError(500);
      final u = rig(async, repo: failing);
      expect(u.c.read(meetingsProvider).hasError, isTrue);
      u.c.dispose();
    });
  });

  test('a failed refresh keeps the list and reports the error', () {
    fakeAsync((async) {
      final t = rig(async);
      t.repo.listError = ApiError(0, message: ApiError.networkError);
      Object? caught;
      t.c.read(meetingsProvider.notifier).refresh().catchError((Object e) => caught = e);
      async.flushMicrotasks();
      expect(caught, isA<ApiError>());
      expect(t.c.read(meetingsProvider).value?.items, hasLength(1));
      t.c.dispose();
    });
  });

  test('host refusal is remembered for the session', () {
    final c = ProviderContainer(overrides: meetingsOverrides(repo: FakeMeetingsRepository()));
    addTearDown(c.dispose);
    expect(c.read(meetingHostRefusedProvider), isFalse);
    c.read(meetingHostRefusedProvider.notifier).refuse();
    expect(c.read(meetingHostRefusedProvider), isTrue);
  });
}
