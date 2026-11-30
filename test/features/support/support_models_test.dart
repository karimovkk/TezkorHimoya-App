import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_attachment.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_message.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';

void main() {
  group('SupportTicket.fromJson', () {
    test('reads the top-level shape', () {
      final t = SupportTicket.fromJson({
        'id': 't-1',
        'work_id': 'SUP-0012',
        'subject': '  To\'lov o\'tmayapti ',
        'description': 'Karta bilan to\'lov o\'tmayapti',
        'status': 'claimed',
        'category': 'payment',
        'priority': 'high',
        'last_message': 'Tekshiryapmiz',
        'last_message_at': '2026-11-10T09:30:00Z',
        'client_user_id': 'u-1',
        'client_name': 'Aziz',
        'assigned_operator_user_id': 'op-1',
        'assigned_operator_name': 'Dilshod',
        'resolution': 'Hal qilindi',
        'reopen_reason': 'Yana xato',
        'unread_count': '3',
        'created_at': '2026-11-10T09:00:00Z',
        'updated_at': '2026-11-10T09:10:00Z',
        'closed_at': '2026-11-11T10:00:00Z',
      });
      expect(t.id, 't-1');
      expect(t.workId, 'SUP-0012');
      expect(t.title, "To'lov o'tmayapti");
      expect(t.status, 'claimed');
      expect(t.category, 'payment');
      expect(t.isUrgent, isTrue);
      expect(t.lastMessage, 'Tekshiryapmiz');
      expect(t.clientUserId, 'u-1');
      expect(t.clientName, 'Aziz');
      expect(t.operatorUserId, 'op-1');
      expect(t.operatorName, 'Dilshod');
      expect(t.resolution, 'Hal qilindi');
      expect(t.reopenReason, 'Yana xato');
      expect(t.unreadCount, 3);
      expect(t.createdAt, DateTime.utc(2026, 11, 10, 9));
      expect(t.updatedAt, DateTime.utc(2026, 11, 10, 9, 10));
      expect(t.closedAt, DateTime.utc(2026, 11, 11, 10));
      expect(t.activityAt, DateTime.utc(2026, 11, 10, 9, 30));
      expect(t.isActive, isTrue);
    });

    test('falls back to payload, nested people and defaults', () {
      final t = SupportTicket.fromJson({
        'ticket_id': 't-2',
        'title': 'Hisobga kira olmayapman',
        'payload': {
          'work_id': 'SUP-2',
          'description': 'Parol tiklanmayapti',
          'category': 'account',
          'priority': 'urgent',
          'last_message_at': '2026-11-12T08:00:00Z',
          'assigned_operator_user_id': 'op-9',
          'resolution_note': 'Parol yangilandi',
          'unread_count': 2,
          'closed_at': '2026-11-12T09:00:00Z',
        },
        'client': {'id': 'u-2', 'full_name': 'Malika'},
        'operator': {'id': 'op-x', 'name': 'Sardor'},
        'created_at': '2026-11-12T07:00:00Z',
      });
      expect(t.id, 't-2');
      expect(t.workId, 'SUP-2');
      expect(t.title, 'Hisobga kira olmayapman');
      expect(t.description, 'Parol tiklanmayapti');
      // `last_message` yo'q — tavsif.
      expect(t.lastMessage, 'Parol tiklanmayapti');
      expect(t.category, 'account');
      expect(t.isUrgent, isTrue);
      expect(t.clientUserId, 'u-2');
      expect(t.clientName, 'Malika');
      expect(t.operatorUserId, 'op-9');
      expect(t.operatorName, 'Sardor');
      expect(t.resolution, 'Parol yangilandi');
      expect(t.unreadCount, 2);
      expect(t.updatedAt, DateTime.utc(2026, 11, 12, 7));
      expect(t.lastMessageAt, DateTime.utc(2026, 11, 12, 8));
      expect(t.closedAt, DateTime.utc(2026, 11, 12, 9));
    });

    test('defaults: waiting status, general category, owner from owner_user_id', () {
      final t = SupportTicket.fromJson({'id': 't-3', 'owner_user_id': 'u-3', 'unread_count': -4});
      expect(t.status, 'waiting_operator');
      expect(t.isWaiting, isTrue);
      expect(t.category, 'general');
      expect(t.priority, 'normal');
      expect(t.isUrgent, isFalse);
      expect(t.clientUserId, 'u-3');
      expect(t.unreadCount, 0);
      expect(t.activityAt, isNull);
    });

    test('closed statuses and the operator name from operator_name', () {
      for (final s in ['closed', 'resolved', 'cancelled']) {
        expect(SupportTicket.fromJson({'id': 'x', 'status': s}).isClosed, isTrue, reason: s);
      }
      for (final s in SupportTicket.activeStatuses) {
        expect(SupportTicket.fromJson({'id': 'x', 'status': s}).isActive, isTrue, reason: s);
      }
      final t = SupportTicket.fromJson({
        'id': 'x',
        'operator_name': 'Bahrom',
        'assigned_operator': {'id': 'op-5'},
      });
      expect(t.operatorName, 'Bahrom');
      expect(t.operatorUserId, 'op-5');
    });

    test('placeholder has an unknown status and is not closed', () {
      const t = SupportTicket.placeholder('t-9');
      expect(t.status, '');
      expect(t.isClosed, isFalse);
      expect(t.copyWith(status: 'closed').isClosed, isTrue);
    });
  });

  group('SupportMessage.fromJson', () {
    test('reads the top-level shape', () {
      final m = SupportMessage.fromJson({
        'id': 'm-1',
        'ticket_id': 't-1',
        'sender_user_id': 'op-1',
        'sender_name': 'Dilshod',
        'sender_role': 'operator',
        'message_type': 'text',
        'content': 'Salom!',
        'created_at': '2026-11-10T09:05:00Z',
      });
      expect(m.id, 'm-1');
      expect(m.ticketId, 't-1');
      expect(m.senderUserId, 'op-1');
      expect(m.senderName, 'Dilshod');
      expect(m.senderRole, 'operator');
      expect(m.content, 'Salom!');
      expect(m.createdAt, DateTime.utc(2026, 11, 10, 9, 5));
      expect(m.isVisible, isTrue);
      expect(m.isSystem, isFalse);
    });

    test('falls back to payload, sender object and derived roles', () {
      final mine = SupportMessage.fromJson(
        {
          'message_id': 'm-2',
          'payload': {'message': 'Yordam kerak', 'sender_user_id': 'u-1', 'ticket_id': 't-7'},
        },
        ticketId: 't-1',
        clientUserId: 'u-1',
      );
      expect(mine.id, 'm-2');
      expect(mine.ticketId, 't-7');
      expect(mine.content, 'Yordam kerak');
      expect(mine.senderRole, 'client');

      final op = SupportMessage.fromJson(
        {
          'id': 'm-3',
          'sender': {'id': 'op-2', 'full_name': 'Sardor'},
          'text': 'Tekshiramiz',
        },
        ticketId: 't-1',
        clientUserId: 'u-1',
      );
      expect(op.ticketId, 't-1');
      expect(op.senderUserId, 'op-2');
      expect(op.senderName, 'Sardor');
      expect(op.senderRole, 'operator');
      expect(op.content, 'Tekshiramiz');

      final ai = SupportMessage.fromJson({
        'id': 'm-4',
        'sender': {'id': 'bot', 'role': 'ai'},
        'message': 'Javob',
      });
      expect(ai.senderRole, 'ai');
      expect(ai.isAi, isTrue);

      final sys = SupportMessage.fromJson({
        'id': 'm-5',
        'payload': {'message_type': 'system'},
      }, clientUserId: 'u-1');
      expect(sys.senderRole, 'system');
      expect(sys.isSystem, isTrue);
      // Matnsiz tizim xabari ham ko'rinadi.
      expect(sys.isVisible, isTrue);
    });

    test('an empty content does not fall through; legacy title is used only without payload', () {
      final empty = SupportMessage.fromJson({'id': 'm-6', 'content': '', 'text': 'boshqa'});
      expect(empty.content, '');
      expect(empty.isVisible, isFalse);

      final legacy = SupportMessage.fromJson({'id': 'm-7', 'title': 'Eski xabar'});
      expect(legacy.content, 'Eski xabar');
      expect(SupportMessage.fromJson({'id': 'm-8', 'title': 'Support message'}).content, '');
      expect(SupportMessage.fromJson({'id': 'm-9', 'title': 'Eski', 'payload': {}}).content, '');

      // Obyekt matn emas (yuborish javobidagi `message: {...}`).
      expect(
        SupportMessage.fromJson({
          'id': 'm-10',
          'message': {'id': 'x'},
          'text': 'matn',
        }).content,
        'matn',
      );
    });

    test('attachments with fallback keys', () {
      final m = SupportMessage.fromJson({
        'id': 'm-11',
        'payload': {
          'attachments': [
            {
              'file_name': 'chek.pdf',
              'download_url': '/files/1',
              'size_bytes': '2048',
              'content_type': 'application/pdf',
            },
            {'filename': 'rasm.png', 'url': 'https://x/rasm.png', 'size': 10, 'mime': 'image/png'},
            'yaroqsiz',
          ],
        },
      });
      expect(m.attachments, hasLength(2));
      expect(m.isVisible, isTrue);
      final a = m.attachments.first;
      expect((a.name, a.url, a.size, a.mime), ('chek.pdf', '/files/1', 2048, 'application/pdf'));
      final b = SupportAttachment.fromJson({'name': 'n', 'filename': 'boshqa', 'url': 'u'});
      expect(b.name, 'n');
    });

    test('withFallback fills only what the send answer misses', () {
      final at = DateTime.utc(2026, 11, 14, 10);
      final filled = SupportMessage.fromJson({'id': 'm-12'})
          .withFallback(senderUserId: 'me', content: 'Salom', createdAt: at);
      expect((filled.senderUserId, filled.content, filled.createdAt), ('me', 'Salom', at));
      final kept = SupportMessage.fromJson({
        'id': 'm-13',
        'sender_user_id': 'u',
        'content': 'Asl',
        'created_at': '2026-11-01T00:00:00Z',
      }).withFallback(senderUserId: 'me', content: 'Salom', createdAt: at);
      expect((kept.senderUserId, kept.content, kept.createdAt), ('u', 'Asl', DateTime.utc(2026, 11)));
    });
  });

  group('SupportMeta.fromJson', () {
    test('reads strings and objects with fallback keys', () {
      final m = SupportMeta.fromJson({
        'categories': [
          'payment',
          {'value': 'refund', 'title': 'Qaytarish'},
          {'id': 'billing', 'name': 'Hisob-kitob'},
          {'label': 'kalitsiz'},
          '  ',
        ],
        'priorities': [
          {'key': 'normal', 'label': 'Oddiy'},
        ],
        'statuses': [
          'waiting_operator',
          {'key': 'closed'},
        ],
      });
      expect(m.loaded, isTrue);
      expect(m.categories.map((o) => o.key), ['payment', 'refund', 'billing']);
      expect(m.categoryLabel('refund'), 'Qaytarish');
      expect(m.categoryLabel('billing'), 'Hisob-kitob');
      expect(m.categoryLabel('payment'), '');
      expect(m.priorities.single.label, 'Oddiy');
      expect(m.statuses, ['waiting_operator', 'closed']);
    });

    test('empty lists fall back to the web defaults', () {
      final m = SupportMeta.fromJson({'categories': []});
      expect(m.categories.map((o) => o.key), SupportMeta.categoryKeys);
      expect(m.priorities.map((o) => o.key), SupportMeta.priorityKeys);
      expect(m.statuses, SupportMeta.statusKeys);
      expect(SupportMeta.fallback.loaded, isFalse);
      expect(SupportMeta.fromJson(null).categories, hasLength(6));
    });
  });
}
