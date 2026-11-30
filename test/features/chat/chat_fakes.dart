import 'dart:async';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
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

/// Testlar uchun soxta obyektlar: tarmoqqa hech narsa chiqmaydi.

ApiClient offlineApi() => ApiClient(tokens: SecureStore());

SessionState signedIn({String id = 'me', String role = 'client', List<String> permissions = const []}) => SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({'id': id, 'role': role, 'permissions': permissions}),
    );

class FakeSession extends SessionController {
  FakeSession(this.initial);
  final SessionState initial;

  @override
  SessionState build() => initial;
}

class FakeBadges extends BadgesController {
  int refreshes = 0;

  @override
  BadgeCounts build() => const BadgeCounts();

  @override
  Future<void> refreshNotifications() async => refreshes++;
}

class FakeUserSocket extends UserSocket {
  FakeUserSocket(super.api);

  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final reconnects = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) => frames.stream.where((m) => str(m['event']).startsWith(prefix));

  @override
  Stream<void> get reconnected => reconnects.stream;
}

class FakeWs extends WsClient {
  FakeWs() : super(() async => null);

  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final statuses = StreamController<WsStatus>.broadcast();
  final reconnects = StreamController<void>.broadcast();
  final sent = <Map<String, dynamic>>[];
  bool open = false;
  int reconnectCalls = 0;

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<WsStatus> get statusChanges => statuses.stream;

  @override
  Stream<void> get reconnected => reconnects.stream;

  @override
  bool get isOpen => open;

  @override
  WsStatus get status => open ? WsStatus.open : WsStatus.closed;

  @override
  Future<void> connect() async {}

  @override
  Future<void> reconnectNow() async => reconnectCalls++;

  @override
  bool send(Map<String, dynamic> message) {
    if (!open) return false;
    sent.add(message);
    return true;
  }

  @override
  Future<void> close() async {}

  @override
  Future<void> dispose() async {}

  void setOpen(bool value) {
    open = value;
    statuses.add(value ? WsStatus.open : WsStatus.closed);
  }
}

class FakeSocketFactory extends ChatSocketFactory {
  FakeSocketFactory(this.ws) : super(offlineApi());
  final FakeWs ws;

  @override
  WsClient room(String roomId) => ws;

  @override
  Future<String?> refreshToken() async => 'fresh';
}

class FakeChatRepository extends ChatRepository {
  FakeChatRepository() : super(ChatApi(offlineApi()));

  List<SecureRoom> roomList = [];
  List<SecureMessage> history = [];
  List<ChatCall> callList = [];
  final restTexts = <String>[];
  int roomLoads = 0;

  /// Berilsa, keyingi `rooms()` shu xato bilan tugaydi (bir marta).
  Object? roomsError;

  @override
  Future<List<SecureRoom>> rooms() async {
    roomLoads++;
    final e = roomsError;
    if (e != null) {
      roomsError = null;
      throw e;
    }
    return roomList;
  }

  @override
  Future<List<SecureMessage>> messages(String roomId) async => history;

  @override
  Future<SecureMessage> sendText(String roomId, String content, {String replyToId = ''}) async {
    restTexts.add(content);
    return SecureMessage.fromJson({
      'id': 'srv-${restTexts.length}',
      'sender_user_id': 'me',
      'content': content,
      'created_at': '2026-11-12T10:30:00Z',
      'meta': {if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId},
    });
  }

  @override
  Future<List<ChatCall>> calls(String roomId) async => callList;

  @override
  Future<SecureRoom?> room(String roomId) async => null;

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async =>
      const DownloadedFile(bytes: [1, 2, 3], fileName: 'file.bin');

  // ── Tezkor advokat yozuvlari va buyurtma qulfi ──
  Map<String, ChatUrgentRecord> records = {};
  final recordLoads = <({bool mine, bool assigned})>[];
  ChatUrgentRecord? recordDetail;
  final completed = <(String, String)>[];
  ApiError? completeError;
  ChatOrderLock? lock;
  ApiError? lockError;
  final lockLoads = <String>[];

  @override
  Future<Map<String, ChatUrgentRecord>> urgentRecords({required bool mine, required bool assigned}) async {
    recordLoads.add((mine: mine, assigned: assigned));
    return records;
  }

  @override
  Future<ChatUrgentRecord> urgentRecord(String recordId) async {
    final d = recordDetail;
    if (d == null) throw ApiError(404, message: 'Not Found');
    return d;
  }

  @override
  Future<void> completeUrgentChat(String recordId, String summary) async {
    final e = completeError;
    if (e != null) throw e;
    completed.add((recordId, summary));
  }

  @override
  Future<ChatOrderLock?> orderLock(String orderId) async {
    lockLoads.add(orderId);
    final e = lockError;
    if (e != null) throw e;
    return lock;
  }
}

/// Tezkor advokat yozuvi (`GET /urgent-advokat/requests/me` qatoriga o'xshash).
ChatUrgentRecord urgentRecord({
  String id = 'u-1',
  String roomId = 'r1',
  String status = 'in_progress',
  String clientUserId = 'c-1',
  Map<String, dynamic> extra = const {},
}) =>
    ChatUrgentRecord.fromJson({
      'id': id,
      'work_id': 'LGT-20261112-AB12CD34',
      'service_kind': 'chat_consultation',
      'title': 'Chat orqali konsultatsiya',
      'status': status,
      'secure_chat_room_id': roomId,
      'client': {'id': clientUserId, 'name': 'Mijoz'},
      'created_at': '2026-11-12T08:00:00Z',
      ...extra,
    });

/// Mikrotask va 0 ms taymerlar bajarilsin.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
