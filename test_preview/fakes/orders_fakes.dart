// Buyurtmalar uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
// Faqat `ordersRepositoryProvider` almashtiriladi: sessiya, socket, prefs va
// router — chaqiruvchida (`base_fakes.dart`). Tarmoqqa hech narsa ketmaydi.
//
// Amallar (bekor qilish, baho, shikoyat, call-markaz tanlovi) xotirada
// bajariladi — sayohatda ekran keyingi holatga o'tadi.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_result_file.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';

/// Ish jarayonida: mutaxassis, ochiq chat, muddat.
const ordersPreviewOrderId = 'ord-progress';

/// Saytda rasmiylashtirilishi kutilayotgan buyurtma — ilovada ko'rsatilmaydi
/// (ro'yxatda yo'q, tafsilot — "Buyurtma topilmadi").
const ordersPreviewPaymentOrderId = 'ord-payment';

/// Rasmiylashtirilgan, mutaxassis javobi kutilmoqda (taymer bilan).
const ordersPreviewAwaitingOrderId = 'ord-awaiting';

/// Yakunlangan: natija matni va fayllar, baholash va shikoyat oynasi ochiq.
const ordersPreviewDoneOrderId = 'ord-done';

/// Call-markaz taklifi: boshqa mutaxassis.
const ordersPreviewResolutionOrderId = 'ord-resolution';

/// Bekor qilingan.
const ordersPreviewCancelledOrderId = 'ord-cancelled';

/// Yangi so'rov: mutaxassisni Tezkor Himoya tanlaydi.
const ordersPreviewRequestOrderId = 'ord-request';

/// Yakunlangan va baholangan.
const ordersPreviewRatedOrderId = 'ord-rated';

/// Qo'shimcha holatlar (faqat tafsilot — ro'yxatda yo'q, [previewExtraOrderRows]):
/// bekor qilish so'rovi ko'rib chiqilmoqda.
const ordersPreviewReviewOrderId = 'ord-review';

/// Ish vaqtincha to'xtatilgan (qo'shimcha kelishuv kutilmoqda).
const ordersPreviewPausedOrderId = 'ord-paused';

/// Buyurtmani operator yopdi.
const ordersPreviewClosedOrderId = 'ord-closed';

/// Natija topshirildi (yakunlanmagan, backend holati — `delivered`).
const ordersPreviewDeliveredOrderId = 'ord-delivered';

/// Ishdagi buyurtmaning xavfsiz chat xonasi ("Chatni ochish" → `Routes.clientChat`).
const ordersPreviewChatRoomId = 'room-418';

/// Yakunlangan buyurtma chati (faqat o'qish uchun).
const ordersPreviewDoneChatRoomId = 'room-377';

/// [loading] — ro'yxat va tafsilot hech qachon kelmaydi (skelet);
/// [empty] — buyurtmalar yo'q.
List<Override> ordersPreviewOverrides({bool loading = false, bool empty = false}) => [
  ordersRepositoryProvider.overrideWithValue(PreviewOrdersRepository(loading: loading, empty: empty)),
];

class PreviewOrdersRepository implements OrdersRepository {
  PreviewOrdersRepository({this.loading = false, this.empty = false});

  final bool loading;
  final bool empty;

  late final List<Map<String, dynamic>> _rows = empty ? [] : previewOrderRows(DateTime.now().toUtc());

  /// Faqat tafsilotda ochiladigan qo'shimcha holatlar (ro'yxat o'zgarmaydi).
  late final List<Map<String, dynamic>> _extra = empty ? [] : previewExtraOrderRows(DateTime.now().toUtc());

  Map<String, dynamic>? _row(String id) {
    for (final r in [..._rows, ..._extra]) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  void _patch(String id, Map<String, dynamic> changes) {
    for (final rows in [_rows, _extra]) {
      final i = rows.indexWhere((r) => r['id'] == id);
      if (i >= 0) rows[i] = {...rows[i], ...changes};
    }
  }

  @override
  Future<OrdersPage> list({required int offset, int limit = OrdersRepository.pageSize}) {
    if (loading) return Completer<OrdersPage>().future;
    final items = offset > 0 ? <MarketOrder>[] : _rows.map((r) => MarketOrder.fromJson(r)).toList();
    return Future.value((items: items, total: items.length, hasMore: false));
  }

  @override
  Future<MarketOrder?> detail(String id) {
    if (loading) return Completer<MarketOrder?>().future;
    final r = _row(id);
    return Future.value(r == null ? null : MarketOrder.fromJson(r));
  }

  @override
  Future<void> cancel(MarketOrder o, String reason) async => _patch(o.id, {'status': 'cancelled', 'can_cancel': false});

  @override
  Future<void> requestCancellationReview(MarketOrder o, String reason) async => _patch(o.id, {
    'status': 'cancellation_review',
    'can_request_cancellation': false,
    'cancellation_review': {
      'id': 'rev-1',
      'status': 'open',
      'reason': reason,
      'requester_role': 'client',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    },
  });

  @override
  Future<void> rate(MarketOrder o, {required int rating, required String comment}) async => _patch(o.id, {
    'status': 'rated',
    'rating': {'value': rating, 'available': false},
  });

  @override
  Future<void> complain(MarketOrder o, String reason) async => _patch(o.id, {
    'complaint': {'available': false, 'submitted': true, 'status': 'submitted'},
  });

  @override
  Future<void> chooseResolution(
    MarketOrder o, {
    required String choice,
    required String reason,
    required String idemKey,
  }) async => _patch(o.id, {
    'status': 'sent_to_seller',
    'resolution': {
      'can_choose': false,
      'offer': {'id': 'off-1', 'status': 'selected', 'selected_choice': choice},
    },
  });

  @override
  Future<DownloadedFile?> downloadResult(OrderResultFile f) async => null;
}

/// Turli holatdagi buyurtmalar (yangisi birinchi). Vaqtlar [now] ga nisbatan —
/// taymerlar sayohatda ham to'g'ri ishlaydi.
List<Map<String, dynamic>> previewOrderRows(DateTime now) {
  String at(Duration d) => now.add(d).toIso8601String();
  return [
    {
      'id': ordersPreviewRequestOrderId,
      'work_id': 'MP-20261120-0533',
      'status': 'new',
      'service_title': 'Kvartira oldi-sotdi shartnomasini tekshirish',
      'can_cancel': true,
      'cancel_url': '/marketplace/me/orders/$ordersPreviewRequestOrderId/cancel',
      'created_at': at(const Duration(minutes: -3)),
      'details': {'preferred_channel': 'chat', 'client_note': "Shartnoma ilova qilinadi, iloji bo'lsa bugun."},
    },
    {
      'id': ordersPreviewAwaitingOrderId,
      'work_id': 'MP-20261114-0511',
      'status': 'sent_to_seller',
      'payment_status': 'paid',
      'service_title': "Da'vo arizasi tayyorlash",
      'lawyer': {'id': 'u-23', 'name': 'Malika Tursunova'},
      'created_at': at(const Duration(minutes: -6)),
      'details': {
        'assignment_status': 'waiting_seller_acceptance',
        'acceptance_deadline_at': at(const Duration(minutes: 24, seconds: 12)),
        'seller_response_minutes': 30,
        'preferred_channel': 'video',
      },
    },
    {
      'id': ordersPreviewPaymentOrderId,
      'work_id': 'MP-20261114-0503',
      'status': 'pending_payment',
      'payment_status': 'pending',
      'service_title': "Mehnat nizosi bo'yicha maslahat",
      'lawyer': {'id': 'u-22', 'name': 'Jasur Karimov', 'phone_visible': false},
      'can_cancel': true,
      'cancel_url': '/marketplace/me/orders/$ordersPreviewPaymentOrderId/cancel',
      'created_at': at(const Duration(minutes: -25)),
      'details': {'preferred_channel': 'audio', 'preferred_time': 'Bugun, 18:00–20:00'},
    },
    {
      'id': ordersPreviewResolutionOrderId,
      'work_id': 'MP-20261114-0520',
      'status': 'resolution_required',
      'payment_status': 'paid',
      'service_title': 'Biznes shartnomasini tuzish',
      'lawyer': {'id': 'u-29', 'name': 'Avvalgi Ijrochi'},
      'created_at': at(const Duration(hours: -1)),
      'resolution': {
        'can_choose': true,
        'offer': {
          'id': 'off-1',
          'status': 'pending_client_choice',
          'options': ['reassign'],
          'deadline_at': at(const Duration(minutes: 27, seconds: 40)),
          'message': 'Tanlangan advokat bugun sud majlisida band. Qanday davom etamiz?',
        },
      },
    },
    {
      'id': ordersPreviewOrderId,
      'work_id': 'MP-20261112-0418',
      'status': 'in_progress',
      'payment_status': 'paid',
      'service_title': 'Ijara shartnomasini tekshirish va huquqiy xulosa',
      'lawyer': {'id': 'u-21', 'name': 'Dilnoza Rahimova', 'phone': '+998901234567', 'phone_visible': true},
      'can_start_chat': true,
      'contact_unlocked': true,
      'secure_chat_room_id': ordersPreviewChatRoomId,
      'can_cancel': false,
      'can_request_cancellation': true,
      'cancellation_review_url': '/marketplace/orders/$ordersPreviewOrderId/cancellation-review',
      'created_at': at(const Duration(days: -2)),
      'started_at': at(const Duration(days: -2, hours: 2)),
      'expected_completed_at': at(const Duration(days: 2, hours: 4)),
      'details': {
        'client_note': "Shartnomadagi jarima va muddatni uzaytirish bandlarini alohida ko'rib chiqing.",
        'preferred_channel': 'chat',
        'contact_speed': 'within_1_hour',
        'contact_speed_label': '1 soat ichida',
      },
    },
    {
      'id': ordersPreviewDoneOrderId,
      'work_id': 'MP-20261110-0377',
      'status': 'completed',
      'payment_status': 'paid',
      'service_title': "Oilaviy nizo bo'yicha huquqiy xulosa",
      'lawyer': {'id': 'u-24', 'name': 'Aziza Nazarova'},
      'result_text':
          "Hujjatlar o'rganildi: aliment undirish uchun sudga murojaat qilish asosli. Xulosada da'vo "
          "arizasi namunasi va kerakli hujjatlar ro'yxati keltirilgan.",
      'result_files': [
        {
          'file_name': 'Huquqiy_xulosa.pdf',
          'download_url': '/marketplace/me/orders/$ordersPreviewDoneOrderId/result-files/f1',
        },
        {
          'file_name': "Da'vo_arizasi_namunasi.docx",
          'download_url': '/marketplace/me/orders/$ordersPreviewDoneOrderId/result-files/f2',
        },
      ],
      'rating': {'available': true, 'remaining_seconds': 660},
      'complaint': {
        'available': true,
        'submitted': false,
        'deadline_at': at(const Duration(minutes: 11)),
        'url': '/marketplace/me/orders/$ordersPreviewDoneOrderId/complaint',
      },
      'rating_url': '/marketplace/me/orders/$ordersPreviewDoneOrderId/rating',
      'chat_read_only': true,
      'secure_chat_room_id': ordersPreviewDoneChatRoomId,
      'created_at': at(const Duration(days: -4)),
      'started_at': at(const Duration(days: -4, hours: 1)),
      'completed_at': at(const Duration(minutes: -4)),
    },
    {
      'id': ordersPreviewRatedOrderId,
      'work_id': 'MP-20261103-0144',
      'status': 'rated',
      'payment_status': 'paid',
      'service_title': 'Ishonchnoma loyihasini tayyorlash',
      'lawyer': {'id': 'u-25', 'name': 'Nodira Saidova'},
      'rating': {'value': 5, 'available': false},
      'chat_read_only': true,
      'secure_chat_room_id': 'room-144',
      'created_at': at(const Duration(days: -17)),
      'started_at': at(const Duration(days: -17, hours: 2)),
      'completed_at': at(const Duration(days: -16)),
    },
    {
      'id': ordersPreviewCancelledOrderId,
      'work_id': 'MP-20261101-0102',
      'status': 'cancelled',
      'payment_status': 'cancelled',
      'service_title': 'Meros hujjatlarini rasmiylashtirish',
      'created_at': at(const Duration(days: -13)),
    },
  ];
}

/// Ro'yxatda yo'q, faqat tafsilotda ochiladigan holatlar (ko'rinish va
/// joylashuv testlari uchun): bekor qilish so'rovi, vaqtincha to'xtatilgan
/// ish, operator yopgan buyurtma va topshirilgan natija.
List<Map<String, dynamic>> previewExtraOrderRows(DateTime now) {
  String at(Duration d) => now.add(d).toIso8601String();
  return [
    {
      'id': ordersPreviewReviewOrderId,
      'work_id': 'MP-20261115-0612',
      'status': 'cancellation_review',
      'payment_status': 'paid',
      'service_title': 'Mehnat shartnomasini tekshirish',
      'lawyer': {'id': 'u-41', 'name': 'Shahnoza Yusupova'},
      'can_start_chat': true,
      'contact_unlocked': true,
      'secure_chat_room_id': 'room-612',
      'cancellation_review': {
        'id': 'rev-9',
        'status': 'open',
        'reason': 'Mutaxassis javob bermayapti',
        'requester_role': 'client',
        'created_at': at(const Duration(hours: -3)),
      },
      'created_at': at(const Duration(days: -3)),
      'started_at': at(const Duration(days: -3, hours: 2)),
      'expected_completed_at': at(const Duration(days: 1)),
    },
    {
      'id': ordersPreviewPausedOrderId,
      'work_id': 'MP-20261116-0655',
      'status': 'in_progress',
      'payment_status': 'paid',
      'service_title': "Qarz undirish bo'yicha talabnoma",
      'lawyer': {'id': 'u-42', 'name': 'Bekzod Toshmatov'},
      'can_start_chat': true,
      'contact_unlocked': true,
      'secure_chat_room_id': 'room-655',
      // Backend yozuvi: ochiq qo'shimcha kelishuv — ish vaqtincha to'xtagan.
      'additional_payment_request': {'id': 'ap-1', 'status': 'pending'},
      'created_at': at(const Duration(days: -1)),
      'started_at': at(const Duration(hours: -20)),
      'expected_completed_at': at(const Duration(days: 2)),
    },
    {
      'id': ordersPreviewClosedOrderId,
      'work_id': 'MP-20261113-0588',
      'status': 'refund_pending',
      'payment_status': 'paid',
      'service_title': 'Biznes shartnomasini tuzish',
      'created_at': at(const Duration(days: -2)),
      'resolution': {
        'can_choose': false,
        'offer': {'id': 'off-2', 'status': 'selected', 'selected_choice': 'refund'},
        'refund': {'status': 'processing', 'updated_at': at(const Duration(hours: -1))},
      },
    },
    {
      'id': ordersPreviewDeliveredOrderId,
      'work_id': 'MP-20261117-0701',
      'status': 'delivered',
      'payment_status': 'paid',
      'service_title': "Ijara shartnomasi bo'yicha huquqiy xulosa",
      'lawyer': {'id': 'u-45', 'name': 'Kamola Ergasheva'},
      'can_start_chat': true,
      'contact_unlocked': true,
      'secure_chat_room_id': 'room-701',
      'created_at': at(const Duration(days: -3)),
      'started_at': at(const Duration(days: -3, hours: 1)),
      'expected_completed_at': at(const Duration(days: 1)),
    },
  ];
}
