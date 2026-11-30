import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';

/// `GET /marketplace/me/orders/{id}` — mijoz ko'rinishidagi boy shakl.
Map<String, dynamic> _rich() => {
  'id': 'ord-1',
  'work_id': 'MP-20261110-AB12CD34',
  'status': 'In_Progress',
  'payment': {'id': 'st-1', 'status': 'paid', 'target_type': 'marketplace_order'},
  'service_title': '_Shartnomani tekshirish.',
  'details': {
    'client_note': '  Shartnoma 5 bet ',
    'preferred_channel': 'Chat',
    'preferred_time': 'kechqurun',
    'contact_speed': 'within_1_hour',
    'contact_speed_label': '1 soat ichida',
    'assignment_status': 'accepted',
    'acceptance_deadline_at': '2026-11-10T10:30:00Z',
    'client_status_message': 'Mutaxassis ishlamoqda',
    'started_at': '2026-11-10T11:00:00Z',
    'expected_completed_at': '2026-11-12T11:00:00Z',
  },
  'lawyer': {'id': 'u-9', 'name': 'Aliyev Vali', 'phone': '+998901234567', 'phone_visible': true},
  'chat_url': '/secure-chats/room-77/messages',
  'can_start_chat': true,
  'contact_unlocked': true,
  'can_cancel': false,
  'cancel_url': '/marketplace/me/orders/ord-1/cancel',
  'can_request_cancellation': true,
  'actions': {
    'cancellation_review': {'url': '/marketplace/orders/ord-1/cancellation-review'},
    'start': 'javascript:alert(1)',
  },
  'rating_url': '/marketplace/me/orders/ord-1/rating',
  'created_at': '2026-11-10T09:00:00Z',
};

void main() {
  test('reads the rich detail shape', () {
    final o = MarketOrder.fromJson(_rich());
    expect(o.id, 'ord-1');
    expect(o.workId, 'MP-20261110-AB12CD34');
    expect(o.status, 'in_progress');
    // Rasmiylashtirish holati ichki yozuvdan ham o'qiladi.
    expect(o.settlement, 'paid');
    expect(o.serviceTitle, 'Shartnomani tekshirish');
    expect(o.title, 'Shartnomani tekshirish');
    expect(o.note, 'Shartnoma 5 bet');
    expect(o.preferredChannel, 'chat');
    expect(o.preferredTime, 'kechqurun');
    expect(o.contactSpeed, 'within_1_hour');
    expect(o.contactSpeedLabel, '1 soat ichida');
    expect(o.lawyerName, 'Aliyev Vali');
    expect(o.lawyerPhone, '+998901234567');
    expect(o.lawyerPhoneVisible, isTrue);
    expect(o.lawyerUserId, 'u-9');
    expect(o.roomId, 'room-77');
    expect(o.canStartChat, isTrue);
    // `cancel_url` bor, lekin `can_cancel: false`.
    expect(o.canCancel, isFalse);
    expect(o.explicitCancel, isTrue);
    expect(o.canRequestCancellation, isTrue);
    expect(o.urls.cancellationReview, '/marketplace/orders/ord-1/cancellation-review');
    // Sxemasi noto'g'ri havola olinmaydi.
    expect(o.urls.start, '');
    expect(o.ratingUrl, '/marketplace/me/orders/ord-1/rating');
    expect(o.assignment?.status, 'accepted');
    expect(o.assignment?.deadlineAt, DateTime.utc(2026, 11, 10, 10, 30));
    expect(o.clientMessage, 'Mutaxassis ishlamoqda');
    expect(o.stageStatus, '');
    expect(o.paused, isFalse);
    expect(o.startedAt, DateTime.utc(2026, 11, 10, 11));
    expect(o.expectedCompletedAt, DateTime.utc(2026, 11, 12, 11));
    expect(o.chatReadOnly, isFalse);
    expect(o.createdAt, DateTime.utc(2026, 11, 10, 9));
  });

  test('fallback keys and gates', () {
    final o = MarketOrder.fromJson({
      'order_id': 'ord-2',
      'status': 'completed',
      'payment_status': 'PAID',
      'details': {'service_title': 'Maslahat', 'secure_chat_room_id': 'room-2', 'client_status': 'done'},
      'lawyer_name': 'Karimov',
      'lawyer_phone': '+998935554433',
      'lawyer': {'phone_hidden_reason': 'payment_pending'},
      'can_start_chat': true,
      'contact_unlocked': false,
      'actions': {'cancel': '/marketplace/me/orders/ord-2/cancel'},
      'result': {
        'text': 'Xulosa tayyor',
        'files': [
          {'id': 'f-1', 'name': 'xulosa.pdf', 'url': '/secure-chats/room-2/files/f-1'},
          {'id': 'f-2'},
        ],
      },
      'package_snapshot': {'title': 'Standart'},
    });
    expect(o.id, 'ord-2');
    expect(o.settlement, 'paid');
    expect(o.serviceTitle, 'Maslahat');
    expect(o.roomId, 'room-2');
    // Kontakt ochilmagan (`contact_unlocked: false`) — chat yopiq.
    expect(o.canStartChat, isFalse);
    // Yakunlangan buyurtma chati faqat o'qish uchun.
    expect(o.chatReadOnly, isTrue);
    // Telefon sabab bilan yashirilgan; rasmiylashtirishgacha — neytral `not_yet`.
    expect(o.lawyerPhone, '');
    expect(o.lawyerPhoneVisible, isFalse);
    expect(o.lawyerPhoneHiddenReason, 'not_yet');
    // `can_cancel` yo'q — havola bo'lsa, ruxsat; lekin aniq emas.
    expect(o.canCancel, isTrue);
    expect(o.explicitCancel, isFalse);
    expect(o.canRequestCancellation, isNull);
    expect(o.resultText, 'Xulosa tayyor');
    expect(o.resultFiles, hasLength(1));
    expect(o.resultFiles.single.fileName, 'xulosa.pdf');
    expect(o.resultFiles.single.downloadUrl, '/secure-chats/room-2/files/f-1');
    expect(o.packageTitle, 'Standart');
    expect(o.clientStatus, 'done');
    expect(o.isDone, isTrue);
  });

  test('waiting replacement hides the seller', () {
    final o = MarketOrder.fromJson({
      'id': 'ord-3',
      'status': 'sent_to_seller',
      'payment_status': 'paid',
      'waiting_replacement_acceptance': true,
      'lawyer': {'id': 'u-1', 'name': 'Old Seller', 'phone': '+998901112233', 'phone_visible': true},
      'reassignment_history': [
        {'id': 'r-1'},
      ],
    });
    expect(o.waitingReplacement, isTrue);
    expect(o.lawyerName, '');
    expect(o.lawyerPhone, '');
    expect(o.lawyerUserId, '');
    expect(o.reassignmentCount, 1);
  });

  test('chat_url gate: an empty chat_url closes the chat', () {
    final o = MarketOrder.fromJson({
      'id': 'ord-4',
      'status': 'paid',
      'secure_chat_room_id': 'room-4',
      'can_start_chat': true,
      'chat_url': '',
    });
    expect(o.roomId, 'room-4');
    expect(o.canStartChat, isFalse);
  });

  test('work paused by an open extra agreement; the first stage waits for the specialist', () {
    final o = MarketOrder.fromJson({
      'id': 'ord-5',
      'status': 'waiting_payment',
      'payment': {
        'status': 'awaiting_seller_acceptance',
        'amount': 30000,
        'provider_payload': {'stage': 'advance'},
      },
      'additional_payment_requests': [
        {'id': 's-1', 'status': 'paid'},
        {'id': 's-2', 'status': 'pending_payment'},
      ],
    });
    expect(o.paused, isTrue);
    expect(o.stageStatus, 'awaiting_seller_acceptance');
  });

  test('a settled order waiting on an extra agreement (details object) is paused; a closed one is not', () {
    final open = MarketOrder.fromJson({
      'id': 'ord-6',
      'status': 'in_progress',
      'payment_status': 'paid',
      'details': {
        'additional_payment_request': {
          'id': 'ap-6',
          'payload': {'status': 'pending_payment'},
        },
      },
    });
    expect(open.paused, isTrue);
    final closed = MarketOrder.fromJson({
      'id': 'ord-7',
      'status': 'in_progress',
      'payment_status': 'paid',
      'additional_payment': {'id': 'ap-7', 'status': 'approved'},
    });
    expect(closed.paused, isFalse);
  });

  test('backend and operator texts about settlement are dropped; plain texts stay', () {
    final o = MarketOrder.fromJson({
      'id': 'ord-8',
      'status': 'resolution_required',
      'details': {'client_status_message': "To'lov tasdiqlandi. Mutaxassis tanlanmoqda."},
      'resolution': {
        'can_choose': true,
        'offer': {'id': 'off', 'status': 'pending_client_choice', 'message': 'Pulni qaytaramiz yoki boshqa advokat'},
      },
      'cancellation_review': {'id': 'r', 'status': 'resolved', 'client_visible_reason': 'Ish davom etadi'},
    });
    expect(o.clientMessage, '');
    expect(o.resolution!.offer!.message, '');
    expect(o.cancellationReview!.clientVisibleReason, 'Ish davom etadi');
    expect(
      MarketOrder.fromJson({'id': 'x', 'client_status_message': 'Mutaxassis ishlamoqda'}).clientMessage,
      'Mutaxassis ishlamoqda',
    );
  });
}
