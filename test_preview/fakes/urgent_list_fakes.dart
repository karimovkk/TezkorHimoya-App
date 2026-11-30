// "Mening so'rovlarim" uchun soxta ma'lumot (ko'rinish va joylashuv testi):
// `urgent_fakes.dart` dagi 5 ta so'rov (jonli qo'ng'iroq, qidirilmoqda, guruh
// uchrashuvi belgilangan, baholash oynasi ochiq, bekor qilingan) va yana 3 ta:
// advokat olgan chat konsultatsiya (chat ochiq), baholangan va muddati o'tgan.
// Tarmoqqa hech narsa ketmaydi.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';

import 'urgent_fakes.dart';

/// Advokat olgan chat konsultatsiya: xavfsiz chat ochiq.
const urgentListChatRequestId = 'urg-chat';

/// Yakunlangan va baholangan (5 yulduz).
const urgentListRatedRequestId = 'urg-rated';

/// Muddati o'tgan ikkinchi fikr (advokat topilmagan).
const urgentListExpiredRequestId = 'urg-expired';

const _final = ['completed', 'cancelled', 'expired'];

String _at(DateTime t) => t.toIso8601String();

List<Map<String, dynamic>> _extra(DateTime now) => [
  {
    'id': urgentListChatRequestId,
    'work_id': 'LGT-20261120-A41C77E2',
    'service_kind': 'chat_consultation',
    'status': 'claimed',
    'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
    'assigned_lawyer': {'id': 'u-adv-3', 'name': 'Jasur Karimov'},
    'lifecycle': {
      'next_statuses': ['in_progress', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(now.subtract(const Duration(minutes: 50))),
    'payload': {
      'need': "Ijara shartnomasini muddatidan oldin bekor qilmoqchiman. Depozitni qaytarishadimi?",
      'directions': ['fuqarolik'],
      'channel': 'chat',
      'secure_chat_room_id': 'room-chat',
      'status_history': [
        {'to': 'open_pool', 'changed_at': _at(now.subtract(const Duration(minutes: 50)))},
        {'to': 'claimed', 'changed_at': _at(now.subtract(const Duration(minutes: 41)))},
      ],
    },
  },
  {
    'id': urgentListRatedRequestId,
    'work_id': 'LGT-20261118-3D90F1A7',
    'service_kind': 'video_consultation',
    'status': 'completed',
    'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
    'assigned_lawyer': {'id': 'u-adv-4', 'name': 'Nodira Saidova'},
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'rating': {'available': false, 'submitted': true, 'value': 5, 'closed_reason': 'submitted'},
    'created_at': _at(now.subtract(const Duration(days: 2, hours: 3))),
    'payload': {
      'need': "Mehnat shartnomasini imzolashdan oldin tekshirib bersangiz.",
      'directions': ['mehnat'],
      'channel': 'video',
      'call_channel': 'video',
      'call_status': 'ended',
      'meeting_call_id': 'call-rated',
      'secure_chat_room_id': 'room-rated',
      'completed_at': _at(now.subtract(const Duration(days: 2))),
    },
  },
  {
    'id': urgentListExpiredRequestId,
    'work_id': 'LGT-20261116-77B2C0D9',
    'service_kind': 'second_opinion_single',
    'status': 'expired',
    'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'created_at': _at(now.subtract(const Duration(days: 4))),
    'payload': {
      'need': "Sud qarori bo'yicha ikkinchi fikr kerak.",
      'directions': ['fuqarolik'],
      'channel': 'video',
      'status_history': [
        {'to': 'open_pool', 'changed_at': _at(now.subtract(const Duration(days: 4)))},
        {'to': 'expired', 'changed_at': _at(now.subtract(const Duration(days: 3, hours: 20)))},
      ],
    },
  },
];

/// `urgent_fakes.dart` dagi API va yana 3 ta so'rov. [empty] — so'rovlar yo'q;
/// [closedOnly] — faqat yopilganlar (yakunlangan, bekor qilingan, muddati o'tgan).
class PreviewUrgentListApi extends PreviewUrgentApi {
  PreviewUrgentListApi({this.empty = false, this.closedOnly = false}) : _more = _extra(DateTime.now().toUtc());

  final bool empty;
  final bool closedOnly;
  final List<Map<String, dynamic>> _more;

  @override
  Future<dynamic> mine() async {
    if (empty) return {'items': const <Map<String, dynamic>>[]};
    final base = (await super.mine() as Map)['items'] as List;
    // Backend kabi: yangilari oldin (chat konsultatsiya — guruh uchrashuvidan keyin yuborilgan).
    final all = [...base.take(2), _more[0], ...base.skip(2), ..._more.skip(1)];
    return {
      'items': [
        for (final r in all)
          if (!closedOnly || _final.contains((r as Map)['status'])) r,
      ],
    };
  }

  @override
  Future<dynamic> request(String id) async {
    for (final r in _more) {
      if (r['id'] == id) return r;
    }
    return super.request(id);
  }
}

/// "Mening so'rovlarim"ning soxta holati (faqat repozitoriy).
List<Override> urgentListPreviewOverrides({bool empty = false, bool closedOnly = false}) => [
  urgentRepositoryProvider.overrideWithValue(
    UrgentRepository(PreviewUrgentListApi(empty: empty, closedOnly: closedOnly)),
  ),
];
