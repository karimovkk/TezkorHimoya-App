import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_client.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/blocking_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_completion.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_start_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_cancellation_review.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_duration.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/client_phone_text.dart';

void main() {
  group('SellerOrder.fromJson', () {
    test('sotuvchi tafsiloti: amallar, telefon, chat, muddat', () {
      final o = SellerOrder.fromJson({
        'id': 'mo-1',
        'work_id': 'MP-1',
        'status': 'paid',
        'payment': {'status': 'paid', 'target_type': 'marketplace_order'},
        'service_title': '_Da\'vo arizasi.docx',
        'client': {'id': 'c-1', 'name': 'Karimova D.', 'phone': '+998901234567', 'phone_visible': true},
        'details': {
          'client_note': ' Tezroq kerak ',
          'preferred_channel': 'VIDEO',
          'contact_speed': 'within_1_hour',
          'duration': {'value': 3, 'unit': 'days', 'calendar': 'business_days'},
        },
        'secure_chat_room_id': 'room-9',
        'can_start_chat': true,
        'contact_unlocked': true,
        'can_start': true,
        'start_url': '/marketplace/orders/mo-1/start',
        'actions': {
          'complete': {'url': '/marketplace/orders/mo-1/complete-v2'},
          'checklist': '/marketplace/orders/mo-1/checklist',
        },
        'checklist_progress': {'done': 1, 'total': 4, 'percent': 25},
        'created_at': '2026-11-10T08:00:00Z',
      });
      expect(o.id, 'mo-1');
      expect(o.serviceTitle, "Da'vo arizasi");
      expect(o.cleared, isTrue);
      expect(o.note, 'Tezroq kerak');
      expect(o.preferredChannel, 'video');
      expect(o.contactSpeed, 'within_1_hour');
      expect(o.clientName, 'Karimova D.');
      expect(o.clientPhone, '+998901234567');
      expect(o.clientPhoneGate.visible, isTrue);
      expect(o.roomId, 'room-9');
      expect(o.canStartChat, isTrue);
      expect(o.canStart, isTrue);
      expect(o.urls.start, '/marketplace/orders/mo-1/start');
      expect(o.urls.complete, '/marketplace/orders/mo-1/complete-v2');
      expect(o.urls.checklist, '/marketplace/orders/mo-1/checklist');
      expect(o.canComplete, isTrue);
      expect(o.explicitComplete, isFalse);
      expect(o.duration!.value, 3);
      expect(o.duration!.unit, 'day');
      expect(o.duration!.business, isTrue);
      expect(o.checklistProgress!.total, 4);
      expect(o.chatReadOnly, isFalse);
    });

    test('yashirin telefon, chat_url dan xona, javob kutayotgan biriktirish', () {
      final o = SellerOrder.fromJson({
        'order_id': 'mo-2',
        'status': 'assigned',
        'payment_status': 'pending',
        'client_name': 'Mijoz',
        'client_phone': '+998901112233',
        'client_phone_visible': false,
        'client_phone_hidden_reason': 'payment_pending',
        'chat_url': 'https://lexgo.uz/secure-chats/room-7?x=1',
        'can_start_chat': true,
        'contact_unlocked': false,
        'details': {'assignment_status': 'waiting_seller_response', 'acceptance_deadline_at': '2026-11-13T12:00:00Z'},
        'reassignment_history': [{}],
        'can_cancel': false,
        'cancel_url': '/marketplace/me/orders/mo-2/cancel',
      });
      expect(o.id, 'mo-2');
      expect(o.clientPhone, isEmpty);
      expect(o.clientPhoneGate.hidden, isTrue);
      expect(o.clientPhoneGate.waitsForConfirmation, isTrue);
      expect(o.roomId, 'room-7');
      expect(o.canStartChat, isFalse);
      expect(o.assignmentStatus, 'waiting_seller_response');
      expect(o.hasAssignment, isTrue);
      expect(o.assignmentDeadlineAt, DateTime.utc(2026, 11, 13, 12));
      expect(o.reassignmentCount, 1);
      expect(o.canCancel, isFalse);
      expect(o.explicitCancel, isTrue);
    });

    test('bekor qilish so\'rovi, to\'xtatilgan ish va natija', () {
      final o = SellerOrder.fromJson({
        'id': 'mo-3',
        'status': 'cancellation_review',
        'payment_status': 'paid',
        'started_at': '2026-11-11T08:00:00Z',
        'cancellation_review': {'id': 'cr-1', 'status': 'open', 'reason': 'Hujjat yo\'q'},
        'additional_payment_requests': [
          {'id': 's-1', 'status': 'expired'},
          {'id': 's-2', 'status': 'pending_payment'},
        ],
        'result': {
          'text': ' Tayyor ',
          'files': [
            {'file_id': 'f-1', 'file_name': 'xulosa.pdf', 'download_url': '/secure-chats/r/messages/f-1/file'},
          ],
        },
        'rating': 4,
        'can_request_cancellation': true,
        'cancellation_review_url': '/marketplace/orders/mo-3/cancellation-review',
      });
      expect(o.cancellationReview!.id, 'cr-1');
      expect(o.workPaused, isTrue, reason: 'qo\'shimcha so\'rov hal bo\'lishi kutilmoqda');
      expect(o.deadlinePaused, isTrue);
      expect(o.resultText, 'Tayyor');
      expect(o.resultFiles.single.name, 'xulosa.pdf');
      expect(o.ratingValue, 4);
      expect(o.canRequestCancellation, isTrue);
    });

    test('web bilan tenglik maydonlari: shikoyat, bog\'lanish, qayta biriktirish, baho oynasi, qo\'ng\'iroq', () {
      final o = SellerOrder.fromJson({
        'id': 'o1',
        'status': 'in_progress',
        'payment_status': 'paid',
        'secure_chat_room_id': 'room-1',
        'can_create_call': true,
        'allowed_call_types': ['audio'],
        'contact_deadline_at': '2026-11-23T10:00:00Z',
        'deadline_remaining_seconds': 120,
        'reassignment_history': [
          {'id': 'r1', 'status': 'accepted'},
        ],
        'details': {
          'complaint': {'rework_required': true, 'rework_iteration': 1},
          'contact_started_channel': 'audio',
          'rating_window': {'available': false},
        },
      });
      expect(o.rework.required, isTrue);
      expect(o.contactSla.deadlineAt, DateTime.utc(2026, 11, 23, 10));
      expect(o.contactSla.channel.name, 'audio');
      expect(o.reassignments.single.id, 'r1');
      expect(o.reassignmentCount, 1);
      expect(o.deadlineRemainingSeconds, 120);
      expect(o.ratingWindow.open, isFalse);
      expect(o.callFlags.canCreateCall, isTrue);
      expect(o.callFlags.types, ['audio']);
      final bare = SellerOrder.fromJson(const {'id': 'b'});
      expect(bare.rework.required, isFalse);
      expect(bare.contactSla.started, isFalse);
      expect(bare.reassignments, isEmpty);
      expect(bare.callFlags.canCreateCall, isFalse);
    });

    test('pick: {order}, yalang\'och va {items}', () {
      expect(
        SellerOrder.pick({
          'order': {'id': 'a'},
        }, 'a')!['id'],
        'a',
      );
      expect(SellerOrder.pick({'id': 'b', 'status': 'paid'}, 'b')!['status'], 'paid');
      expect(
        SellerOrder.pick({
          'items': [
            {'order_id': 'c'},
          ],
        }, 'c')!['order_id'],
        'c',
      );
      expect(SellerOrder.pick({'items': []}, 'x'), isNull);
    });
  });

  group('WorkFileRef', () {
    test('fromJson: matn va obyekt', () {
      expect(WorkFileRef.fromJson(' abc ').id, 'abc');
      final f = WorkFileRef.fromJson({'file_id': 'f1', 'filename': 'a.pdf', 'url': '/x'});
      expect(f.id, 'f1');
      expect(f.name, 'a.pdf');
      expect(f.url, '/x');
    });

    test('uploaded: ichki obyekt va xabar meta', () {
      final f = WorkFileRef.uploaded({
        'message': {
          'id': 'm1',
          'meta': {'file_name': 'b.docx', 'download_url': '/secure-chats/r/messages/m1/file'},
        },
      }, 'fallback.docx');
      expect(f.id, 'm1');
      expect(f.name, 'b.docx');
      expect(f.url, '/secure-chats/r/messages/m1/file');
      expect(
        WorkFileRef.uploaded({
          'file': {'id': 'x'},
        }, 'z.pdf').name,
        'z.pdf',
      );
    });

    test('secureMessage: havola bo\'lmasa xabar fayli yo\'li', () {
      final f = WorkFileRef.secureMessage({'id': 'msg-1', 'meta': {}}, roomId: 'room 1', fallbackName: 'r.pdf');
      expect(f.id, 'msg-1');
      expect(f.name, 'r.pdf');
      expect(f.url, '/secure-chats/room%201/messages/msg-1/file');
    });
  });

  test('WorkDuration birliklari va kalendar', () {
    final d = WorkDuration.fromJson({'duration_value': '2', 'duration_unit': 'soat', 'calendar_type': 'calendar'});
    expect(d.value, 2);
    expect(d.unit, 'hour');
    expect(d.business, isFalse);
    expect(d.known, isTrue);
    expect(WorkDuration.ofRow({}), isNull);
    expect(WorkDuration.ofRow({'value': 0, 'unit': 'day'}), isNull);
    expect(WorkDuration.fromJson({'value': 1, 'unit': 'months', 'calendar': 'working'}).business, isTrue);
  });

  test('SellerCancellationReview: qaror va muhokama xonasi', () {
    final r = SellerCancellationReview.fromJson({
      'review': {
        'id': 'cr-2',
        'order_id': 'mo-3',
        'status': 'resolved',
        'reason': 'Mijoz javob bermayapti',
        'resolution': {'action': 'CONTINUE', 'client_visible_reason': 'Ish davom etadi'},
        'cancellation_chat': {
          'chat': {'room_id': 'disc-1', 'status': 'closed'},
        },
        'service_chat_room_id': 'room-1',
        'created_at': '2026-11-12T10:00:00Z',
      },
    });
    expect(r.id, 'cr-2');
    expect(r.action, 'continue');
    expect(r.clientVisibleReason, 'Ish davom etadi');
    expect(r.discussionRoomId, 'disc-1');
    expect(r.discussionReadOnly, isTrue);
    expect(r.serviceChatRoomId, 'room-1');
    expect(r.resolved, isTrue);
    final open = SellerCancellationReview.fromJson({'id': 'x', 'status': 'open', 'cancellation_chat_room_id': 'd2'});
    expect(open.resolved, isFalse);
    expect(open.discussionRoomId, 'd2');
  });

  test('OrderStartResult: order ichidagi chat va muddat', () {
    final r = OrderStartResult.fromJson({
      'order': {'id': 'mo-1', 'status': 'IN_PROGRESS', 'expected_completed_at': '2026-11-16T10:00:00Z'},
      'chat': {'id': 'room-1', 'read_only': false},
    });
    expect(r.orderId, 'mo-1');
    expect(r.status, 'in_progress');
    expect(r.roomId, 'room-1');
    expect(r.expectedCompletedAt, DateTime.utc(2026, 11, 16, 10));
    expect(OrderStartResult.fromJson({}, orderId: 'z').orderId, 'z');
  });

  test('OrderCompletion: v2 va eski javob', () {
    final c = OrderCompletion.fromJson({
      'status': 'completed',
      'chat_read_only': true,
      'calls_allowed': false,
      'rating': {'deadline_at': '2026-11-13T10:15:00Z'},
    });
    expect(c.status, 'completed');
    expect(c.chatReadOnly, isTrue);
    expect(c.callsAllowed, isFalse);
    expect(c.ratingDeadlineAt, DateTime.utc(2026, 11, 13, 10, 15));
    expect(c.legacy, isFalse);
    final legacy = OrderCompletion.legacyJson({
      'order': {'status': 'DONE'},
    });
    expect(legacy.status, 'done');
    expect(legacy.legacy, isTrue);
    expect(OrderCompletion.fromJson({}).status, 'completed');
  });

  group('BlockingItem.fromError', () {
    test('required_checklist_incomplete: obyektlar va id lar', () {
      final e = ApiError.fromResponse(409, {
        'detail': {
          'code': 'required_checklist_incomplete',
          'blocking_items': [
            {'id': 'i1', 'title': 'Shartnomani o\'qish'},
            {
              'item': {'id': 'i2', 'name': 'Xulosa'},
            },
          ],
        },
      });
      final items = BlockingItem.fromError(e)!;
      expect(items.map((x) => x.id), ['i1', 'i2']);
      expect(items.last.title, 'Xulosa');
      final ids = ApiError.fromResponse(422, {
        'detail': {
          'code': 'required_checklist_incomplete',
          'missing_item_ids': ['a1'],
        },
      });
      expect(BlockingItem.fromError(ids)!.single.id, 'a1');
    });

    test('boshqa xato — null', () {
      expect(BlockingItem.fromError(ApiError.fromResponse(409, {'detail': 'conflict'})), isNull);
      expect(BlockingItem.fromError(Exception('x')), isNull);
    });
  });

  // 2026-11-21 (MOBILE §6, §8): telefon faqat to'langan, faol buyurtmada;
  // javob oynasi daqiqalari.
  group('2026-11-21: telefon va javob oynasi', () {
    test('service_closed — "Xizmat yakunlangach yashirildi", raqam olinmaydi', () {
      final o = SellerOrder.fromJson({
        'id': 'mo-3',
        'status': 'completed',
        'client': {'id': 'c-1', 'name': 'Aziz', 'phone': null, 'phone_visible': false},
        'client_phone': '+998901112233',
        'client_phone_hidden_reason': 'service_closed',
      });
      expect(o.clientPhone, isEmpty);
      expect(o.clientPhoneGate.hidden, isTrue);
      expect(o.clientPhoneGate.closed, isTrue);
      expect(o.clientPhoneGate.waitsForConfirmation, isFalse);
      final l = lookupAppLocalizations(const Locale('uz'));
      expect(ClientPhoneText.textOf(l, phone: o.clientPhone, gate: o.clientPhoneGate), l.sellerWorkPhoneServiceClosed);
      expect(l.sellerWorkPhoneServiceClosed, 'Xizmat yakunlangach yashirildi');
    });

    test('tasdiq kutilmoqda — "Buyurtma tasdiqlangach ochiladi"; boshqa sabab — "Yashirilgan"; ko\'rinsa — yashirilgan raqam', () {
      final l = lookupAppLocalizations(const Locale('uz'));
      const pending = PhoneGate(visible: false, reason: PhoneGate.pendingReason);
      expect(pending.closed, isFalse);
      expect(ClientPhoneText.textOf(l, phone: '', gate: pending), l.sellerWorkPhoneAfterConfirm);
      const other = PhoneGate(visible: false, reason: 'staff_only');
      expect(ClientPhoneText.textOf(l, phone: '', gate: other), l.sellerWorkPhoneHidden);
      const open = PhoneGate(visible: true, reason: '');
      final shown = ClientPhoneText.textOf(l, phone: '+998901234567', gate: open);
      expect(shown, isNot(contains('1234')), reason: 'ekranda doim yashirilgan ko\'rinishda');
      expect(shown, startsWith('+998 90'));
      // Server aytmagan va tasdiqlanmagan — tasdiqdan keyin.
      const unknown = PhoneGate(visible: null, reason: '');
      expect(
        ClientPhoneText.textOf(l, phone: '+998901234567', gate: unknown, cleared: false),
        l.sellerWorkPhoneAfterConfirm,
      );
    });

    test('DocClient: phone_visible false yoki sabab bo\'lsa raqam tashlanadi', () {
      expect(DocClient.fromJson({'id': 'c1', 'name': 'A', 'phone': '+998901112233'}).phone, '+998901112233');
      expect(DocClient.fromJson({'id': 'c1', 'phone': '+998901112233', 'phone_visible': false}).phone, isEmpty);
      expect(
        DocClient.fromJson({'id': 'c1', 'phone': '+998901112233', 'phone_hidden_reason': 'service_closed'}).phone,
        isEmpty,
      );
      expect(
        DocClient.fromJson({
          'id': 'c1',
          'client': {'phone': '+998901112233', 'phone_visible': false},
        }).phone,
        isEmpty,
        reason: 'ichki client da',
      );
      expect(
        DocClient.fromJson({'id': 'c1', 'phone': '+998901112233', 'client_phone_hidden_reason': 'payment_pending'})
            .phone,
        isEmpty,
        reason: 'ota qatorda client_phone_*',
      );
      expect(
        DocClient.fromJson({'id': 'c1', 'phone': '+998901112233', 'phone_visible': true, 'phone_hidden_reason': ''})
            .phone,
        '+998901112233',
      );
    });

    test('responseMinutes: details.seller_response_minutes, keyin tepada; 1..1440', () {
      expect(SellerOrder.fromJson({'id': 'a', 'seller_response_minutes': 45}).responseMinutes, 45);
      expect(
        SellerOrder.fromJson({
          'id': 'a',
          'seller_response_minutes': 45,
          'details': {'seller_response_minutes': 20},
        }).responseMinutes,
        20,
        reason: 'web assignmentOf: details avval',
      );
      expect(SellerOrder.fromJson({'id': 'a', 'seller_response_minutes': '15'}).responseMinutes, 15);
      expect(SellerOrder.fromJson({'id': 'a', 'seller_response_minutes': 0}).responseMinutes, isNull);
      expect(SellerOrder.fromJson({'id': 'a', 'seller_response_minutes': 2000}).responseMinutes, isNull);
      expect(SellerOrder.fromJson({'id': 'a'}).responseMinutes, isNull);
    });
  });
}
