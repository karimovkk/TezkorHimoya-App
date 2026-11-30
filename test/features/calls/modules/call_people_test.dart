import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_people.dart';

// "Ishtirokchilar · N" (web `activeRoster`, `pstatus`): holatlar, tartib
// (chiqqanlar oxirida), mikrofon va kim gapirayotgani, tashkilotchi amallari
// kimga ko'rsatiladi, soni.

CallParticipant _p(String id, String name, {String role = 'participant', String status = 'joined', bool mic = true}) =>
    CallParticipant.fromJson({'user_id': id, 'name': name, 'role': role, 'status': status, 'mic_enabled': mic});

void main() {
  final roster = [
    _p('u-declined', 'Rad etgan', status: 'declined'),
    _p('u-client', 'Aziz Karimov'),
    _p('u-left', 'Chiqib ketgan', status: 'left'),
    _p('u-adv', 'Dilnoza Rahimova', role: 'host'),
    _p('u-inv', 'Taklif qilingan', status: 'invited'),
    _p('u-removed', 'Chiqarilgan', status: 'removed'),
    _p('u-me', 'Men'),
  ];
  const peers = [
    CallPeer(identity: 'u-client', name: 'Aziz', speaking: true, micMuted: true),
    CallPeer(identity: 'u-adv', name: 'Dilnoza', speaking: false, micMuted: false),
  ];

  test('order: host, me, connected, invited, then left / declined / removed; statuses', () {
    final v = buildCallPeople(participants: roster, peers: peers, active: true, myMicOn: true, me: 'u-me');
    expect(
      [for (final p in v.people) p.userId],
      ['u-adv', 'u-me', 'u-client', 'u-inv', 'u-left', 'u-declined', 'u-removed'],
    );
    expect(
      [for (final p in v.people) p.state],
      [
        CallPersonState.host,
        CallPersonState.live,
        CallPersonState.live,
        CallPersonState.invited,
        CallPersonState.left,
        CallPersonState.declined,
        CallPersonState.removed,
      ],
    );
    expect(v.people.where((p) => p.state.out), hasLength(3));
    expect(v.count, 3, reason: 'me and the two in LiveKit');
    expect(v.loaded, isTrue);
  });

  test('microphone and speaking come from LiveKit when connected, from the roster otherwise', () {
    final v = buildCallPeople(
      participants: [..._withMuted(roster)],
      peers: peers,
      active: true,
      myMicOn: false,
      me: 'u-me',
    );
    final byId = {for (final p in v.people) p.userId: p};
    expect(byId['u-client']!.speaking, isTrue);
    expect(byId['u-client']!.micOn, isFalse, reason: 'muted in LiveKit');
    expect(byId['u-adv']!.micOn, isTrue);
    expect(byId['u-me']!.micOn, isFalse, reason: 'my own microphone');
    expect(byId['u-me']!.me, isTrue);
    expect(byId['u-inv']!.micOn, isFalse, reason: 'mic_enabled: false in the roster');
    expect(byId['u-inv']!.connected, isFalse);
  });

  test('host actions: never on me, the host or people who are out', () {
    final v = buildCallPeople(
      participants: roster,
      peers: peers,
      active: true,
      myMicOn: true,
      me: 'u-me',
      canMute: true,
      canKick: true,
      busy: {'u-client'},
    );
    final byId = {for (final p in v.people) p.userId: p};
    expect(byId['u-client']!.canMute && byId['u-client']!.canKick, isTrue);
    expect(byId['u-client']!.busy, isTrue);
    expect(byId['u-inv']!.hasActions, isTrue, reason: 'an invited person can be removed too');
    for (final id in ['u-me', 'u-adv', 'u-left', 'u-declined', 'u-removed']) {
      expect(byId[id]!.hasActions, isFalse, reason: id);
    }
    final none = buildCallPeople(participants: roster, peers: peers, active: true, myMicOn: true, me: 'u-me');
    expect(none.people.any((p) => p.hasActions), isFalse);
  });

  test('a removal waiting for the answer shows as removed at once', () {
    final v = buildCallPeople(
      participants: roster,
      peers: peers,
      active: true,
      myMicOn: true,
      me: 'u-me',
      canKick: true,
      removed: {'u-client'},
    );
    final client = v.people.firstWhere((p) => p.userId == 'u-client');
    expect(client.state, CallPersonState.removed);
    expect(client.hasActions, isFalse);
    expect(v.people.last.userId, anyOf('u-client', 'u-removed'));
  });

  test('not a room member (no roster): me and the LiveKit peers', () {
    final v = buildCallPeople(participants: null, peers: peers, active: true, myMicOn: true, me: 'u-me', myName: 'Men');
    expect(v.loaded, isFalse);
    expect([for (final p in v.people) p.userId], ['u-me', 'u-client', 'u-adv']);
    expect(v.people.first.name, 'Men');
    expect(v.count, 3);
  });

  test('a person who rejoined after "left" counts as connected', () {
    final v = buildCallPeople(
      participants: [_p('u-client', 'Aziz', status: 'left')],
      peers: peers.take(1).toList(),
      active: true,
      myMicOn: true,
      me: 'u-me',
    );
    expect(v.people.firstWhere((p) => p.userId == 'u-client').state, CallPersonState.live);
  });
}

Iterable<CallParticipant> _withMuted(List<CallParticipant> roster) => roster.map(
  (p) => p.userId == 'u-inv'
      ? CallParticipant.fromJson({
          'user_id': p.userId,
          'name': p.name,
          'role': p.role,
          'status': p.status,
          'mic_enabled': false,
        })
      : p,
);
