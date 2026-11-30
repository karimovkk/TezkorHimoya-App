import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_peer.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_reducer.dart';

SecureRoom room(String id, Map<String, dynamic> extra) =>
    SecureRoom.fromJson({'id': id, 'status': 'active', 'participants': <dynamic>[], ...extra});

void main() {
  group('sortRooms', () {
    test('newest conversation first, undated last, stable for ties', () {
      final rooms = [
        room('old', {
          'last_message': {'id': 'm1', 'created_at': '2026-10-01T10:00:00Z'},
        }),
        room('new', {
          'last_message': {'id': 'm2', 'created_at': '2026-10-30T10:00:00Z'},
        }),
        room('quiet', {'updated_at': '2026-10-15T10:00:00Z'}),
        room('blank', {}),
        room('blank2', {}),
      ];
      expect(sortRooms(rooms).map((r) => r.id), ['new', 'quiet', 'old', 'blank', 'blank2']);
    });
  });

  test('totalUnread counts has_unread as 1', () {
    final rooms = [
      room('a', {'unread_count': 3}),
      room('b', {'has_unread': true}),
      room('c', {}),
    ];
    expect(totalUnread(rooms), 4);
  });

  test('markRoomRead and markRoomReadOnly return the same list when nothing changes', () {
    final rooms = [
      room('a', {'unread_count': 2}),
      room('b', {}),
    ];
    final read = markRoomRead(rooms, 'a');
    expect(read.first.unreadCount, 0);
    expect(read.first.hasUnread, isFalse);
    expect(identical(markRoomRead(read, 'a'), read), isTrue);
    final locked = markRoomReadOnly(read, 'b');
    expect(locked[1].readOnly, isTrue);
    expect(identical(markRoomReadOnly(locked, 'b'), locked), isTrue);
  });

  group('applyRoomMessage', () {
    final rooms = [
      room('r1', {
        'unread_count': 1,
        'last_message': {'id': 'm0', 'created_at': '2026-11-01T10:00:00Z'},
      }),
      room('r2', {
        'last_message': {'id': 'mx', 'created_at': '2026-11-05T10:00:00Z'},
      }),
    ];
    final msg = {
      'id': 'm1',
      'sender_user_id': 'u-other',
      'sender_name': 'Advokat',
      'message_type': 'text',
      'filtered_content': 'Salom',
      'created_at': '2026-11-10T10:00:00Z',
    };

    test('moves the room up and counts someone else\'s message once', () {
      final counted = <String>{};
      final r = applyRoomMessage(rooms: rooms, roomId: 'r1', message: msg, me: 'me', openRoom: '', counted: counted)!;
      expect(r.unknownRoom, isFalse);
      expect(r.rooms.first.id, 'r1');
      expect(r.rooms.first.unreadCount, 2);
      expect(r.rooms.first.lastMessage!.content, 'Salom');
      // Ikkinchi socketdan yana keldi — qayta sanalmaydi.
      final again = applyRoomMessage(rooms: r.rooms, roomId: 'r1', message: msg, me: 'me', openRoom: '', counted: counted)!;
      expect(again.rooms.first.unreadCount, 2);
    });

    test('my own message and the open room do not count as unread', () {
      final mine = applyRoomMessage(
        rooms: rooms,
        roomId: 'r1',
        message: {...msg, 'sender_user_id': 'me'},
        me: 'me',
        openRoom: '',
        counted: {},
      )!;
      expect(mine.rooms.first.unreadCount, 1);
      expect(mine.rooms.first.lastMessage!.isMine, isTrue);
      final open = applyRoomMessage(rooms: rooms, roomId: 'r1', message: msg, me: 'me', openRoom: 'r1', counted: {})!;
      expect(open.rooms.first.unreadCount, 0);
      expect(open.rooms.first.hasUnread, isFalse);
    });

    test('a room patch is taken as is, unknown rooms are flagged', () {
      final patched = applyRoomMessage(
        rooms: rooms,
        roomId: 'r2',
        message: msg,
        room: {'unread_count': 7, 'read_only': true},
        me: 'me',
        openRoom: '',
        counted: {},
      )!;
      final r2 = patched.rooms.firstWhere((r) => r.id == 'r2');
      expect(r2.unreadCount, 7);
      expect(r2.readOnly, isTrue);
      final unknown = applyRoomMessage(rooms: rooms, roomId: 'r9', message: msg, me: 'me', openRoom: '', counted: {})!;
      expect(unknown.unknownRoom, isTrue);
      expect(unknown.rooms.first.id, 'r9');
      expect(unknown.rooms.first.unreadCount, 1);
    });

    test('legacy reaction records are not messages', () {
      expect(
        applyRoomMessage(
          rooms: rooms,
          roomId: 'r1',
          message: {...msg, 'message_type': 'reaction'},
          me: 'me',
          openRoom: '',
          counted: {},
        ),
        isNull,
      );
      expect(applyRoomMessage(rooms: rooms, roomId: '', message: msg, me: 'me', openRoom: '', counted: {}), isNull);
    });
  });

  group('ChatPeer.of', () {
    test('two-person room names the other side', () {
      final r = room('r', {
        'participants': [
          {'user_id': 'me', 'name': 'Men', 'role': 'client'},
          {'user_id': 'u2', 'name': ' Dilnoza Rahimova ', 'role': 'advokat'},
        ],
      });
      final peer = ChatPeer.of(r, 'me');
      expect(peer.name, 'Dilnoza Rahimova');
      expect(peer.role, 'advokat');
      expect(peer.group, isFalse);
    });

    test('a panel is a group named by its people', () {
      final r = room('r', {
        'participants': [
          {'user_id': 'me', 'name': 'Men'},
          {'user_id': 'a', 'name': 'Ali'},
          {'user_id': 'b', 'name': 'Bobur'},
          {'user_id': 'c', 'name': 'Sardor'},
        ],
      });
      final peer = ChatPeer.of(r, 'me');
      expect(peer.group, isTrue);
      expect(peer.name, 'Ali, Bobur +1');
      expect(peer.role, '');
      expect(peer.count, 4);
    });

    test('without participants the last sender names the room', () {
      final r = room('r', {
        'participant_count': 2,
        'last_message': {'id': 'm', 'sender_user_id': 'u2', 'sender_name': 'Operator', 'is_mine': false},
      });
      expect(ChatPeer.of(r, 'me').name, 'Operator');
      expect(ChatPeer.of(null, 'me').name, '');
    });
  });
}
