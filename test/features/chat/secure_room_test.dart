import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/secure_participant.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room_last_message.dart';

void main() {
  group('SecureRoom.fromJson', () {
    test('reads a full /secure-chats row', () {
      final room = SecureRoom.fromJson({
        'id': 'f43fa109-2b7c-4e55-9d0b-6a1d2c3e4f50',
        'status': 'active',
        'participants': [
          {'user_id': 'u-client', 'role': 'client', 'name': 'Aziz Karimov', 'account_status': 'active'},
          {'user_id': 'u-adv', 'role': 'advokat', 'full_name': 'Dilnoza Rahimova', 'account_status': 'active'},
          {'role': 'operator'},
        ],
        'participant_count': 2,
        'order_id': 'ord-1',
        'case_id': null,
        'client_user_id': 'u-client',
        'seller_user_id': 'u-adv',
        'created_at': '2026-11-01T09:00:00Z',
        'updated_at': '2026-11-12T10:00:00Z',
        'last_message_at': '2026-11-12T10:00:00Z',
        'last_message': {
          'id': 'm-9',
          'sender_user_id': 'u-adv',
          'sender_name': 'Dilnoza Rahimova',
          'message_type': 'text',
          'filtered_content': "Hujjatni ko'rib chiqdim",
          'content': 'raw',
          'is_blocked': false,
          'created_at': '2026-11-12T10:00:00Z',
          'is_mine': false,
        },
        'unread_count': 2,
        'has_unread': true,
        'last_read_at': '2026-11-11T08:00:00Z',
        'read_only': false,
        'room_type': 'Order_Chat',
        'title': '  ',
      });
      expect(room.id, 'f43fa109-2b7c-4e55-9d0b-6a1d2c3e4f50');
      expect(room.status, 'active');
      // Id ham, ism ham bo'lmagan ishtirokchi tashlanadi.
      expect(room.participants.map((p) => p.userId), ['u-client', 'u-adv']);
      expect(room.participants[1].name, 'Dilnoza Rahimova');
      expect(room.participantCount, 2);
      expect(room.orderId, 'ord-1');
      expect(room.caseId, isNull);
      expect(room.clientUserId, 'u-client');
      expect(room.sellerUserId, 'u-adv');
      expect(room.createdAt, DateTime.utc(2026, 11, 1, 9));
      expect(room.lastMessage!.content, "Hujjatni ko'rib chiqdim");
      expect(room.lastMessage!.senderName, 'Dilnoza Rahimova');
      expect(room.unreadCount, 2);
      expect(room.hasUnread, isTrue);
      expect(room.unreadBadge, 2);
      expect(room.lastReadAt, DateTime.utc(2026, 11, 11, 8));
      expect(room.readOnly, isFalse);
      expect(room.kind, 'order_chat');
      expect(room.title, isNull);
      expect(room.stamp, DateTime.utc(2026, 11, 12, 10));
    });

    test('falls back to camelCase keys, is_read_only and has_unread only', () {
      final room = SecureRoom.fromJson({
        'id': 'r2',
        'status': 'completed',
        'participants': [
          {'userId': 'u1', 'name': 'Mijoz'},
          {'id': 'u2', 'full_name': 'Advokat'},
        ],
        'participantCount': 3,
        'createdAt': '2026-10-01 08:00:00',
        'lastMessage': {
          'id': 'm1',
          'senderId': 'u1',
          'senderName': 'Mijoz',
          'messageType': 'file',
          'content': 'ariza.pdf',
          'isBlocked': true,
          'createdAt': '2026-10-02T08:00:00Z',
          'isMine': true,
        },
        'unreadCount': '0',
        'hasUnread': true,
        'is_read_only': true,
        'kind': 'Cancellation_Discussion',
        'title': 'Bekor qilish',
      });
      expect(room.participants.map((p) => p.userId), ['u1', 'u2']);
      expect(room.participantCount, 3);
      // Zonasiz vaqt UTC deb o'qiladi.
      expect(room.createdAt, DateTime.utc(2026, 10, 1, 8));
      expect(room.lastMessage!.senderId, 'u1');
      expect(room.lastMessage!.messageType, 'file');
      expect(room.lastMessage!.isBlocked, isTrue);
      expect(room.lastMessage!.isMine, isTrue);
      // last_message_at bo'lmasa — oxirgi xabar vaqti; updated_at bo'lmasa — u ham.
      expect(room.lastMessageAt, DateTime.utc(2026, 10, 2, 8));
      expect(room.updatedAt, DateTime.utc(2026, 10, 2, 8));
      expect(room.unreadCount, 0);
      expect(room.hasUnread, isTrue);
      expect(room.unreadBadge, 1);
      expect(room.readOnly, isTrue);
      expect(room.isCancellationDiscussion, isTrue);
      expect(room.isClosedStatus, isTrue);
      expect(room.title, 'Bekor qilish');
    });

    test('empty filtered_content is not replaced by raw content', () {
      final last = SecureRoomLastMessage.fromJsonOrNull({
        'id': 'm1',
        'filtered_content': '',
        'content': 'tel +998901234567',
      });
      expect(last!.content, '');
      expect(SecureRoomLastMessage.fromJsonOrNull(['x']), isNull);
      expect(SecureRoomLastMessage.fromJsonOrNull(null), isNull);
    });

    test('participant list helper drops empty rows', () {
      final list = SecureParticipant.listFrom([
        {'user_id': '', 'name': ''},
        {'user_id': 'u9', 'role': 'yurist'},
        'garbage',
      ]);
      expect(list.single.userId, 'u9');
      expect(list.single.role, 'yurist');
    });
  });

  group('SecureRoom.merge', () {
    final base = SecureRoom.fromJson({
      'id': 'r1',
      'status': 'active',
      'participants': [
        {'user_id': 'u1', 'name': 'A'},
      ],
      'order_id': 'o1',
      'updated_at': '2026-11-01T00:00:00Z',
      'last_message_at': '2026-11-01T00:00:00Z',
      'unread_count': 3,
      'kind': 'order',
      'title': 'Old',
    });

    test('changes only the keys present in the patch', () {
      final merged = base.merge({
        'id': 'r1',
        'last_message': {'id': 'm2', 'message_type': 'text', 'content': 'Yangi', 'created_at': '2026-11-02T00:00:00Z'},
      });
      expect(merged.status, 'active');
      expect(merged.participants.single.userId, 'u1');
      expect(merged.orderId, 'o1');
      expect(merged.unreadCount, 3);
      expect(merged.hasUnread, isTrue);
      expect(merged.lastMessage!.content, 'Yangi');
      // last_message_at kalit sifatida yo'q — oxirgi xabar vaqti olinadi.
      expect(merged.lastMessageAt, DateTime.utc(2026, 11, 2));
      expect(merged.updatedAt, DateTime.utc(2026, 11, 1));
      expect(merged.kind, 'order');
      expect(merged.title, 'Old');
    });

    test('unread_count in the patch decides has_unread; read_only is sticky', () {
      final cleared = base.merge({'unread_count': 0});
      expect(cleared.unreadCount, 0);
      expect(cleared.hasUnread, isFalse);
      final locked = base.merge({'read_only': true});
      expect(locked.readOnly, isTrue);
      expect(locked.merge({'read_only': false}).readOnly, isTrue);
    });
  });
}
