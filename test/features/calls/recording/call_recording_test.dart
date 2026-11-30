import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/config/client_platform.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_hooks.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';

import 'rec_fakes.dart';

const _a = RecPeer(identity: 'cA', name: 'Aziz', metadata: clientMeta);
const _b = RecPeer(identity: 'cB', name: 'Bobur', metadata: clientMeta);
const _s = RecPeer(identity: 's1', name: 'Advokat Salim', metadata: sellerMeta);

/// Advokat, xonada [peers].
RecSide _seller(FakeAsync fa, List<RecPeer> peers) {
  final s = RecSide(fa, seller: true, id: 's0', name: 'Men');
  s.room.peers = peers;
  s.rec.announce();
  s.settle();
  return s;
}

/// Mijoz, xonada [peers].
RecSide _client(FakeAsync fa, List<RecPeer> peers) {
  final c = RecSide(fa, seller: false, id: 'c0', name: 'Men');
  c.room.peers = peers;
  c.rec.announce();
  c.settle();
  return c;
}

String _consentId(RecSide s) => (s.state.mine as RecConsenting).id;

void main() {
  group('seller → client consent (app protocol)', () {
    test('no client present: starts at once; "rec on" is sent BEFORE capture starts', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        expect(s.state.audience, RecAudience.sellerAlone);
        expect(s.room.sent<RoleAnnounce>(), hasLength(1), reason: 'sellers announce on connect');
        s.rec.start();
        s.settle();
        expect(s.state.isRecording, isTrue);
        final on = s.log.indexOf('publish:{"t":"rec","on":true}');
        final start = s.log.indexOf('recorder.start');
        expect(on, greaterThanOrEqualTo(0));
        expect(start, greaterThan(on));
        expect(s.api.calls, contains('start r1/c1'));
        expect(s.recorder.setSourcesCalls, isNotEmpty);
        expect(s.haptics, contains(RecHaptic.medium));
        s.rec.dispose();
      });
    });

    test('every client present must agree; one "yes" is not enough', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a, _b]);
        expect(s.state.audience, RecAudience.sellerWithClients);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        expect(s.room.sent<ConsentAsk>().single.id, id);
        s
          ..receive('cA', ConsentSeen(id: id, to: 's0', at: 1))
          ..receive('cB', ConsentSeen(id: id, to: 's0', at: 1))
          ..receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 2));
        s.settle();
        expect(s.state.mine, isA<RecConsenting>());
        expect(s.log.events, isNot(contains('recorder.start')));
        fa.elapse(const Duration(seconds: 5));
        expect(s.state.mine, isA<RecConsenting>(), reason: 'both are app clients — nobody is "web"');
        s.receive('cB', ConsentAnswer(id: id, to: 's0', allowed: true, at: 3));
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz', 'Bobur']);
        expect(s.recorder.notified, isEmpty);
        expect(s.notice, RecNoticeKind.consentGiven);
        expect(s.state.notice!.name, 'Aziz, Bobur');
        s.rec.dispose();
      });
    });

    test('an app client refuses: cancel is broadcast, nothing is recorded', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s
          ..receive('cA', ConsentSeen(id: id, to: 's0', at: 1))
          ..receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 2));
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.consentRefused);
        expect(s.state.notice!.name, 'Aziz');
        expect(s.room.sent<ConsentCancel>().single.id, id);
        expect(s.log.events, isNot(contains('recorder.start')));
        expect(s.room.sent<RecOn>(), isEmpty);
        s.rec.dispose();
      });
    });

    test('owner rule "Web kabi": a client without a seen-ack in 3 s is a web client — notified only, not asked', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        fa.elapse(const Duration(milliseconds: 2900));
        expect(s.state.mine, isA<RecConsenting>());
        fa.elapse(const Duration(milliseconds: 200));
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, isEmpty, reason: 'a web client did not consent');
        expect(s.recorder.notified, ['Aziz']);
        // The lawyer was told: "Mijoz veb-saytdan kirgan. U faqat yozib olinayotganini ko'radi".
        expect(s.states.map((x) => x.notice?.kind), contains(RecNoticeKind.webClient));
        // The web client sees the web "rec on" badge.
        expect(s.room.sent<RecOn>().single.on, isTrue);
        s.rec.dispose();
      });
    });

    test('mixed room: the app client still decides; the web client is notified', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a, _b]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s.receive('cA', ConsentSeen(id: id, to: 's0', at: 1));
        fa.elapse(const Duration(seconds: 4));
        expect(s.state.mine, isA<RecConsenting>());
        expect((s.state.mine as RecConsenting).notified, {'cB': 'Bobur'});
        expect(s.notice, RecNoticeKind.webClient);
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 2));
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz']);
        expect(s.recorder.notified, ['Bobur']);
        s.rec.dispose();
      });
    });

    test('mixed room: the app client refuses → not recorded even though the other is on the web', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a, _b]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s.receive('cA', ConsentSeen(id: id, to: 's0', at: 1));
        fa.elapse(const Duration(seconds: 4));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 2));
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.log.events, isNot(contains('recorder.start')));
        s.rec.dispose();
      });
    });

    test('a late seen-ack puts the client back on the waiting list', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a, _b]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s.receive('cA', ConsentSeen(id: id, to: 's0', at: 1));
        fa.elapse(const Duration(seconds: 4));
        s.receive('cB', ConsentSeen(id: id, to: 's0', at: 1));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 2));
        s.settle();
        expect(s.state.mine, isA<RecConsenting>(), reason: 'B is an app client after all — wait for B');
        s.receive('cB', ConsentAnswer(id: id, to: 's0', allowed: true, at: 3));
        s.settle();
        expect(s.recorder.consentBy, ['Aziz', 'Bobur']);
        expect(s.recorder.notified, isEmpty);
        s.rec.dispose();
      });
    });

    test('a client taken for a web client refuses after the start → recording stopped AND deleted', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        expect(s.state.isRecording, isTrue);
        s.room.clearSent();
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        s.settle();
        expect(s.recorder.discarded, hasLength(1));
        expect(s.state.isIdle, isTrue);
        expect(s.state.done, isNull);
        expect(s.notice, RecNoticeKind.refusedStopped);
        expect(s.room.sent<RecOn>().single.on, isFalse);
        expect(s.log.indexOf('recorder.discard'), lessThan(s.log.events.lastIndexOf('publish:{"t":"rec","on":false}')));
        s.rec.dispose();
      });
    });

    test('a late "yes" while recording is added to the consent list', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 9));
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz']);
        expect(s.recorder.notified, isEmpty);
        s.rec.dispose();
      });
    });

    test('no answer in 30 s → cancel + "no answer"; the timer then stops', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s.receive('cA', ConsentSeen(id: id, to: 's0', at: 1));
        fa.elapse(const Duration(seconds: 10));
        expect((s.state.mine as RecConsenting).left, 20);
        fa.elapse(const Duration(seconds: 21));
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.noAnswer);
        expect(s.room.sent<ConsentCancel>().single.id, id);
        expect(fa.periodicTimerCount, 0, reason: 'no idle ticker');
        s.rec.dispose();
      });
    });

    test('the only waiting client leaves → silently idle; cancel → cancel message, no notice', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.rec.start();
        s.settle();
        s.receive('cA', ConsentSeen(id: _consentId(s), to: 's0', at: 1));
        s.room.peers = const [];
        s.rec.onLeft('cA');
        expect(s.state.isIdle, isTrue);
        expect(s.room.sent<ConsentCancel>(), hasLength(1));
        s.room.peers = const [_a];
        s.rec.onRoomChanged();
        final before = s.state.notice;
        s.rec.start();
        s.settle();
        s.rec.cancel();
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.room.sent<ConsentCancel>(), hasLength(2));
        expect(s.state.notice, before);
        s.rec.dispose();
      });
    });

    test('the "rec on" notice fails → capture never starts', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.room.failWhen = (m) => m is RecOn;
        s.rec.start();
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.notifyFailed);
        expect(s.log.events, isNot(contains('recorder.start')));
        s.rec.dispose();
      });
    });

    test('the consent ask cannot be sent → notifyFailed, idle', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.room.failWhen = (m) => m is ConsentAsk;
        s.rec.start();
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.notifyFailed);
        s.rec.dispose();
      });
    });

    test('the recorder cannot start → "rec off" is sent and "failed" shown', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.recorder.failStart = true;
        s.rec.start();
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.failed);
        expect(s.room.sent<RecOn>().map((m) => m.on), [true, false]);
        s.rec.dispose();
      });
    });
  });

  group('client → lawyer permission (web protocol)', () {
    test('no lawyer in the call → needApprover, nothing is sent', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_a]);
        expect(c.state.audience, RecAudience.clientNoApprover);
        c.rec.start();
        c.settle();
        expect(c.notice, RecNoticeKind.needApprover);
        expect(c.room.published, isEmpty);
        expect(c.api.calls, isEmpty);
        c.rec.dispose();
      });
    });

    test('a web lawyer (announced, no metadata) allows: request + recask → recans → recording', () {
      fakeAsync((fa) {
        const web = RecPeer(identity: 'w1', name: 'Web Advokat');
        final c = _client(fa, const [web]);
        c.receive('w1', const RoleAnnounce(at: 1));
        expect(c.state.audience, RecAudience.client);
        c.rec.start();
        c.settle();
        expect(c.state.mine, isA<RecRequesting>());
        expect(c.api.calls, contains('request r1/c1 local_audio'), reason: 'Q45: telefondagi yozuv — local_audio');
        expect(c.room.sent<RecAsk>(), hasLength(1));
        c.receive('w1', const RecAnswer(to: 'c0', allowed: true, at: 2));
        c.settle();
        expect(c.state.isRecording, isTrue);
        expect(c.notice, RecNoticeKind.allowedBy);
        expect(c.state.notice!.name, 'Web Advokat');
        expect(c.recorder.consentBy, ['Web Advokat']);
        c.rec.dispose();
      });
    });

    test('denied → deniedBy; an answer from a non-lawyer or for someone else is ignored', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s, _a]);
        c.rec.start();
        c.settle();
        c.receive('cA', const RecAnswer(to: 'c0', allowed: true, at: 1));
        c.receive('s1', const RecAnswer(to: 'other', allowed: true, at: 1));
        c.settle();
        expect(c.state.mine, isA<RecRequesting>());
        c.receive('s1', const RecAnswer(to: 'c0', allowed: false, at: 2));
        c.settle();
        expect(c.state.isIdle, isTrue);
        expect(c.notice, RecNoticeKind.deniedBy);
        expect(c.state.notice!.name, 'Advokat Salim');
        expect(c.log.events, isNot(contains('recorder.start')));
        c.rec.dispose();
      });
    });

    test('the server permission path (call.recording_permission_updated) also starts it', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.rec.start();
        c.settle();
        c.rec.onServerEvent({
          'event': 'call.recording_permission_updated',
          'call_id': 'c1',
          'recording_requested_by_user_id': 'someone-else',
          'allowed': true,
        });
        c.settle();
        expect(c.state.mine, isA<RecRequesting>(), reason: 'not my request');
        c.rec.onServerEvent({
          'event': 'call.recording_permission_updated',
          'call_id': 'c1',
          'recording_requested_by_user_id': 'c0',
          'recording_allowed_by_user_id': 's1',
          'recording_status': 'allowed',
        });
        c.settle();
        expect(c.state.isRecording, isTrue);
        expect(c.state.notice!.name, 'Advokat Salim');
        c.rec.dispose();
      });
    });

    test('no answer in 30 s → noAnswer; cancel is local only', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.rec.start();
        c.settle();
        fa.elapse(const Duration(seconds: 31));
        expect(c.state.isIdle, isTrue);
        expect(c.notice, RecNoticeKind.noAnswer);
        c.room.clearSent();
        c.rec.start();
        c.settle();
        c.room.clearSent();
        c.rec.cancel();
        c.settle();
        expect(c.state.isIdle, isTrue);
        expect(c.room.published, isEmpty, reason: 'web parity: no cancel message or endpoint');
        c.rec.dispose();
      });
    });

    test('both the request and the relay fail → failed, idle', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.api.ok = false;
        c.room.failWhen = (m) => m is RecAsk;
        c.rec.start();
        c.settle();
        expect(c.state.isIdle, isTrue);
        expect(c.notice, RecNoticeKind.failed);
        c.rec.dispose();
      });
    });
  });

  group('prompts', () {
    test('lawyer: a client recask shows one card (data + server deduped), expires at 35 s', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.receive('cA', const RecAsk(at: 1));
        s.rec.onServerEvent({'event': 'call.recording_requested', 'call_id': 'c1', 'user_id': 'cA'});
        s.rec.onServerEvent({'event': 'call.recording_requested', 'call_id': 'c1', 'user_id': 'cA'});
        expect(s.state.prompts.single, isA<ApproverAsk>());
        expect(s.state.prompts.single.name, 'Aziz');
        expect(s.haptics.where((h) => h == RecHaptic.heavy), hasLength(1));
        fa.elapse(const Duration(seconds: 34));
        expect(s.state.prompts, hasLength(1));
        expect(s.state.prompts.single.left, 1);
        fa.elapse(const Duration(seconds: 2));
        expect(s.state.prompts, isEmpty);
        expect(fa.periodicTimerCount, 0);
        s.rec.dispose();
      });
    });

    test('lawyer answers: recans broadcast first, then the PATCH', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.receive('cA', const RecAsk(at: 1));
        s.rec.answerApprover('cA', true);
        s.settle();
        final ans = s.room.sent<RecAnswer>().single;
        expect(ans.to, 'cA');
        expect(ans.allowed, isTrue);
        expect(s.room.published.last.to, isNull, reason: 'broadcast, so other lawyers drop their card');
        expect(s.api.calls, contains('permission r1/c1 true'));
        expect(s.state.prompts, isEmpty);
        s.rec.dispose();
      });
    });

    test('a card drops when another lawyer answers, the client starts, the server says so, or the client leaves', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a, _b]);
        s.receive('cA', const RecAsk(at: 1));
        s.receive('cB', const RecAsk(at: 1));
        s.receive('s9', const RecAnswer(to: 'cA', allowed: true, at: 2));
        expect(s.state.prompts.map((p) => p.identity), ['cB']);
        s.receive('cB', const RecOn(on: true, at: 3));
        expect(s.state.prompts, isEmpty);
        s.receive('cA', const RecAsk(at: 4));
        s.rec.onServerEvent({
          'event': 'call.recording_permission_updated',
          'call_id': 'c1',
          'requested_by_user_id': 'cA',
          'allowed': false,
        });
        expect(s.state.prompts, isEmpty);
        s.receive('cA', const RecAsk(at: 5));
        s.rec.onLeft('cA');
        expect(s.state.prompts, isEmpty);
        s.rec.dispose();
      });
    });

    test('client: a consent ask is acknowledged at once (targeted) and shown; answer goes back to the lawyer', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.receive('s1', const ConsentAsk(id: 'abcd1234', at: 1));
        c.settle();
        final seen = c.room.published.firstWhere((p) => p.message is ConsentSeen);
        expect((seen.message as ConsentSeen).id, 'abcd1234');
        expect((seen.message as ConsentSeen).to, 's1');
        expect(seen.to, ['s1']);
        final req = c.state.prompts.single as ConsentRequest;
        expect(req.name, 'Advokat Salim');
        expect(c.haptics, contains(RecHaptic.heavy));
        c.rec.answerConsent('abcd1234', true);
        c.settle();
        final ans = c.room.published.lastWhere((p) => p.message is ConsentAnswer);
        expect((ans.message as ConsentAnswer).allowed, isTrue);
        expect((ans.message as ConsentAnswer).to, 's1');
        expect(ans.to, ['s1']);
        expect(c.state.prompts, isEmpty);
        c.rec.dispose();
      });
    });

    test('client: a cancel drops the card; an ask from another client is ignored; the card expires at 30 s', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s, _a]);
        c.receive('cA', const ConsentAsk(id: 'x1', at: 1));
        expect(c.state.prompts, isEmpty);
        expect(c.room.published, isEmpty, reason: 'no ack for a non-lawyer');
        c.receive('s1', const ConsentAsk(id: 'x2', at: 1));
        c.receive('s1', const ConsentCancel(id: 'x2', at: 2));
        expect(c.state.prompts, isEmpty);
        c.receive('s1', const ConsentAsk(id: 'x3', at: 3));
        fa.elapse(const Duration(seconds: 31));
        expect(c.state.prompts, isEmpty);
        c.rec.dispose();
      });
    });
  });

  group('who is recording', () {
    test('rec on/off from a peer: indicator and one notice per change; newcomer wording', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        // Joined just now → "this call is being recorded".
        c.receive('s1', const RecOn(on: true, at: 1));
        expect(c.state.recBy, {'s1': 'Advokat Salim'});
        expect(c.notice, RecNoticeKind.newcomer);
        final seq = c.state.notice!.seq;
        c.receive('s1', const RecOn(on: true, at: 2));
        expect(c.state.notice!.seq, seq, reason: 'no repeat on a duplicate');
        c.receive('s1', const RecOn(on: false, at: 3));
        expect(c.state.recBy, isEmpty);
        expect(c.notice, RecNoticeKind.stoppedBy);
        fa.elapse(const Duration(seconds: 11));
        c.receive('s1', const RecOn(on: true, at: 4));
        expect(c.notice, RecNoticeKind.startedBy);
        c.rec.onLeft('s1');
        expect(c.state.recBy, isEmpty);
        c.rec.dispose();
      });
    });

    test('a "rec on" that arrives before my own announce (I just joined) says "being recorded"', () {
      fakeAsync((fa) {
        final c = RecSide(fa, seller: false, id: 'c0');
        c.room.peers = const [_s];
        c.receive('s1', const RecOn(on: true, at: 1));
        expect(c.state.recBy, {'s1': 'Advokat Salim'});
        expect(c.notice, RecNoticeKind.newcomer);
        c.rec.dispose();
      });
    });

    test('server "recording_started": indicator, 10 s dedupe, never for myself, other calls ignored', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        fa.elapse(const Duration(seconds: 11));
        c.rec.onServerEvent({'event': 'call.recording_started', 'call_id': 'c1', 'recording_started_by_user_id': 'c0'});
        expect(c.state.recBy, isEmpty);
        c.rec.onServerEvent({'event': 'call.recording_started', 'call_id': 'c9', 'user_id': 's1'});
        expect(c.state.recBy, isEmpty);
        c.rec.onServerEvent({'event': 'call.recording_started', 'call_id': 'c1', 'user_id': 's1'});
        expect(c.state.recBy, {'s1': 'Advokat Salim'});
        expect(c.notice, RecNoticeKind.startedBy);
        c.rec.dispose();
      });
    });

    test('a newcomer while I record gets a targeted "rec on"; a lawyer re-announces its role to them', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        s.room.clearSent();
        s.room.peers = const [_a];
        s.rec.onJoined('cA');
        s.settle();
        final targeted = s.room.published.where((p) => p.to != null).toList();
        expect(targeted.map((p) => p.to), everyElement(['cA']));
        expect(targeted.map((p) => p.message.runtimeType), containsAll([RecOn, RoleAnnounce]));
        expect(s.state.isRecording, isTrue, reason: 'a newcomer gets a notice only');
        s.rec.dispose();
      });
    });
  });

  group('stop and lifecycle', () {
    test('stop: capture stops BEFORE "rec off" is sent; the saved card appears', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        s.rec.stop();
        s.settle();
        final stop = s.log.indexOf('recorder.stop');
        final off = s.log.indexOf('publish:{"t":"rec","on":false}');
        expect(stop, greaterThanOrEqualTo(0));
        expect(off, greaterThan(stop));
        expect(s.state.isIdle, isTrue);
        expect(s.state.done!.durationMs, 61000);
        expect(s.state.done!.path, '/fake/rec-0.wav');
        s.rec.dismissDone();
        expect(s.state.done, isNull);
        s.rec.dispose();
      });
    });

    test('a too short recording says so; nothing to share', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.recorder.shortStop = true;
        s.rec.start();
        s.settle();
        s.rec.stop();
        s.settle();
        expect(s.notice, RecNoticeKind.tooShort);
        expect(s.state.done, isNull);
        s.rec.dispose();
      });
    });

    test('end() while recording: saved and "rec off" sent BEFORE the room disconnects', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.recorder.stopDelay = const Duration(milliseconds: 500);
        s.rec.start();
        s.settle();
        var disconnected = false;
        RecHooks.endThenDisconnect(s.rec, () async {
          s.log.events.add('disconnect');
          disconnected = true;
        });
        fa.elapse(const Duration(milliseconds: 400));
        expect(disconnected, isFalse, reason: 'still saving');
        fa.elapse(const Duration(milliseconds: 200));
        expect(disconnected, isTrue);
        final stop = s.log.indexOf('recorder.stop');
        final off = s.log.indexOf('publish:{"t":"rec","on":false}');
        final disc = s.log.indexOf('disconnect');
        expect(stop, lessThan(off));
        expect(off, lessThan(disc));
        expect(s.state.done, isNotNull);
        s.rec.dispose();
      });
    });

    test('end() is bounded by 3 s; while consenting it cancels silently', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.recorder.stopDelay = const Duration(seconds: 10);
        s.rec.start();
        s.settle();
        var done = false;
        s.rec.end().then((_) => done = true);
        fa.elapse(const Duration(seconds: 3, milliseconds: 100));
        expect(done, isTrue);
        s.rec.dispose();

        final t = _seller(fa, const [_a]);
        t.rec.start();
        t.settle();
        t.rec.end();
        t.settle();
        expect(t.state.isIdle, isTrue);
        expect(t.room.sent<ConsentCancel>(), hasLength(1));
        // After end nothing new starts.
        t.rec.start();
        t.settle();
        expect(t.state.isIdle, isTrue);
        t.rec.dispose();
      });
    });

    test('dispose while recording hands the file over to the (keepAlive) recorder', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        s.rec.dispose();
        s.settle();
        expect(s.recorder.stopCalled, isTrue);
        final count = s.states.length;
        s.rec.onRoomChanged();
        s.receive('x', const RecOn(on: true, at: 1));
        expect(s.states.length, count, reason: 'no state after dispose');
      });
    });

    test('the recorder stops by itself: limit keeps the file, noAudio does not', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        s.recorder.autoStop(
          (id) => RecorderLimit(
            id,
            MeetingRecording(id: id, fileName: '$id.wav', createdAt: DateTime.utc(2026), durationMs: 14400000),
          ),
        );
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.limit);
        expect(s.state.done!.durationMs, 14400000);
        expect(s.room.sent<RecOn>().last.on, isFalse);
        s.rec.dismissDone();
        s.rec.start();
        s.settle();
        s.recorder.autoStop(RecorderNoAudio.new);
        s.settle();
        expect(s.notice, RecNoticeKind.noAudio);
        expect(s.state.done, isNull);
        s.rec.dispose();
      });
    });

    test('sources follow the room while recording (events + 2 s safety timer)', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.onRoomChanged();
        expect(s.recorder.setSourcesCalls, isEmpty, reason: 'not recording yet');
        s.rec.start();
        s.settle();
        final n = s.recorder.setSourcesCalls.length;
        s.rec.onRoomChanged();
        expect(s.recorder.setSourcesCalls.length, n + 1);
        fa.elapse(const Duration(seconds: 4));
        expect(s.recorder.setSourcesCalls.length, n + 3);
        s.rec.stop();
        s.settle();
        fa.elapse(const Duration(seconds: 4));
        expect(s.recorder.setSourcesCalls.length, n + 3, reason: 'safety timer stops with the recording');
        s.rec.dispose();
      });
    });

    test('paused or disconnected: cannot start', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        expect(s.state.canStart, isTrue);
        s.rec.setPaused(true);
        expect(s.state.canStart, isFalse);
        s.rec.start();
        s.settle();
        expect(s.state.isIdle, isTrue);
        s.rec.setPaused(false);
        s.room.connected = false;
        s.rec.onRoomChanged();
        expect(s.state.canStart, isFalse);
        s.rec.start();
        s.settle();
        expect(s.log.events, isNot(contains('recorder.start')));
        s.rec.dispose();
      });
    });

    test('host rule: without metadata, the host is a lawyer for a client', () {
      fakeAsync((fa) {
        const host = RecPeer(identity: 'h1', name: 'Host');
        final c = _client(fa, const [host]);
        expect(c.state.audience, RecAudience.clientNoApprover);
        c.rec.setHost('h1');
        expect(c.state.audience, RecAudience.client);
        c.rec.dispose();
      });
    });
  });

  group('late refusal and consent safety', () {
    /// A client taken for a web client (no seen-ack in 3 s); recording starts.
    RecSide webClientSeller(FakeAsync fa) {
      final s = _seller(fa, const [_a]);
      s.rec.start();
      s.settle();
      return s;
    }

    test('refusal while starting ("rec on" in flight): capture never starts, "rec off" follows', () {
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        s.room.onDelay = const Duration(milliseconds: 500);
        fa.elapse(const Duration(milliseconds: 3100));
        expect(s.state.mine, isA<RecStarting>());
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        fa.elapse(const Duration(seconds: 1));
        expect(s.log.events, isNot(contains('recorder.start')));
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.consentRefused);
        expect(s.room.sent<RecOn>().map((m) => m.on), [true, false]);
        // Server rozilik tekshiruvi (MOBILE §7.5) "rec on" dan oldin keladi.
        expect(s.log.indexOf('api.start'), lessThan(s.log.indexOf('publish:{"t":"rec","on":true}')));
        s.rec.dispose();
      });
    });

    test('refusal while stopping: the in-flight stop turns into a discard; nothing is saved', () {
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        expect(s.state.isRecording, isTrue);
        s.recorder.stopDelay = const Duration(milliseconds: 500);
        s.rec.stop();
        s.settle();
        expect(s.state.mine, isA<RecStopping>());
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        fa.elapse(const Duration(seconds: 1));
        expect(s.recorder.discarded, ['rec-0']);
        expect(s.state.done, isNull);
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.refusedStopped);
        expect(s.room.sent<RecOn>().last.on, isFalse);
        s.rec.dispose();
      });
    });

    test('refusal after the file was saved (within the late window): the file is deleted, the card closes', () {
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        s.rec.stop();
        s.settle();
        expect(s.state.done, isNotNull);
        fa.elapse(const Duration(seconds: 10));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        s.settle();
        expect(s.recorder.deleted, ['rec-0']);
        expect(s.state.done, isNull);
        expect(s.notice, RecNoticeKind.refusedDeleted);
        s.rec.dispose();
      });
    });

    test('a failed delete says so and keeps the card; an answer after the late window is ignored', () {
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        s.rec.stop();
        s.settle();
        s.recorder.deleteFails = true;
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        s.settle();
        expect(s.notice, RecNoticeKind.refusedDeleteFailed);
        expect(s.state.done, isNotNull);
        s.rec.dispose();
      });
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        fa.elapse(const Duration(seconds: 4));
        s.rec.stop();
        s.settle();
        fa.elapse(CallRecording.lateAnswerWindow);
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: false, at: 9));
        s.settle();
        expect(s.recorder.deleted, isEmpty);
        expect(s.state.done, isNotNull);
        s.rec.dispose();
      });
    });

    test('a late "yes" while starting reaches the side file after the recorder opens', () {
      fakeAsync((fa) {
        final s = webClientSeller(fa);
        final id = _consentId(s);
        s.room.onDelay = const Duration(milliseconds: 500);
        fa.elapse(const Duration(milliseconds: 3100));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 9));
        fa.elapse(const Duration(seconds: 1));
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz']);
        expect(s.recorder.consentIds, ['cA']);
        expect(s.recorder.notified, isEmpty);
        s.rec.dispose();
      });
    });

    test('consent records identities next to names (an empty name is still traceable)', () {
      fakeAsync((fa) {
        const nameless = RecPeer(identity: 'cX', metadata: clientMeta);
        final s = _seller(fa, const [_a, nameless]);
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s.receive('cA', ConsentSeen(id: id, to: 's0', at: 1));
        fa.elapse(const Duration(seconds: 4));
        s.receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 2));
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentIds, ['cA']);
        expect(s.recorder.notifiedIds, ['cX']);
        expect(s.recorder.notified, ['']);
        s.rec.dispose();
      });
    });

    test('no role metadata: a client who hosts the call is still asked for consent', () {
      fakeAsync((fa) {
        const hostClient = RecPeer(identity: 'h1', name: 'Mijoz');
        final s = _seller(fa, const [hostClient]);
        s.rec.setHost('h1');
        expect(s.state.audience, RecAudience.sellerWithClients);
        s.rec.start();
        s.settle();
        expect(s.state.mine, isA<RecConsenting>());
        expect((s.state.mine as RecConsenting).waitingFor, {'h1': 'Mijoz'});
        expect(s.log.events, isNot(contains('recorder.start')));
        // A web lawyer that announced itself is not asked.
        s.rec.cancel();
        s.receive('h1', const RoleAnnounce(at: 1));
        expect(s.state.audience, RecAudience.sellerAlone);
        s.rec.dispose();
      });
    });

    test('a late server "recording_started" after the data channel said "off" is ignored', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.receive('s1', const RecOn(on: true, at: 1));
        c.receive('s1', const RecOn(on: false, at: 2));
        expect(c.state.recBy, isEmpty);
        fa.elapse(const Duration(seconds: 11));
        c.rec.onServerEvent({'event': 'call.recording_started', 'call_id': 'c1', 'user_id': 's1'});
        expect(c.state.recBy, isEmpty, reason: 'the data channel wins');
        c.rec.dispose();
      });
    });

    test('setServerState: a web recorder already in the room shows the badge; strangers and myself do not', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.rec.setServerState(startedByUserId: 'c0');
        c.rec.setServerState(startedByUserId: 'gone');
        expect(c.state.recBy, isEmpty);
        c.rec.setServerState(startedByUserId: 's1');
        expect(c.state.recBy, {'s1': 'Advokat Salim'});
        expect(c.notice, RecNoticeKind.newcomer);
        // The matching socket event right after it is not a second notice.
        final seq = c.state.notice!.seq;
        c.rec.onServerEvent({'event': 'call.recording_started', 'call_id': 'c1', 'user_id': 's1'});
        expect(c.state.notice!.seq, seq);
        c.rec.dispose();
      });
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.receive('s1', const RecOn(on: true, at: 1));
        c.receive('s1', const RecOn(on: false, at: 2));
        c.rec.setServerState(startedByUserId: 's1');
        expect(c.state.recBy, isEmpty, reason: 'the data channel already said "off"');
        c.rec.dispose();
      });
    });
  });

  group('server consent (MOBILE §7.5: recording/start, 409 recording_consent_required)', () {
    int starts(RecSide s) => s.api.calls.where((c) => c.startsWith('start')).length;

    /// Advokat; [_a] veb-saytdagi deb taxmin qilinadi (3 s) — server esa
    /// uni ilovadagi deydi (409). Natija: serverning rozilik kutishi.
    RecSide serverRound(FakeAsync fa) {
      final s = _seller(fa, const [_a]);
      s.api.starts.add(const RecStartConsentRequired(['cA']));
      s.rec.start();
      s.settle();
      fa.elapse(const Duration(milliseconds: 3100));
      s.settle();
      return s;
    }

    test('the server is asked first: api.start → "rec on" → capture', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        expect(s.state.isRecording, isTrue);
        final server = s.log.indexOf('api.start');
        final on = s.log.indexOf('publish:{"t":"rec","on":true}');
        expect(server, greaterThanOrEqualTo(0));
        expect(server, lessThan(on));
        expect(on, lessThan(s.log.indexOf('recorder.start')));
        expect(starts(s), 1);
        s.rec.dispose();
      });
    });

    test('the one who started stops it on the server too (POST recording/stop), once', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.rec.start();
        s.settle();
        expect(s.state.isRecording, isTrue);
        expect(s.api.calls.where((c) => c.startsWith('stop')), isEmpty);
        s.rec.stop();
        s.settle();
        expect(s.state.isRecording, isFalse);
        expect(s.api.calls.where((c) => c.startsWith('stop')), ['stop r1/c1']);
        // Qo'ng'iroq tugashi qayta yubormaydi.
        s.rec.end();
        s.settle();
        expect(s.api.calls.where((c) => c.startsWith('stop')), hasLength(1));
        s.rec.dispose();
      });
    });

    test('no server mark (recording/start failed) — no recording/stop either', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.api.ok = false;
        s.rec.start();
        s.settle();
        expect(s.state.isRecording, isTrue, reason: 'yozuv telefonda davom etadi');
        s.rec.stop();
        s.settle();
        expect(s.api.calls.where((c) => c.startsWith('stop')), isEmpty);
        s.rec.dispose();
      });
    });

    test('409 replaces the 3 s web guess: the client is asked again, nothing is announced or captured', () {
      fakeAsync((fa) {
        final s = serverRound(fa);
        final m = s.state.mine as RecConsenting;
        expect(m.waitingFor, {'cA': 'Aziz'});
        expect(m.notified, isEmpty);
        expect(s.state.waiting, isTrue, reason: '"Mijoz roziligi kutilmoqda"');
        expect(s.room.sent<RecOn>(), isEmpty, reason: 'server rozi bo\'lmaguncha "rec on" yo\'q');
        expect(s.log.events, isNot(contains('recorder.start')));
        final ask = s.room.published.lastWhere((p) => p.message is ConsentAsk);
        expect((ask.message as ConsentAsk).id, m.id);
        expect(ask.to, ['cA'], reason: 'faqat ro\'yxatdagilarga');
        fa.elapse(const Duration(seconds: 5));
        expect(s.state.mine, isA<RecConsenting>(), reason: 'endi 3 soniyalik taxmin yo\'q');

        // Mijoz ma'lumot kanalida rozi bo'ldi — server yana so'raladi.
        s.receive('cA', ConsentAnswer(id: m.id, to: 's0', allowed: true, at: 5));
        s.settle();
        expect(starts(s), 2);
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz']);
        expect(s.recorder.notified, isEmpty);
        expect(s.notice, RecNoticeKind.consentGiven);
        s.rec.dispose();
      });
    });

    test('call.recording_consent_updated: start is asked again; ok — recording without waiting for the channel', () {
      fakeAsync((fa) {
        final s = serverRound(fa);
        s.api.starts.add(const RecStartOk());
        s.rec.onServerEvent({'event': 'call.recording_consent_updated', 'room_id': 'r1', 'call_id': 'c1'});
        s.settle();
        expect(starts(s), 2);
        expect(s.state.isRecording, isTrue);
        expect(s.recorder.consentBy, ['Aziz']);
        // Boshqa qo'ng'iroqniki — e'tiborsiz.
        s.rec.onServerEvent({'event': 'call.recording_consent_updated', 'room_id': 'r1', 'call_id': 'c9'});
        s.settle();
        expect(starts(s), 2);
        s.rec.dispose();
      });
    });

    test('consent_updated while still pending (409 again): keeps waiting; a refusal over the channel ends it', () {
      fakeAsync((fa) {
        final s = serverRound(fa);
        final m = s.state.mine as RecConsenting;
        s.api.starts.add(const RecStartConsentRequired(['cA']));
        s.rec.onServerEvent({'event': 'call.recording_consent_updated', 'room_id': 'r1', 'call_id': 'c1'});
        s.settle();
        expect(s.state.mine, isA<RecConsenting>());
        s.receive('cA', ConsentAnswer(id: m.id, to: 's0', allowed: false, at: 6));
        s.settle();
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.consentRefused);
        expect(s.room.sent<ConsentCancel>().last.id, m.id);
        expect(s.log.events, isNot(contains('recorder.start')));
        s.rec.dispose();
      });
    });

    test('no answer in 30 s after the 409: "no answer", the ask is cancelled, nothing recorded', () {
      fakeAsync((fa) {
        final s = serverRound(fa);
        final m = s.state.mine as RecConsenting;
        fa.elapse(const Duration(seconds: 31));
        expect(s.state.isIdle, isTrue);
        expect(s.notice, RecNoticeKind.noAnswer);
        expect(s.room.sent<ConsentCancel>().last.id, m.id);
        expect(s.log.events, isNot(contains('recorder.start')));
        s.rec.dispose();
      });
    });

    test('the server still lists a client who said yes over the channel (the app cannot send the consent yet): '
        'recording goes on the phone', () {
      fakeAsync((fa) {
        final s = _seller(fa, const [_a]);
        s.api.starts.add(const RecStartConsentRequired(['cA', 'gone']));
        s.rec.start();
        s.settle();
        final id = _consentId(s);
        s
          ..receive('cA', ConsentSeen(id: id, to: 's0', at: 1))
          ..receive('cA', ConsentAnswer(id: id, to: 's0', allowed: true, at: 2));
        s.settle();
        expect(s.state.isRecording, isTrue, reason: 'ro\'yxatdagi boshqa odam xonada yo\'q');
        expect(starts(s), 1);
        expect(s.recorder.consentBy, ['Aziz']);
        s.rec.dispose();
      });
    });

    test('network, 5xx, 404, 405 or a slow answer (5 s): recording goes on the phone as before', () {
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.api.starts.add(RecStartFailed(ApiError(503)));
        s.rec.start();
        s.settle();
        expect(s.state.isRecording, isTrue);
        s.rec.dispose();
      });
      fakeAsync((fa) {
        final s = _seller(fa, const []);
        s.api.startGate = Completer<void>();
        s.rec.start();
        s.settle();
        expect(s.state.mine, isA<RecStarting>());
        fa.elapse(const Duration(milliseconds: 4900));
        expect(s.state.mine, isA<RecStarting>());
        fa.elapse(const Duration(milliseconds: 100));
        expect(s.state.isRecording, isTrue, reason: 'javob 5 s da kelmadi');
        s.rec.dispose();
      });
    });

    test('a client recording (lawyer allowed it): a 409 does not stop it — the consent protocol is the lawyer\'s', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.api.starts.add(const RecStartConsentRequired(['cB']));
        c.rec.start();
        c.settle();
        c.receive('s1', RecAnswer(to: 'c0', allowed: true, at: 1));
        c.settle();
        expect(c.state.isRecording, isTrue);
        c.rec.dispose();
      });
    });

    test('the client\'s server consent (backend question 1) is off: the answer goes over the channel only', () {
      expect(RecordingApi.consentEnabled, isFalse);
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.receive('s1', const ConsentAsk(id: 'abcd1234', at: 1));
        c.settle();
        c.rec.answerConsent('abcd1234', true);
        c.settle();
        expect(c.api.calls.where((x) => x.startsWith('consent')), isEmpty);
        expect(c.room.sent<ConsentAnswer>().single.allowed, isTrue);
        c.rec.dispose();
      });
    });

    test('switched on (with X-Client-Platform): POST recording-consent first — yes or no — then the channel', () {
      ClientPlatform.debugEnabledOverride = true;
      addTearDown(() => ClientPlatform.debugEnabledOverride = null);
      fakeAsync((fa) {
        final c = _client(fa, const [_s]);
        c.receive('s1', const ConsentAsk(id: 'abcd1234', at: 1));
        c.settle();
        c.rec.answerConsent('abcd1234', true);
        c.settle();
        expect(c.api.calls.where((x) => x.startsWith('consent')), ['consent r1/c1 true']);
        final post = c.log.indexOf('api.consent');
        final answer = c.log.events.indexWhere((e) => e.startsWith('publish:{"t":"th.recconsent.answer"'));
        expect(post, greaterThanOrEqualTo(0));
        expect(answer, greaterThan(post), reason: 'server birinchi, keyin kanal');

        c.receive('s1', const ConsentAsk(id: 'beef0001', at: 2));
        c.settle();
        c.api.ok = false;
        c.rec.answerConsent('beef0001', false);
        c.settle();
        expect(c.api.calls.where((x) => x.startsWith('consent')), ['consent r1/c1 true', 'consent r1/c1 false']);
        expect(
          c.room.sent<ConsentAnswer>().last.allowed,
          isFalse,
          reason: 'server xatosi kanal javobini to\'xtatmaydi',
        );
        c.rec.dispose();
      });
    });

    test('call.recording_stopped: a badge seen only from the server goes; a data-channel badge stays', () {
      fakeAsync((fa) {
        final c = _client(fa, const [_s, _a]);
        Map<String, dynamic> started(String uid) => {
          'event': 'call.recording_started',
          'room_id': 'r1',
          'call_id': 'c1',
          'recording_started_by_user_id': uid,
        };
        Map<String, dynamic> stopped([String uid = '']) => {
          'event': 'call.recording_stopped',
          'room_id': 'r1',
          'call_id': 'c1',
          'call': {'id': 'c1', 'recording_started_by_user_id': ?(uid.isEmpty ? null : uid)},
        };
        c.rec.onServerEvent(started('s1'));
        c.settle();
        expect(c.state.recBy, {'s1': 'Advokat Salim'});
        c.rec.onServerEvent(stopped('s1'));
        c.settle();
        expect(c.state.recBy, isEmpty);
        expect(c.notice, RecNoticeKind.stoppedBy);
        expect(c.state.notice!.name, 'Advokat Salim');
        // Yana boshladi (10 s ichida ham) — belgi qaytadi.
        c.rec.onServerEvent(started('s1'));
        c.settle();
        expect(c.state.recBy, contains('s1'));

        // Kim ekani aytilmagan — faqat serverdan ko'ringan belgilar.
        c.receive('cA', RecOn(on: true, at: 3));
        c.settle();
        expect(c.state.recBy.keys, containsAll(['s1', 'cA']));
        c.rec.onServerEvent(stopped());
        c.settle();
        expect(c.state.recBy.keys, ['cA'], reason: 'ma\'lumot kanali ustun');

        // Kanaldan kelgan belgini server o'chirmaydi.
        c.rec.onServerEvent(stopped('cA'));
        c.settle();
        expect(c.state.recBy.keys, ['cA']);
        c.rec.dispose();
      });
    });
  });

  test('CallRecording constants match the web timings', () {
    expect(CallRecording.askWindow, const Duration(seconds: 30));
    expect(CallRecording.approverPromptWindow, const Duration(seconds: 35));
    expect(CallRecording.seenWindow, const Duration(seconds: 3));
    expect(CallRecording.dedupeWindow, const Duration(seconds: 10));
    expect(CallRecording.lateAnswerWindow, greaterThan(CallRecording.consentPromptWindow));
  });
}
