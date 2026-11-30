import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/data/support_api.dart';
import 'package:tezkor_himoya_app/features/support/data/support_repository.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_new_ticket_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_ticket_screen.dart';

/// Yordam testlari uchun soxta obyektlar: tarmoqqa hech narsa chiqmaydi.

ApiClient offlineApi() => ApiClient(tokens: SecureStore());

/// Kirgan mijoz (`id: me`).
class FakeClientSession extends SessionController {
  @override
  SessionState build() =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'me', 'role': 'client'}));

  /// Chiqish — faqat holat (tarmoq va ombor yo'q).
  void signOutLocally() => state = const SessionState(status: AuthStatus.signedOut);
}

/// O'zgarmas til (`Prefs` siz).
class FixedLocale extends LocaleController {
  FixedLocale(this.code);

  final String code;

  @override
  Locale build() => Locale(code);
}

/// Kirgan advokat (`id: me`).
class FakeSellerSession extends SessionController {
  @override
  SessionState build() =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'me', 'role': 'advokat'}));
}

/// Qo'lda boshqariladigan socket: [frames] ga hodisa, [reconnects] ga qayta
/// ulanish, [setOpen] — ulandi/uzildi. Standart holat — ulangan.
class FakeUserSocket extends UserSocket {
  FakeUserSocket() : super(offlineApi());

  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final reconnects = StreamController<void>.broadcast();
  final statuses = StreamController<WsStatus>.broadcast();
  bool _open = true;

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) => frames.stream.where((m) => str(m['event']).startsWith(prefix));

  @override
  Stream<void> get reconnected => reconnects.stream;

  @override
  Stream<WsStatus> get statusChanges => statuses.stream;

  @override
  bool get isOpen => _open;

  void setOpen(bool value) {
    _open = value;
    statuses.add(value ? WsStatus.open : WsStatus.closed);
  }
}

/// Xotiradagi backend: murojaatlar, xabarlar (o'sish tartibida saqlanadi) va
/// har chaqiruv yozuvi. JSON → model o'girish haqiqiy [SupportRepository] da.
class FakeSupportApi extends SupportApi {
  FakeSupportApi() : super(offlineApi());

  /// `GET /support/tickets/me` qatorlari (server tartibida).
  final List<Map<String, dynamic>> ticketRows = [];

  /// `GET /support/tickets/{id}` javoblari (yo'q bo'lsa — 404).
  final Map<String, Map<String, dynamic>> details = {};

  /// Xabarlar, eski → yangi.
  final Map<String, List<Map<String, dynamic>>> messageRows = {};

  /// `GET /support/meta` javobi.
  Object? metaBody;

  /// Server `order=desc` ni e'tiborsiz qoldiradi (har doim o'sish tartibida).
  bool ignoreOrder = false;

  /// Xabarlar javobida `ticket` ham bo'lsin ([details] dan).
  bool ticketInMessages = false;

  /// Xabarlar javobidagi `ticket` (tafsilot 404 bo'lsa ham).
  Map<String, dynamic>? messagesTicket;

  /// Qayta ochish javobi (berilmasa — yangilangan murojaat).
  Map<String, dynamic>? reopenAnswer;

  /// Yuborish javobi `{message: {...}}` ichida.
  bool wrapSend = false;

  Object? ticketsError;
  Object? messagesError;
  Object? createError;
  Object? sendError;
  Object? reopenError;
  bool metaFails = false;

  /// Berilsa, ro'yxat javobi shu tugaguncha kutadi.
  Completer<void>? ticketsGate;

  final calls = <String>[];
  final created = <Map<String, dynamic>>[];
  final sent = <(String, String)>[];
  final reopened = <(String, String)>[];
  final downloads = <String>[];
  int _seq = 0;

  /// `status=active|closed` — guruh (web `SUPPORT_ACTIVE_STATUSES` /
  /// `SUPPORT_CLOSED_STATUSES`), boshqa qiymat — aniq holat.
  @override
  Future<dynamic> myTickets({int limit = 20, int offset = 0, String? status}) async {
    calls.add(status == null ? 'tickets $offset/$limit' : 'tickets $status $offset/$limit');
    final wait = ticketsGate;
    if (wait != null) await wait.future;
    if (ticketsError != null) throw ticketsError!;
    bool keep(Map<String, dynamic> t) {
      final s = str(t['status'], SupportTicket.defaultStatus);
      return switch (status) {
        null => true,
        'active' => !SupportTicket.closedStatuses.contains(s),
        'closed' => SupportTicket.closedStatuses.contains(s),
        _ => s == status,
      };
    }

    final rows = ticketRows.where(keep).toList();
    return {'items': rows.skip(offset).take(limit).toList(), 'total': rows.length, 'offset': offset};
  }

  @override
  Future<dynamic> ticket(String id) async {
    calls.add('ticket $id');
    final d = details[id];
    if (d == null) throw ApiError(404, message: 'Not Found');
    return d;
  }

  @override
  Future<dynamic> create(Map<String, dynamic> body) async {
    created.add(body);
    if (createError != null) throw createError!;
    final t = {
      'id': 't-new',
      'work_id': 'SUP-0099',
      'subject': body['subject'],
      'description': body['description'],
      'status': 'waiting_operator',
      'category': body['category'],
      'priority': body['priority'],
      'client_user_id': 'me',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    ticketRows.insert(0, t);
    details['t-new'] = t;
    messageRows['t-new'] = [
      {
        'id': 'm-new-1',
        'ticket_id': 't-new',
        'sender_user_id': 'me',
        'content': body['message'],
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    return t;
  }

  @override
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) async {
    calls.add('messages $id $order $offset/$limit');
    if (messagesError != null) throw messagesError!;
    final all = messageRows[id] ?? const <Map<String, dynamic>>[];
    final ordered = order == 'desc' && !ignoreOrder ? all.reversed.toList() : all;
    return {
      'items': ordered.skip(offset).take(limit).toList(),
      'total': all.length,
      if (messagesTicket != null)
        'ticket': messagesTicket
      else if (ticketInMessages && details[id] != null)
        'ticket': details[id],
    };
  }

  @override
  Future<dynamic> send(String id, String text) async {
    sent.add((id, text));
    if (sendError != null) throw sendError!;
    final m = {
      'id': 'm-sent-${++_seq}',
      'ticket_id': id,
      'sender_user_id': 'me',
      'message_type': 'text',
      'content': text,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    messageRows[id] = [...?messageRows[id], m];
    // Server murojaatning oxirgi xabarini ham yangilaydi.
    Map<String, dynamic> touch(Map<String, dynamic> t) => {
      ...t,
      'last_message': text,
      'last_message_at': m['created_at'],
      'updated_at': m['created_at'],
    };
    if (details[id] != null) details[id] = touch(details[id]!);
    for (var i = 0; i < ticketRows.length; i++) {
      if (ticketRows[i]['id'] == id) ticketRows[i] = touch(ticketRows[i]);
    }
    return wrapSend ? {'message': m} : m;
  }

  @override
  Future<dynamic> reopen(String id, String reason) async {
    reopened.add((id, reason));
    if (reopenError != null) throw reopenError!;
    final d = {...?details[id], 'id': id, 'status': 'reopened', 'closed_at': null};
    details[id] = d;
    for (var i = 0; i < ticketRows.length; i++) {
      if (ticketRows[i]['id'] == id) ticketRows[i] = d;
    }
    return reopenAnswer ?? d;
  }

  @override
  Future<dynamic> meta() async {
    calls.add('meta');
    if (metaFails) throw ApiError(500);
    return metaBody ?? const <String, dynamic>{};
  }

  @override
  Future<DownloadedFile> download(String path) async {
    downloads.add(path);
    return const DownloadedFile(bytes: [1, 2, 3], fileName: 'chek.pdf', contentType: 'application/pdf');
  }

  /// `GET /calendar/business-hours` javobi (null — xato: ilova zaxira jadvalni oladi).
  Object? businessHoursBody = const {'start': '09:00', 'end': '19:00'};

  /// `GET /secure-chats/{room}/calls/{call}` javobi.
  Map<String, dynamic> callBody = const {'status': 'ringing'};

  /// `GET .../join-token` javobi (null — xato).
  Map<String, dynamic>? joinBody = const {
    'livekit_url': 'wss://lk.example',
    'livekit_token': 'token-1',
    'livekit_room': 'room-lk',
  };

  /// Qo'ng'iroq so'rovlari: `call room/call`, `join room/call`.
  final callCalls = <String>[];

  @override
  Future<dynamic> businessHours() async {
    final b = businessHoursBody;
    if (b == null) throw ApiError(404, message: 'Not Found');
    return b;
  }

  @override
  Future<dynamic> call(String roomId, String callId) async {
    callCalls.add('call $roomId/$callId');
    return callBody;
  }

  @override
  Future<dynamic> joinToken(String roomId, String callId) async {
    callCalls.add('join $roomId/$callId');
    final b = joinBody;
    if (b == null) throw ApiError(500);
    return b;
  }
}

/// Murojaat qatori (JSON).
Map<String, dynamic> ticketJson(
  String id, {
  String status = 'waiting_operator',
  String subject = 'To\'lov o\'tmayapti',
  String category = 'payment',
  String priority = 'normal',
  String lastMessage = '',
  String at = '2026-11-10T09:00:00Z',
  String workId = '',
  int unread = 0,
  String resolution = '',
  String operatorName = '',
}) => {
  'id': id,
  'work_id': workId.isNotEmpty ? workId : 'SUP-$id',
  'subject': subject,
  'status': status,
  'category': category,
  'priority': priority,
  'last_message': lastMessage,
  'client_user_id': 'me',
  'unread_count': unread,
  'created_at': at,
  'updated_at': at,
  if (resolution.isNotEmpty) 'resolution': resolution,
  if (operatorName.isNotEmpty) 'assigned_operator_name': operatorName,
  if (status == 'closed' || status == 'resolved') 'closed_at': at,
};

/// Xabar (JSON).
Map<String, dynamic> messageJson(
  String id,
  String ticketId,
  String content, {
  String sender = 'op-1',
  String senderName = 'Dilshod',
  String role = '',
  String type = 'text',
  String at = '2026-11-10T09:05:00Z',
  List<Map<String, dynamic>> attachments = const [],
}) => {
  'id': id,
  'ticket_id': ticketId,
  'sender_user_id': sender,
  'sender_name': senderName,
  if (role.isNotEmpty) 'sender_role': role,
  'message_type': type,
  'content': content,
  'created_at': at,
  if (attachments.isNotEmpty) 'attachments': attachments,
};

/// [live] berilsa — Live Activity shu soxta xizmatda (o'zbek tilida), aks
/// holda haqiqiy xizmat (testlarda o'chiq: hech narsa qilmaydi).
List<Override> supportOverrides(
  FakeSupportApi api, {
  FakeUserSocket? socket,
  bool seller = false,
  LiveActivityService? live,
}) => [
  sessionProvider.overrideWith(seller ? FakeSellerSession.new : FakeClientSession.new),
  userSocketProvider.overrideWithValue(socket ?? FakeUserSocket()),
  supportRepositoryProvider.overrideWithValue(SupportRepository(api)),
  if (live != null) ...[
    liveActivityProvider.overrideWithValue(live),
    localeProvider.overrideWith(() => FixedLocale('uz')),
  ],
];

/// Yordam ekranlari GoRouter ichida (o'zbek tilida). [initial] — boshlang'ich
/// yo'l; boshqa yo'llar `route:<yo'l>` matnini ko'rsatadi.
Widget supportTestApp(
  FakeSupportApi api, {
  String initial = Routes.support,
  FakeUserSocket? socket,
  bool seller = false,
  Locale locale = const Locale('uz'),
}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, s) => Scaffold(body: Text('route:${s.uri}')),
      ),
      GoRoute(
        path: Routes.support,
        builder: (_, _) => const SupportScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const SupportNewTicketScreen()),
          GoRoute(
            path: ':ticketId',
            builder: (_, s) => SupportTicketScreen(ticketId: s.pathParameters['ticketId']!),
          ),
        ],
      ),
    ],
  );
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: supportOverrides(api, socket: socket, seller: seller),
    child: MaterialApp.router(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      routerConfig: router,
    ),
  );
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
