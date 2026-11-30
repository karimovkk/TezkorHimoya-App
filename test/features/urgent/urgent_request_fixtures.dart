// So'rov sahifasi testlari uchun umumiy narsalar (test emas): har holatdagi
// soxta yozuvlar, xotiradagi soxta backend (bekor qilish, baho, fayl va
// qo'ng'iroq chaqiruvlarini yozib oladi; tarmoq yo'q) va sahifani haqiqiy
// yo'llar bilan ochadigan qobiq.
import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_request_detail_screen.dart';

import '../../../test_preview/preview_harness.dart' show previewLocale;
import 'urgent_live_fakes.dart';

/// Testlardagi "hozir" (`UrgentCaseCard.debugClock`).
final urgentPageNow = DateTime.utc(2026, 11, 20, 12);

String _at(Duration d) => urgentPageNow.add(d).toIso8601String();

const _final = ['completed', 'cancelled', 'expired'];
const _client = {'id': 'u-client', 'name': 'Aziz Karimov'};

Map<String, dynamic> _history(List<(String, Duration)> items) => {
  'status_history': [
    for (final (to, d) in items) {'to': to, 'changed_at': _at(d)},
  ],
};

/// Yozuvlar id'lari (har holat).
abstract final class UrgentPageIds {
  /// YTH — darhol xizmat navbatda (3 daqiqa).
  static const searching = 'u-search';

  /// Videokonsultatsiya — advokat oldi.
  static const accepted = 'u-accept';

  /// Yakka ikkinchi fikr — uchrashuv belgilandi.
  static const scheduled = 'u-sched';

  /// Guruh ikkinchi fikr — 3 advokat, uchrashuv belgilandi.
  static const group = 'u-group';

  /// Shoshilinch — audio qo'ng'iroq davom etmoqda (operator yaratgan, fayl va ovozli xabar bilan).
  static const live = 'u-live';

  /// Videokonsultatsiya — video qo'ng'iroq qilinmoqda.
  static const liveVideo = 'u-live-video';

  /// Uchrashuv holati, qo'ng'iroq tugagan.
  static const ended = 'u-ended';

  /// Chat konsultatsiya jarayonda.
  static const working = 'u-work';

  /// Yakunlangan, natija va baholash oynasi (10 daqiqa qoldi).
  static const done = 'u-done';

  /// Yakunlangan va baholangan (5).
  static const rated = 'u-rated';

  /// Bekor qilingan (sabab bilan).
  static const cancelled = 'u-cancel';

  /// Muddati o'tgan (sababsiz).
  static const expired = 'u-expired';

  /// Juda uzun raqam va 7 advokatli guruh.
  static const longId = 'u-long';

  static const all = [
    searching,
    accepted,
    scheduled,
    group,
    live,
    liveVideo,
    ended,
    working,
    done,
    rated,
    cancelled,
    expired,
    longId,
  ];
}

/// Har holatdagi yozuvlar (har chaqiruvda yangi nusxa).
List<Map<String, dynamic>> urgentPageRows() => [
  {
    'id': UrgentPageIds.searching,
    'work_id': 'LGT-20261114-2B9D04E1',
    'service_kind': 'traffic_accident_consultation',
    'status': 'open_pool',
    'client': _client,
    'lifecycle': {
      'next_statuses': ['claimed', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(minutes: -3)),
    'payload': {
      'need': "Chorrahada yengil to'qnashuv bo'ldi. Ikkinchi haydovchi aybni tan olmayapti.",
      'assignment_mode': 'direct_on_duty_call',
      'immediate_call': true,
      'meeting_minutes': 30,
      ..._history([('open_pool', const Duration(minutes: -3))]),
    },
  },
  {
    'id': UrgentPageIds.accepted,
    'work_id': 'LGT-20261120-1A2B3C4D',
    'service_kind': 'video_consultation',
    'status': 'claimed',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-1', 'name': 'Dilshod Rahimov'},
    'lifecycle': {
      'next_statuses': ['scheduled', 'in_progress', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(minutes: -40)),
    'payload': {
      'need': "Ishdan asossiz bo'shatishdi, oxirgi oylik ham to'lanmadi.",
      'directions': ['mehnat'],
      'channel': 'video',
      'secure_chat_room_id': 'room-accept',
      'meeting_minutes': 30,
      ..._history([('open_pool', const Duration(minutes: -40)), ('claimed', const Duration(minutes: -25))]),
    },
  },
  {
    'id': UrgentPageIds.scheduled,
    'work_id': 'LGT-20261119-77AA0B12',
    'service_kind': 'second_opinion_single',
    'status': 'scheduled',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
    'lifecycle': {
      'next_statuses': ['in_progress', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(hours: -20)),
    'payload': {
      'need': "Sud qarori bo'yicha mustaqil fikr kerak.",
      'directions': ['fuqarolik'],
      'channel': 'video',
      'scheduled_at': _at(const Duration(days: 1, hours: 3)),
      'meeting_minutes': 30,
      'secure_chat_room_id': 'room-sched',
      ..._history([
        ('open_pool', const Duration(hours: -20)),
        ('claimed', const Duration(hours: -19)),
        ('scheduled', const Duration(hours: -18)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.group,
    'work_id': 'LGT-20261113-91C0AA54',
    'service_kind': 'second_opinion_group',
    'status': 'scheduled',
    'requested_lawyer_count': 3,
    'client': _client,
    'group_lawyers': [
      {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
      {'id': 'u-adv-3', 'name': 'Jasur Karimov'},
      {'id': 'u-adv-4', 'name': 'Nodira Saidova'},
    ],
    'lifecycle': {
      'next_statuses': ['in_progress', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(hours: -20)),
    'payload': {
      'need': "Ijara shartnomasi bo'yicha sud qarori chiqdi. Apellyatsiyaga borish kerakmi?",
      'directions': ['fuqarolik'],
      'channel': 'video',
      'scheduled_at': _at(const Duration(hours: 22)),
      'meeting_minutes': 30,
      'secure_chat_room_id': 'room-group',
      ..._history([
        ('open_pool', const Duration(hours: -20)),
        ('claimed', const Duration(hours: -19)),
        ('scheduled', const Duration(hours: -18)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.live,
    'work_id': 'LGT-20261114-7F3A21C9',
    'service_kind': 'express_video_consultation',
    'status': 'meeting_active',
    'source': 'support_assist',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-1', 'name': 'Dilshod Rahimov'},
    'lifecycle': {
      'next_statuses': ['completed', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(minutes: -12)),
    'payload': {
      'need': "Ish joyimda kutilmagan tekshiruv o'tkazilmoqda, hujjatlar va telefonni talab qilishyapti.",
      'directions': ['mamuriy', 'mehnat'],
      'secure_chat_room_id': 'room-live',
      'call_id': 'call-live',
      'call_status': 'active',
      'call_channel': 'audio',
      'assignment_mode': 'direct_on_duty_call',
      'immediate_call': true,
      'meeting_minutes': 30,
      'files': ['/uploads/ariza.pdf'],
      'voice_messages': [
        {'url': '/uploads/voice_1.m4a', 'name': 'voice_1.m4a', 'duration_seconds': 42},
      ],
      ..._history([
        ('open_pool', const Duration(minutes: -12)),
        ('claimed', const Duration(minutes: -11)),
        ('meeting_active', const Duration(minutes: -10)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.liveVideo,
    'work_id': 'LGT-20261120-0F0F0F0F',
    'service_kind': 'video_consultation',
    'status': 'meeting_active',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
    'lifecycle': {
      'next_statuses': ['completed', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(hours: -1)),
    'payload': {
      'need': "Ajrim bo'yicha maslahat kerak.",
      'directions': ['oila'],
      'channel': 'video',
      'secure_chat_room_id': 'room-video',
      'meeting_call_id': 'call-video',
      'call_status': 'calling',
      'call_channel': 'video',
      'meeting_minutes': 30,
      ..._history([
        ('open_pool', const Duration(hours: -1)),
        ('claimed', const Duration(minutes: -50)),
        ('meeting_active', const Duration(minutes: -1)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.ended,
    'work_id': 'LGT-20261120-E0E0E0E0',
    'service_kind': 'video_consultation',
    'status': 'meeting_active',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
    'lifecycle': {
      'next_statuses': ['completed'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(hours: -1)),
    'payload': {
      'channel': 'video',
      'secure_chat_room_id': 'room-ended',
      'meeting_call_id': 'call-ended',
      'call_status': 'ended',
      'call_channel': 'video',
      'meeting_minutes': 30,
      ..._history([('open_pool', const Duration(hours: -1)), ('meeting_active', const Duration(minutes: -35))]),
    },
  },
  {
    'id': UrgentPageIds.working,
    'work_id': 'LGT-20261120-C4A7C4A7',
    'service_kind': 'chat_consultation',
    'status': 'in_progress',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-3', 'name': 'Jasur Karimov'},
    'lifecycle': {
      'next_statuses': ['completed', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(minutes: -30)),
    'payload': {
      'need': "Qo'shni bilan yer chegarasi bo'yicha kelishmovchilik.",
      'channel': 'chat',
      'secure_chat_room_id': 'room-chat',
      ..._history([
        ('open_pool', const Duration(minutes: -30)),
        ('claimed', const Duration(minutes: -20)),
        ('in_progress', const Duration(minutes: -15)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.done,
    'work_id': 'LGT-20261113-5E77B0D2',
    'service_kind': 'video_consultation',
    'status': 'completed',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-2', 'name': 'Malika Tursunova'},
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'rating': {
      'available': true,
      'submitted': false,
      'deadline_at': _at(const Duration(minutes: 10)),
      'remaining_seconds': 600,
    },
    'created_at': _at(const Duration(hours: -2)),
    'payload': {
      'need': "Ishdan asossiz bo'shatishdi. Nima qilsam bo'ladi?",
      'directions': ['mehnat'],
      'channel': 'video',
      'call_channel': 'video',
      'call_status': 'ended',
      'meeting_call_id': 'call-done',
      'secure_chat_room_id': 'room-done',
      'meeting_minutes': 30,
      'result_summary':
          "Bo'shatish buyrug'i mehnat kodeksi talablariga mos emas. Ish beruvchiga yozma talabnoma "
          'yuborish va 1 oy ichida sudga murojaat qilish tavsiya etildi.',
      'next_action': 'Talabnomani 3 kun ichida yuboring',
      'result_files': ['/uploads/urgent/xulosa.pdf', '/uploads/urgent/talabnoma_namuna.docx'],
      'completed_at': _at(const Duration(minutes: -5)),
      ..._history([
        ('open_pool', const Duration(hours: -2)),
        ('claimed', const Duration(minutes: -110)),
        ('meeting_active', const Duration(minutes: -40)),
        ('completed', const Duration(minutes: -5)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.rated,
    'work_id': 'LGT-20261112-AB12CD34',
    'service_kind': 'chat_consultation',
    'status': 'completed',
    'client': _client,
    'assigned_lawyer': {'id': 'u-adv-3', 'name': 'Jasur Karimov'},
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'rating': {'available': false, 'submitted': true, 'value': 5, 'deadline_at': _at(const Duration(hours: -1))},
    'created_at': _at(const Duration(hours: -3)),
    'payload': {
      'channel': 'chat',
      'secure_chat_room_id': 'room-rated',
      'result_summary': 'Shartnomani imzolashdan oldin 4-bandni o\'zgartiring.',
      'completed_at': _at(const Duration(minutes: -80)),
      ..._history([
        ('open_pool', const Duration(hours: -3)),
        ('claimed', const Duration(hours: -2)),
        ('in_progress', const Duration(minutes: -110)),
        ('completed', const Duration(minutes: -80)),
      ]),
    },
  },
  {
    'id': UrgentPageIds.cancelled,
    'work_id': 'LGT-20261111-0C4F19B8',
    'service_kind': 'chat_consultation',
    'status': 'cancelled',
    'client': _client,
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'created_at': _at(const Duration(days: -3)),
    'payload': {
      'need': "Qo'shni bilan yer chegarasi bo'yicha kelishmovchilik.",
      'directions': ['fuqarolik'],
      'channel': 'chat',
      'cancel_reason': "Muammo kelishuv yo'li bilan hal bo'ldi",
      'cancelled_at': _at(const Duration(days: -2)),
      ..._history([('open_pool', const Duration(days: -3)), ('cancelled', const Duration(days: -2))]),
    },
  },
  {
    'id': UrgentPageIds.expired,
    'work_id': 'LGT-20261110-EE00EE00',
    'service_kind': 'video_consultation',
    'status': 'expired',
    'client': _client,
    'lifecycle': {'next_statuses': <String>[], 'final_statuses': _final},
    'created_at': _at(const Duration(days: -5)),
    'payload': {
      'channel': 'video',
      ..._history([('open_pool', const Duration(days: -5)), ('expired', const Duration(days: -4))]),
    },
  },
  {
    'id': UrgentPageIds.longId,
    'work_id': 'LGT-20261231-FFFFFFFF-99999999',
    'service_kind': 'second_opinion_group',
    'status': 'in_progress',
    'requested_lawyer_count': 7,
    'client': _client,
    'group_lawyers': [
      for (final (i, name) in const [
        'Malika Tursunova',
        'Jasur Karimov',
        'Nodira Saidova',
        'Abdulazizxon Muhammadqodirov',
        'Dilshod Rahimov',
        'Gulnora Ismoilova',
        'Bekzod Yo\'ldoshev',
      ].indexed)
        {'id': 'u-p$i', 'name': name},
    ],
    'lifecycle': {
      'next_statuses': ['completed', 'cancelled'],
      'final_statuses': _final,
    },
    'created_at': _at(const Duration(hours: -6)),
    'payload': {
      'need': "Murakkab meros ishi: bir nechta merosxo'r va chet eldagi mulk. Har bir advokat fikrini bilmoqchiman.",
      'directions': ['oila', 'fuqarolik', 'iqtisodiy'],
      'channel': 'chat',
      'secure_chat_room_id': 'room-long',
      ..._history([
        ('open_pool', const Duration(hours: -6)),
        ('claimed', const Duration(hours: -5)),
        ('in_progress', const Duration(hours: -4)),
      ]),
    },
  },
];

/// Xotiradagi soxta backend: yozuvlar o'zgaradi (bekor qilish, baho), chaqiruvlar yozib olinadi.
class FakeUrgentBackend implements UrgentApi {
  FakeUrgentBackend([List<Map<String, dynamic>>? rows])
    : rows = [for (final r in rows ?? urgentPageRows()) jsonDecode(jsonEncode(r)) as Map<String, dynamic>];

  final List<Map<String, dynamic>> rows;
  final cancels = <(String, String)>[];
  final ratings = <(String, Map<String, dynamic>)>[];
  final downloads = <String>[];
  final joins = <(String, String)>[];

  /// Berilsa — bekor qilish javobi shu tugaguncha kutadi.
  Completer<void>? holdCancel;

  /// Bir martalik bekor qilish xatosi.
  Object? cancelError;

  /// Bir martalik baho xatosi.
  Object? rateError;
  Map<String, dynamic> rateReply = const {};

  /// Berilsa — fayl yuklash shu tugaguncha kutadi (keyin 404).
  Completer<void>? holdDownload;

  /// join-token javobi (null — 503).
  Map<String, dynamic>? joinCreds;

  Map<String, dynamic>? _find(String id) {
    for (final r in rows) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  @override
  Future<dynamic> mine() async => {'items': rows};

  @override
  Future<dynamic> request(String id) async => _find(id) ?? (throw ApiError(404));

  @override
  Future<dynamic> catalog() async => throw ApiError(404);

  @override
  Future<dynamic> cancel(String id, String reason) async {
    cancels.add((id, reason));
    final hold = holdCancel;
    if (hold != null) await hold.future;
    final error = cancelError;
    if (error != null) {
      cancelError = null;
      throw error;
    }
    final r = _find(id) ?? (throw ApiError(404));
    r['status'] = 'cancelled';
    r['lifecycle'] = {'next_statuses': <String>[], 'final_statuses': _final};
    r['payload'] = {...(r['payload'] as Map<String, dynamic>), 'cancel_reason': reason};
    return r;
  }

  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) async {
    ratings.add((id, body));
    final error = rateError;
    if (error != null) {
      rateError = null;
      throw error;
    }
    final r = _find(id) ?? (throw ApiError(404));
    r['rating'] = {'available': false, 'submitted': true, 'value': body['rating']};
    return rateReply;
  }

  @override
  Future<dynamic> joinToken(String roomId, String callId) async {
    joins.add((roomId, callId));
    return joinCreds ?? (throw ApiError(503));
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) async {
    downloads.add(path);
    final hold = holdDownload;
    if (hold != null) await hold.future;
    throw ApiError(404);
  }
}

class _Mine extends MyUrgentRequestsController {
  @override
  Future<List<UrgentRequest>> build() => ref.read(urgentRepositoryProvider).mine();
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-client', 'role': 'client', 'name': 'Aziz'}),
  );
}

/// Sahifa ochiladigan qobiq: soxta backend va router.
class UrgentPageEnv {
  const UrgentPageEnv(this.api, this.router);

  final FakeUrgentBackend api;
  final GoRouter router;
}

/// Sahifa uchun soxta holat: mijoz sessiyasi, ro'yxat va yozuvlar [api] dan,
/// Live Activity — yozib oluvchi (tarmoq va native kanal yo'q).
List<Override> urgentPageOverrides(FakeUrgentBackend api) => [
  myUrgentRequestsProvider.overrideWith(_Mine.new),
  sessionProvider.overrideWith(_Session.new),
  urgentRepositoryProvider.overrideWithValue(UrgentRepository(api)),
  urgentLiveActivityProvider.overrideWith(FakeUrgentLive.new),
];

/// Ilova yo'llari: `/c/urgent` › `requests` › `:id` (sahifada "orqaga" bor);
/// chat — soxta sahifa (`chat:<xona>`). Qo'ng'iroq GoRouter yo'li emas —
/// `openCall` ([StubCallHost] — `call:<sarlavha>` sahifasi).
GoRouter urgentPageRouter(String id) => GoRouter(
  initialLocation: Routes.urgentRequest(id),
  routes: [
    GoRoute(
      path: Routes.urgent,
      builder: (_, _) => const Scaffold(body: Text('urgent-page')),
      routes: [
        GoRoute(
          path: 'requests',
          builder: (_, _) => const Scaffold(body: Text('requests-page')),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => UrgentRequestDetailScreen(requestId: s.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '${Routes.clientChats}/:room',
      builder: (_, s) => Scaffold(body: Text('chat:${s.pathParameters['room']}')),
    ),
  ],
);

/// Testlar uchun qo'ng'iroq xosti (ilovadagi `CallHost` o'rnida, LiveKit va
/// haqiqiy ekransiz): `openCall` — ildiz navigatorida soxta qo'ng'iroq
/// sahifasi ([page]; standart — `call:<sarlavha>`). Sahifa yopilsa (`end`,
/// "orqaga" yoki `router.pop()`) qo'ng'iroq tugaydi — `openCall` kelajagi
/// yakunlanadi (ilovadagi ekran kabi).
class StubCallHost extends ConsumerStatefulWidget {
  const StubCallHost({super.key, required this.router, required this.child, this.page});

  final GoRouter router;
  final Widget child;
  final Widget Function(CallSession session, VoidCallback end)? page;

  @override
  ConsumerState<StubCallHost> createState() => _StubCallHostState();
}

class _StubCallHostState extends ConsumerState<StubCallHost> {
  @override
  void initState() {
    super.initState();
    ref.listenManual<ActiveCall?>(activeCallProvider, (prev, next) {
      if (next == null || prev?.id == next.id) return;
      final navigator = widget.router.routerDelegate.navigatorKey.currentState!;
      final calls = ref.read(activeCallProvider.notifier);
      void end() => navigator.pop();
      final page = MaterialPageRoute<void>(
        settings: const RouteSettings(name: Routes.call),
        builder: (_) => widget.page?.call(next.session, end) ?? Scaffold(body: Text('call:${next.session.title}')),
      );
      unawaited(navigator.push(page).then((_) => calls.finish(next.session)));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// So'rov sahifasini ilova yo'llari bilan ochadi ([urgentPageRouter]).
Future<UrgentPageEnv> pumpUrgentPage(
  WidgetTester tester,
  String id, {
  FakeUrgentBackend? api,
  double width = 393,
  double height = 1400,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda sana ham shu yozuvda.
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  final backend = api ?? FakeUrgentBackend();
  final router = urgentPageRouter(id);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: urgentPageOverrides(backend),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: StubCallHost(router: router, child: child!),
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return UrgentPageEnv(backend, router);
}

/// Sahifadagi Live Activity kuzatuvchisi (soxta).
FakeUrgentLive urgentPageLive(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(UrgentRequestDetailScreen)))
            .read(urgentLiveActivityProvider.notifier)
        as FakeUrgentLive;

/// Daraxt yopiladi: sanoq taymerlari to'xtaydi.
Future<void> closeUrgentPage(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}
