// Xabarlar (maxfiy chat) uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
// Faqat `chatRepositoryProvider` va `chatSocketFactoryProvider` almashtiriladi.
// Sessiya, user socket (`userSocketProvider`) va hisoblagichlar
// (`badgesProvider`) — chaqiruvchida (`base_fakes.dart`). Tarmoqqa hech narsa
// ketmaydi: xona socketi xotirada, yuborilgan matn "server nusxasi" bo'lib
// qaytadi (soat → ikki belgi). "Meniki" — joriy sessiya foydalanuvchisi.
//
// Boshqa bo'limlar soxtalaridagi xona id'lari (`room-1`, `room-418`, ...)
// ham ochiladi: ro'yxatda yo'q xona — advokat bilan faol yozishma.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_api.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_urgent_record.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';

/// Buyurtma xonasi (advokat Dilnoza Rahimova): ikki kunlik yozishma — matn,
/// javob iqtibosi, fayllar, tizim xabari, o'qilmagan xabarlar.
/// Yo'l: `Routes.chatFor(seller: false, roomId: chatPreviewRoomId)`.
const chatPreviewRoomId = 'chat-preview-order';

/// Tezkor advokat xonasi (chat konsultatsiyasi, jarayonda): sarlavha ostida
/// xizmat, ish raqami va holat.
const chatPreviewUrgentRoomId = 'chat-preview-urgent';

/// Yakunlangan xona: yozish maydoni o'rnida "Chat yakunlandi".
const chatPreviewClosedRoomId = 'chat-preview-closed';

/// [loading] — xonalar hech qachon kelmaydi (skelet); [empty] — xona yo'q.
List<Override> chatPreviewOverrides({bool loading = false, bool empty = false}) => [
  chatRepositoryProvider.overrideWith(
    (ref) => PreviewChatRepository(
      me: ref.watch(sessionProvider.select((s) => s.user?.id ?? '')),
      loading: loading,
      empty: empty,
    ),
  ),
  chatSocketFactoryProvider.overrideWith(
    (ref) => PreviewChatSocketFactory(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
  ),
];

ApiClient _offline() => ApiClient(tokens: SecureStore());

class PreviewChatRepository extends ChatRepository {
  PreviewChatRepository({required this.me, this.loading = false, this.empty = false}) : super(ChatApi(_offline()));

  final String me;
  final bool loading;
  final bool empty;
  final _never = Completer<Never>();
  late final DateTime _now = DateTime.now().toUtc();
  late final List<SecureRoom> _rooms = empty ? const [] : _previewRooms(me, _now);
  int _seq = 0;

  @override
  Future<List<SecureRoom>> rooms() async {
    if (loading) return _never.future;
    return _rooms;
  }

  /// Ro'yxatda yo'q xona (boshqa bo'limdan ochilgan) — advokat bilan faol xona.
  @override
  Future<SecureRoom?> room(String roomId) async {
    if (empty) return null;
    return _rooms.where((r) => r.id == roomId).firstOrNull ??
        SecureRoom.fromJson({
          'id': roomId,
          'status': 'active',
          'participants': [
            {'user_id': me, 'name': 'Aziz Karimov', 'role': 'client'},
            _participant(_dilnoza),
          ],
        });
  }

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    if (loading) return _never.future;
    if (empty) return const [];
    final known = _rooms.any((r) => r.id == roomId);
    final rows = known
        ? _previewMessages(roomId, me, _now)
        // Boshqa xona: asosiy yozishma nusxasi (id'lar xonaga xos).
        : [
            for (final m in _previewMessages(chatPreviewRoomId, me, _now))
              {
                ...m,
                'id': '$roomId-${m['id']}',
                if (m['reply_to'] is Map)
                  'reply_to': {...(m['reply_to'] as Map<String, dynamic>), 'id': '$roomId-pm-5'},
              },
          ];
    return rows.map(SecureMessage.fromJson).toList();
  }

  @override
  Future<SecureMessage> sendText(String roomId, String content, {String replyToId = ''}) async =>
      SecureMessage.fromJson({
        'id': 'preview-rest-${++_seq}',
        'sender_user_id': me,
        'content': content,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'meta': {if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId},
      });

  @override
  Future<SecureMessage> upload(
    String roomId, {
    required String path,
    required String fileName,
    String messageType = 'file',
    String caption = '',
    String replyToId = '',
  }) async => SecureMessage.fromJson({
    'id': 'preview-file-${++_seq}',
    'sender_user_id': me,
    'message_type': messageType,
    'content': caption,
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'meta': {
      'file_name': fileName,
      'download_url': '/preview/$fileName',
      'size': 48213,
      if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId,
    },
  });

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async =>
      DownloadedFile(bytes: utf8.encode('%PDF-1.4 preview'), fileName: 'hujjat.pdf', contentType: 'application/pdf');

  @override
  Future<List<ChatCall>> calls(String roomId) async => const [];

  /// Qo'ng'iroq — `calls` bo'limi soxtalarisiz ochilmaydi (tarmoqqa chiqmaydi).
  @override
  Future<ChatCall> startCall(
    String roomId, {
    required bool video,
    required String title,
    List<String> invite = const [],
  }) async => throw ApiError(503);

  @override
  Future<CallSession> joinSession(String roomId, ChatCall call, {required String title, bool isCaller = false}) async =>
      throw ApiError(503);

  @override
  Future<Map<String, ChatUrgentRecord>> urgentRecords({required bool mine, required bool assigned}) async {
    if (empty) return const {};
    return ChatUrgentRecord.byRoom([_urgentRecord(me, _now)]);
  }

  @override
  Future<ChatUrgentRecord> urgentRecord(String recordId) async => _urgentRecord(me, _now);

  @override
  Future<void> completeUrgentChat(String recordId, String summary) async {}

  @override
  Future<ChatOrderLock?> orderLock(String orderId) async =>
      const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
}

/// Xotiradagi xona socketi: darhol "ulangan", yuborilgan matn server
/// nusxasi bo'lib qaytadi.
class PreviewChatSocketFactory extends ChatSocketFactory {
  PreviewChatSocketFactory({required this.me}) : super(_offline());

  final String me;

  @override
  WsClient room(String roomId) => PreviewRoomSocket(me: me);

  @override
  Future<String?> refreshToken() async => 'preview';
}

class PreviewRoomSocket extends WsClient {
  PreviewRoomSocket({required this.me}) : super(() async => null);

  final String me;
  final _frames = StreamController<Map<String, dynamic>>.broadcast();
  final _statuses = StreamController<WsStatus>.broadcast();
  bool _open = false;
  int _seq = 0;

  @override
  Stream<Map<String, dynamic>> get events => _frames.stream;

  @override
  Stream<WsStatus> get statusChanges => _statuses.stream;

  @override
  Stream<void> get reconnected => const Stream.empty();

  @override
  bool get isOpen => _open;

  @override
  WsStatus get status => _open ? WsStatus.open : WsStatus.connecting;

  @override
  Future<void> connect() async {
    _open = true;
    if (!_statuses.isClosed) _statuses.add(WsStatus.open);
  }

  @override
  Future<void> reconnectNow() async {}

  @override
  bool send(Map<String, dynamic> message) {
    if (!_open) return false;
    final meta = message['meta'] is Map ? Map<String, dynamic>.from(message['meta'] as Map) : <String, dynamic>{};
    scheduleMicrotask(() {
      if (_frames.isClosed) return;
      _frames.add({
        'id': 'preview-echo-${++_seq}',
        'sender_user_id': me,
        'content': message['content'],
        'message_type': 'text',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'meta': meta,
      });
    });
    return true;
  }

  @override
  Future<void> close() async => _open = false;

  @override
  Future<void> dispose() async {
    _open = false;
    await _frames.close();
    await _statuses.close();
  }

  /// Ko'rinishlar uchun: suhbatdosh xabari xona socketidan "keladi".
  void inject(Map<String, dynamic> frame) {
    if (!_frames.isClosed) _frames.add(frame);
  }
}

// ── Ma'lumot ────────────────────────────────────────────────────────────

const _dilnoza = {'id': 'lw-dilnoza', 'name': 'Dilnoza Rahimova', 'role': 'advokat'};
const _jasur = {'id': 'lw-jasur', 'name': 'Jasur Karimov', 'role': 'advokat'};
const _malika = {'id': 'lw-malika', 'name': 'Malika Tursunova', 'role': 'advokat'};
const _bobur = {'id': 'lw-bobur', 'name': 'Bobur Aliyev', 'role': 'yurist'};
const _sardor = {'id': 'lw-sardor', 'name': 'Sardor Usmonov', 'role': 'advokat'};

Map<String, dynamic> _participant(Map<String, String> p) => {'user_id': p['id'], 'name': p['name'], 'role': p['role']};

String _iso(DateTime d) => d.toUtc().toIso8601String();

/// Kecha soat [hour]:[minute] (mahalliy vaqt).
DateTime _yesterday(DateTime now, int hour, int minute) {
  final l = now.toLocal();
  return DateTime(l.year, l.month, l.day - 1, hour, minute);
}

List<SecureRoom> _previewRooms(String me, DateTime now) {
  final mine = {'user_id': me, 'name': 'Aziz Karimov', 'role': 'client'};
  return [
    SecureRoom.fromJson({
      'id': chatPreviewRoomId,
      'status': 'active',
      'order_id': 'ord-progress',
      'participants': [mine, _participant(_dilnoza)],
      'unread_count': 2,
      'last_message': {
        'id': 'pm-9',
        'sender_user_id': _dilnoza['id'],
        'sender_name': _dilnoza['name'],
        'message_type': 'text',
        'content': "Muddat bo'yicha ham izoh qo'shdim. Ko'rib chiqing.",
        'created_at': _iso(now.subtract(const Duration(minutes: 4))),
      },
    }),
    SecureRoom.fromJson({
      'id': chatPreviewUrgentRoomId,
      'status': 'active',
      'participants': [mine, _participant(_jasur)],
      'last_message': {
        'id': 'pu-3',
        'sender_user_id': me,
        'is_mine': true,
        'message_type': 'text',
        'content': "Rahmat, tushunarli. Ertaga hujjatlarni olib boraman.",
        'created_at': _iso(now.subtract(const Duration(hours: 1, minutes: 12))),
      },
    }),
    SecureRoom.fromJson({
      'id': 'chat-preview-group',
      'status': 'active',
      'participants': [mine, _participant(_sardor), _participant(_malika), _participant(_bobur)],
      'unread_count': 1,
      'last_message': {
        'id': 'pg-2',
        'sender_user_id': _sardor['id'],
        'sender_name': _sardor['name'],
        'message_type': 'text',
        'content': "Ikkinchi fikr: sudgacha kelishuv taklif qilish ma'qul.",
        'created_at': _iso(_yesterday(now, 19, 40)),
      },
    }),
    SecureRoom.fromJson({
      'id': chatPreviewClosedRoomId,
      'status': 'completed',
      'order_id': 'ord-done',
      'participants': [mine, _participant(_malika)],
      'last_message': {
        'id': 'pc-4',
        'sender_user_id': _malika['id'],
        'sender_name': _malika['name'],
        'message_type': 'file',
        'content': 'xulosa-va-tavsiyalar.pdf',
        'created_at': _iso(now.subtract(const Duration(days: 3))),
      },
    }),
    SecureRoom.fromJson({
      'id': 'chat-preview-old',
      'status': 'active',
      'order_id': 'ord-old',
      'participants': [mine, _participant(_bobur)],
      'last_message': {
        'id': 'po-1',
        'sender_user_id': me,
        'is_mine': true,
        'message_type': 'text',
        'content': "Assalomu alaykum! Meros bo'yicha maslahat kerak edi.",
        'created_at': _iso(now.subtract(const Duration(days: 9))),
      },
    }),
  ];
}

ChatUrgentRecord _urgentRecord(String me, DateTime now) => ChatUrgentRecord.fromJson({
  'id': 'urg-preview-1',
  'work_id': 'LGT-20261114-7F3K2Q',
  'service_kind': 'chat_consultation',
  'title': 'Chat orqali konsultatsiya',
  'status': 'in_progress',
  'secure_chat_room_id': chatPreviewUrgentRoomId,
  'client': {'id': me, 'name': 'Aziz Karimov'},
  'created_at': _iso(now.subtract(const Duration(hours: 2))),
});

List<Map<String, dynamic>> _previewMessages(String roomId, String me, DateTime now) {
  Map<String, dynamic> msg(
    String id,
    Map<String, String>? from,
    DateTime at,
    String content, {
    String type = 'text',
    Map<String, dynamic> meta = const {},
    Map<String, dynamic>? replyTo,
  }) => {
    'id': id,
    'sender_user_id': from?['id'] ?? me,
    'sender': ?from,
    'message_type': type,
    'content': content,
    'created_at': _iso(at),
    'meta': meta,
    'reply_to': ?replyTo,
  };
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

  switch (roomId) {
    case chatPreviewRoomId:
      const review = "Hujjatlarni ko'rib chiqdim. Shartnomaning 4.2-bandi sizning manfaatingizga zid.";
      return [
        msg(
          'pm-1',
          _dilnoza,
          _yesterday(now, 18, 10),
          "Assalomu alaykum, Aziz! Buyurtmangizni oldim. Ijara shartnomasi va kommunal kvitansiyalarini yuboring, iltimos.",
        ),
        msg('pm-2', null, _yesterday(now, 18, 12), "Va alaykum assalom! Hozir yuboraman."),
        msg(
          'pm-3',
          null,
          _yesterday(now, 18, 13),
          '',
          type: 'file',
          meta: {
            'file_name': 'ijara-shartnomasi.pdf',
            'download_url': '/preview/ijara-shartnomasi.pdf',
            'size': 2457600,
            'mime_type': 'application/pdf',
          },
        ),
        msg(
          'pm-4',
          {'id': 'system', 'name': '', 'role': ''},
          _yesterday(now, 18, 20),
          "Buyurtma ish jarayoniga o'tdi",
          type: 'system',
        ),
        msg('pm-5', _dilnoza, ago(52), review),
        msg('pm-6', _dilnoza, ago(51), "O'zgartirish bo'yicha taklifni bugun tayyorlab yuboraman."),
        msg(
          'pm-7',
          null,
          ago(30),
          "Rahmat! Ijara muddatini ham tekshirib bera olasizmi?",
          replyTo: {'id': 'pm-5', 'sender': _dilnoza, 'content': review},
        ),
        msg(
          'pm-8',
          _dilnoza,
          ago(6),
          '',
          type: 'file',
          meta: {
            'file_name': 'taklif-4.2-band.docx',
            'download_url': '/preview/taklif-4.2-band.docx',
            'size': 48213,
            'mime_type': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          },
        ),
        msg('pm-9', _dilnoza, ago(4), "Muddat bo'yicha ham izoh qo'shdim. Ko'rib chiqing."),
      ];
    case chatPreviewUrgentRoomId:
      return [
        msg(
          'pu-1',
          _jasur,
          ago(95),
          "Salom! Men navbatchi advokatman. Vaziyatni qisqacha yozing: nima bo'ldi va qachon?",
        ),
        msg(
          'pu-2',
          _jasur,
          ago(80),
          "Bunday holatda tergovchining chaqiruv qog'ozini so'rashga va advokat ishtirokida ko'rsatma berishga haqlisiz.",
        ),
        msg('pu-3', null, ago(72), "Rahmat, tushunarli. Ertaga hujjatlarni olib boraman."),
      ];
    case 'chat-preview-group':
      final day = _yesterday(now, 19, 0);
      return [
        msg(
          'pg-0',
          null,
          day,
          "Assalomu alaykum! Ijara bo'yicha nizo: uy egasi depozitni qaytarmayapti. Fikringiz qanday?",
        ),
        msg(
          'pg-1',
          _malika,
          day.add(const Duration(minutes: 20)),
          "Shartnomada depozitni qaytarish sharti bormi? Bo'lsa, avval yozma talabnoma yuboring.",
        ),
        msg(
          'pg-2',
          _sardor,
          day.add(const Duration(minutes: 40)),
          "Ikkinchi fikr: sudgacha kelishuv taklif qilish ma'qul.",
        ),
      ];
    case 'chat-preview-old':
      return [
        msg(
          'po-1',
          null,
          now.subtract(const Duration(days: 9)),
          "Assalomu alaykum! Meros bo'yicha maslahat kerak edi.",
        ),
      ];
    case chatPreviewClosedRoomId:
      return [
        msg('pc-1', null, now.subtract(const Duration(days: 3, hours: 2)), "Xulosani qachon olsam bo'ladi?"),
        msg('pc-2', _malika, now.subtract(const Duration(days: 3, hours: 1)), "Bugun kechgacha yuboraman."),
        msg(
          'pc-3',
          {'id': 'system', 'name': '', 'role': ''},
          now.subtract(const Duration(days: 3, minutes: 30)),
          'Buyurtma yakunlandi',
          type: 'system',
        ),
        msg(
          'pc-4',
          _malika,
          now.subtract(const Duration(days: 3)),
          '',
          type: 'file',
          meta: {
            'file_name': 'xulosa-va-tavsiyalar.pdf',
            'download_url': '/preview/xulosa-va-tavsiyalar.pdf',
            'size': 913408,
            'mime_type': 'application/pdf',
          },
        ),
      ];
  }
  return const [];
}
