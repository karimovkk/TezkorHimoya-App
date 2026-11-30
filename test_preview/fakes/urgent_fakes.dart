// Tezkor advokat uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
//
// Faqat bo'limning o'z repozitoriysi almashtiriladi — sessiya, socket,
// router va sozlamalar `base_fakes.dart` da (bitta ProviderScope ichida
// birga ishlaydi). Tarmoqqa hech narsa ketmaydi; yaratish, bekor qilish va
// baholash xotirada bajariladi.
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';

/// Uchrashuv ketyapti (express, navbatchi advokat bilan audio qo'ng'iroq).
const urgentPreviewRequestId = 'urg-live';

/// Navbatda (YTH, bo'sh navbatchi advokat kutilmoqda).
const urgentPreviewWaitingRequestId = 'urg-wait';

/// Yakunlangan, natija va ochiq baholash oynasi bilan.
const urgentPreviewCompletedRequestId = 'urg-done';

/// Rejalashtirilgan guruh ikkinchi fikr.
const urgentPreviewScheduledRequestId = 'urg-group';

/// Bekor qilingan chat konsultatsiya.
const urgentPreviewCancelledRequestId = 'urg-old';

/// Buyurtma formasi uchun xizmat turi (`Routes.urgentNew(...)`).
const urgentPreviewFormKind = 'express_video_consultation';

/// docs/backend_samples/urgent-advokat_catalog.json (production javobi).
const _catalogJson = '''
{"module":"urgent_advokat","title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","title":"Advokat bilan videokonsultatsiya","delivery":"callcenter_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"ordinary"},{"key":"express_video_consultation","title":"Express videokonsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","title":"YTX bo'yicha huquqiy konsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","title":"Chat orqali konsultatsiya","delivery":"callcenter_pool","meeting_minutes":0,"supports_chat":true,"supports_files":true,"supports_voice":true},{"key":"second_opinion_single","title":"Ikkinchi fikr - yakka advokat","delivery":"callcenter_pool","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","title":"Ikkinchi fikr - advokatlar guruhi","delivery":"callcenter_operator_schedules_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

const _lifecycleFinal = ['completed', 'cancelled', 'expired'];

/// Xotiradagi soxta Tezkor advokat API'si. Vaqtlar "hozir"ga nisbatan.
class PreviewUrgentApi implements UrgentApi {
  PreviewUrgentApi() : _records = _seed(DateTime.now().toUtc());

  final List<Map<String, dynamic>> _records;

  static String _at(DateTime t) => t.toIso8601String();

  static Map<String, dynamic> _history(List<(String, DateTime)> items) => {
    'status_history': [
      for (final (to, at) in items) {'to': to, 'changed_at': _at(at)},
    ],
  };

  static List<Map<String, dynamic>> _seed(DateTime now) => [
    {
      'id': urgentPreviewRequestId,
      'work_id': 'LGT-20261114-7F3A21C9',
      'service_kind': 'express_video_consultation',
      'status': 'meeting_active',
      'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
      'assigned_lawyer': {'id': 'u-adv-1', 'name': 'Dilshod Rahimov'},
      'lifecycle': {
        'next_statuses': ['completed', 'cancelled'],
        'final_statuses': _lifecycleFinal,
      },
      'created_at': _at(now.subtract(const Duration(minutes: 12))),
      'payload': {
        'need':
            "Ish joyimda kutilmagan tekshiruv o'tkazilmoqda, hujjatlar va telefonni talab qilishyapti. "
            'Qanday harakat qilishim kerak?',
        'directions': ['mamuriy', 'mehnat'],
        'secure_chat_room_id': 'room-live',
        'call_id': 'call-live',
        'call_status': 'active',
        'call_channel': 'audio',
        'assignment_mode': 'direct_on_duty_call',
        'immediate_call': true,
        'meeting_minutes': 30,
        ..._history([
          ('open_pool', now.subtract(const Duration(minutes: 12))),
          ('claimed', now.subtract(const Duration(minutes: 11))),
          ('meeting_active', now.subtract(const Duration(minutes: 10))),
        ]),
      },
    },
    {
      'id': urgentPreviewWaitingRequestId,
      'work_id': 'LGT-20261114-2B9D04E1',
      'service_kind': 'traffic_accident_consultation',
      'status': 'open_pool',
      'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
      'lifecycle': {
        'next_statuses': ['claimed', 'cancelled'],
        'final_statuses': _lifecycleFinal,
      },
      'created_at': _at(now.subtract(const Duration(minutes: 3))),
      'payload': {
        'need':
            "Chorrahada yengil to'qnashuv bo'ldi. Ikkinchi haydovchi aybni tan olmayapti, "
            'YPX inspektorini kutyapmiz.',
        'assignment_mode': 'direct_on_duty_call',
        'immediate_call': true,
        'meeting_minutes': 30,
        ..._history([('open_pool', now.subtract(const Duration(minutes: 3)))]),
      },
    },
    {
      'id': urgentPreviewScheduledRequestId,
      'work_id': 'LGT-20261113-91C0AA54',
      'service_kind': 'second_opinion_group',
      'status': 'scheduled',
      'requested_lawyer_count': 3,
      'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
      'group_lawyers': [
        {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
        {'id': 'u-adv-3', 'name': 'Jasur Karimov'},
        {'id': 'u-adv-4', 'name': 'Nodira Saidova'},
      ],
      'lifecycle': {
        'next_statuses': ['in_progress', 'cancelled'],
        'final_statuses': _lifecycleFinal,
      },
      'created_at': _at(now.subtract(const Duration(hours: 20))),
      'payload': {
        'need':
            "Ijara shartnomasi bo'yicha sud qarori chiqdi. Apellyatsiyaga borish kerakmi — "
            'bir necha advokat fikrini bilmoqchiman.',
        'directions': ['fuqarolik'],
        'channel': 'video',
        'scheduled_at': _at(DateTime.utc(now.year, now.month, now.day + 1, 10)),
        'meeting_minutes': 30,
        'secure_chat_room_id': 'room-group',
        ..._history([
          ('open_pool', now.subtract(const Duration(hours: 20))),
          ('claimed', now.subtract(const Duration(hours: 19))),
          ('scheduled', now.subtract(const Duration(hours: 18))),
        ]),
      },
    },
    {
      'id': urgentPreviewCompletedRequestId,
      'work_id': 'LGT-20261113-5E77B0D2',
      'service_kind': 'video_consultation',
      'status': 'completed',
      'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
      'assigned_lawyer': {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
      'lifecycle': {'next_statuses': <String>[], 'final_statuses': _lifecycleFinal},
      'rating': {
        'available': true,
        'submitted': false,
        'deadline_at': _at(now.add(const Duration(minutes: 11, seconds: 24))),
        'remaining_seconds': 684,
      },
      'created_at': _at(now.subtract(const Duration(hours: 2))),
      'payload': {
        'need': "Ishdan asossiz bo'shatishdi, oxirgi oylik ham to'lanmadi. Nima qilsam bo'ladi?",
        'directions': ['mehnat'],
        'channel': 'video',
        'call_channel': 'video',
        'call_status': 'ended',
        'meeting_call_id': 'call-done',
        'secure_chat_room_id': 'room-done',
        'meeting_minutes': 30,
        'result_summary':
            "Bo'shatish buyrug'i mehnat kodeksi talablariga mos emas. Ish beruvchiga "
            "yozma talabnoma yuborish va 1 oy ichida sudga murojaat qilish tavsiya etildi.",
        'next_action': 'Talabnomani 3 kun ichida yuboring',
        'result_files': ['/uploads/urgent/xulosa.pdf', '/uploads/urgent/talabnoma_namuna.docx'],
        'completed_at': _at(now.subtract(const Duration(minutes: 4))),
        ..._history([
          ('open_pool', now.subtract(const Duration(hours: 2))),
          ('claimed', now.subtract(const Duration(minutes: 110))),
          ('meeting_active', now.subtract(const Duration(minutes: 40))),
          ('completed', now.subtract(const Duration(minutes: 4))),
        ]),
      },
    },
    {
      'id': urgentPreviewCancelledRequestId,
      'work_id': 'LGT-20261111-0C4F19B8',
      'service_kind': 'chat_consultation',
      'status': 'cancelled',
      'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
      'lifecycle': {'next_statuses': <String>[], 'final_statuses': _lifecycleFinal},
      'created_at': _at(now.subtract(const Duration(days: 3))),
      'payload': {
        'need': "Qo'shni bilan yer chegarasi bo'yicha kelishmovchilik.",
        'directions': ['fuqarolik'],
        'channel': 'chat',
        'cancel_reason': "Muammo kelishuv yo'li bilan hal bo'ldi",
        'cancelled_at': _at(now.subtract(const Duration(days: 3, hours: -1))),
        ..._history([
          ('open_pool', now.subtract(const Duration(days: 3))),
          ('cancelled', now.subtract(const Duration(days: 3, hours: -1))),
        ]),
      },
    },
  ];

  Map<String, dynamic>? _find(String id) {
    for (final r in _records) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  @override
  Future<dynamic> catalog() async => jsonDecode(_catalogJson);

  @override
  Future<dynamic> mine() async => {'items': _records};

  @override
  Future<dynamic> request(String id) async => _find(id) ?? (throw ApiError(404));

  @override
  Future<dynamic> cancel(String id, String reason) async {
    final r = _find(id) ?? (throw ApiError(404));
    r['status'] = 'cancelled';
    r['lifecycle'] = {'next_statuses': <String>[], 'final_statuses': _lifecycleFinal};
    final payload = Map<String, dynamic>.from(r['payload'] as Map);
    payload['cancel_reason'] = reason;
    r['payload'] = payload;
    return r;
  }

  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) async {
    final r = _find(id) ?? (throw ApiError(404));
    r['rating'] = {'available': false, 'submitted': true, 'value': body['rating']};
    return <String, dynamic>{};
  }

  /// Ko'rinishda haqiqiy LiveKit ulanishi yo'q.
  @override
  Future<dynamic> joinToken(String roomId, String callId) async => throw ApiError(503);

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) async => throw ApiError(404);
}

/// Tezkor advokat bo'limining soxta holati (faqat repozitoriy).
List<Override> urgentPreviewOverrides() => [
  urgentRepositoryProvider.overrideWithValue(UrgentRepository(PreviewUrgentApi())),
];
