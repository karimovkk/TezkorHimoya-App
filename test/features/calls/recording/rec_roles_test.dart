import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_roles.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';

void main() {
  test('roleOf parses the token metadata tolerantly', () {
    expect(RecRoles.roleOf('{"role":"advokat"}'), 'advokat');
    expect(RecRoles.roleOf('{"role":" Client "}'), 'client');
    expect(RecRoles.roleOf('{"role":5}'), '');
    expect(RecRoles.roleOf('not json'), '');
    expect(RecRoles.roleOf('{broken'), '');
    expect(RecRoles.roleOf(''), '');
    expect(RecRoles.roleOf(null), '');
  });

  test('metadata role wins over the host and announcement rules', () {
    final r = RecRoles()
      ..hostId = 'c1'
      ..announced.add('c1');
    const client = RecPeer(identity: 'c1', metadata: '{"role":"client"}');
    const lawyer = RecPeer(identity: 's1', metadata: '{"role":"yurist"}');
    const staff = RecPeer(identity: 'x1', metadata: '{"role":"call_center"}');
    expect(r.isApprover(client), isFalse, reason: 'a client who started the call is still a client');
    expect(r.isClient(client), isTrue);
    expect(r.isApprover(lawyer), isTrue);
    expect(r.isApprover(staff), isTrue);
  });

  test('without metadata: announced or host is an approver, everyone else a client', () {
    final r = RecRoles();
    const a = RecPeer(identity: 'a');
    const h = RecPeer(identity: 'h');
    expect(r.isApprover(a), isFalse);
    r.announced.add('a');
    expect(r.isApprover(a), isTrue);
    expect(r.isApprover(h), isFalse);
    r.hostId = 'h';
    expect(r.isApprover(h), isTrue);
    r.hostId = '';
    expect(r.isApprover(const RecPeer(identity: '')), isFalse);
  });
}
