import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';

void main() {
  test('livekitWsUrl converts http(s) to ws(s) and keeps ws(s)', () {
    expect(livekitWsUrl('https://lk.example.uz/livekit'), 'wss://lk.example.uz/livekit');
    expect(livekitWsUrl('http://10.0.0.1:7880'), 'ws://10.0.0.1:7880');
    expect(livekitWsUrl(' wss://lk.example.uz '), 'wss://lk.example.uz');
    expect(livekitWsUrl('HTTPS://LK.example.uz'), 'wss://LK.example.uz');
  });

  test('CallSession.fromJson reads nested livekit credentials', () {
    final s = CallSession.fromJson({
      'id': 'c1',
      'call_type': 'video',
      'room_id': 'r1',
      'livekit': {'url': 'https://lk.example.uz', 'token': 't', 'room': 'room-1'},
    }, title: 'Ali', isCaller: true);
    expect(s.url, 'wss://lk.example.uz');
    expect(s.token, 't');
    expect(s.room, 'room-1');
    expect(s.isVideo, isTrue);
    expect(s.roomId, 'r1');
    expect(s.canJoin, isTrue);
  });
}
