import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'chat_api.dart';
import 'models/chat_call.dart';
import 'models/chat_order_lock.dart';
import 'models/chat_urgent_record.dart';
import 'models/secure_message.dart';
import 'models/secure_room.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository(ChatApi(ref.watch(apiClientProvider))));

/// Chat JSON → modellar.
class ChatRepository {
  ChatRepository(this._api);

  final ChatApi _api;

  Future<List<SecureRoom>> rooms() async => mapList(
    listFrom(await _api.rooms(), const ['rooms', 'items', 'data']),
    SecureRoom.fromJson,
  ).where((r) => r.id.isNotEmpty).toList();

  /// Xona tafsiloti: tekis yoki `{room: {...}}` ko'rinishida. Topilmasa null.
  Future<SecureRoom?> room(String roomId) async {
    final j = dict(await _api.room(roomId));
    final room = SecureRoom.fromJson(j['room'] is Map ? dict(j['room']) : j);
    return room.id.isEmpty ? null : room;
  }

  Future<List<SecureMessage>> messages(String roomId) async =>
      mapList(listFrom(await _api.messages(roomId), const ['messages', 'items', 'data']), SecureMessage.fromJson);

  Future<SecureMessage> sendText(String roomId, String content, {String replyToId = ''}) async =>
      SecureMessage.fromJson(dict(await _api.sendText(roomId, content, replyToId: replyToId)));

  Future<SecureMessage> upload(
    String roomId, {
    required String path,
    required String fileName,
    String messageType = 'file',
    String caption = '',
    String replyToId = '',
  }) async => SecureMessage.fromJson(
    dict(
      await _api.upload(
        roomId,
        path: path,
        fileName: fileName,
        messageType: messageType,
        caption: caption,
        replyToId: replyToId,
      ),
    ),
  );

  Future<DownloadedFile> download(String roomId, String messageId) => _api.file(roomId, messageId);

  /// Avtomatik o'chirish muddati (soat; 0 — o'chiq).
  Future<void> setAutoDelete(String roomId, int hours) => _api.setAutoDelete(roomId, hours);

  /// Chatni o'chirish (arxivga).
  Future<void> deleteRoom(String roomId) => _api.deleteRoom(roomId);

  /// O'z xabarini tahrirlash (MD 2026-11-26 §12) — yangilangan xabar.
  Future<SecureMessage> editMessage(String roomId, String messageId, String content) async {
    final d = dict(await _api.editMessage(roomId, messageId, content));
    return SecureMessage.fromJson(d['message'] is Map ? dict(d['message']) : d);
  }

  Future<void> deleteMessage(String roomId, String messageId, {required bool everyone}) =>
      _api.deleteMessage(roomId, messageId, everyone: everyone);

  /// Reaksiya qo'yish/olish (§13) — xabarning yangi reaksiyalari (javobda bo'lmasa — null).
  Future<List<MessageReaction>?> react(String roomId, String messageId, String emoji, {required bool add}) async {
    final body = dict(
      add ? await _api.addReaction(roomId, messageId, emoji) : await _api.removeReaction(roomId, messageId, emoji),
    );
    final src = body['message'] is Map ? dict(body['message']) : body;
    if (src['reactions'] is! List) return null;
    return [for (final x in listOf(src['reactions'])) ?MessageReaction.fromJsonOrNull(dict(x))];
  }

  /// Chat sozlamasi (§13): ruxsat etilgan emojilar ('' — yo'q yoki eski backend).
  /// TH AI javob variantlari matnlari (bo'sh matnlar tashlanadi).
  Future<List<String>> aiSuggestions(String roomId, {String messageId = '', required String locale}) async {
    final body = dict(await _api.aiSuggestions(roomId, messageId: messageId, locale: locale));
    return [
      for (final it in listOf(body['suggestions']))
        if ((it is Map ? str(dict(it)['text']) : str(it)).trim() case final t when t.isNotEmpty) t,
    ];
  }

  Future<List<String>> allowedReactions() async {
    final d = dict(await _api.config());
    final list = listOf(d['allowed_reactions']);
    return [
      for (final e in list)
        if (str(e).trim().isNotEmpty) str(e).trim(),
    ];
  }

  /// Shaxsiy sozlama (qadash, ovozsiz, arxiv) — MD 2026-11-26 §10.
  Future<void> setMeSettings(String roomId, Map<String, dynamic> body) => _api.setMeSettings(roomId, body);

  /// O'qilgan qilish — MD 2026-11-26 §11 (javob: qolgan o'qilmaganlar soni).
  Future<int> markRead(String roomId, {String upToMessageId = ''}) async =>
      intOf(dict(await _api.markRead(roomId, upToMessageId: upToMessageId))['unread_count'], 0);

  Future<List<ChatCall>> calls(String roomId) async =>
      mapList(listFrom(await _api.calls(roomId), const ['calls', 'items', 'data']), ChatCall.fromJson);

  /// Yangi qo'ng'iroq. [title] — qo'ng'iroq nomi ("Audio qo'ng'iroq"), ism emas;
  /// [invite] — kimga jiringlaydi (`participant_user_ids`, [ChatApi.startCall]).
  Future<ChatCall> startCall(
    String roomId, {
    required bool video,
    required String title,
    List<String> invite = const [],
  }) async => ChatCall.fromJson(
    dict(await _api.startCall(roomId, callType: video ? 'video' : 'audio', title: title, participantUserIds: invite)),
  );

  /// Kiruvchi qo'ng'iroqni rad etish ([me] — o'zimning ID).
  Future<void> declineCall(String roomId, String callId, String me) => _api.declineCall(roomId, callId, me);

  /// O'zim boshlagan qo'ng'iroqni hamma uchun tugatish.
  Future<void> endCall(String roomId, String callId) => _api.endCall(roomId, callId);

  /// Mavjud qo'ng'iroqqa kirish: qo'ng'iroq qatori + join-token javobi
  /// (`livekit_url|url`, `livekit_room|room`, `livekit_token|token`).
  Future<CallSession> joinSession(String roomId, ChatCall call, {required String title, bool isCaller = false}) async {
    final creds = dict(await _api.joinToken(roomId, call.id));
    return CallSession.fromJson(
      {...call.raw, ...creds, 'id': call.id, if (call.roomId.isEmpty) 'room_id': roomId},
      title: title,
      isCaller: isCaller,
    );
  }

  /// Qo'ng'iroqni yaratgan odam: token yaratish javobining o'zida keladi.
  CallSession createdSession(String roomId, ChatCall call, {required String title}) =>
      CallSession.fromJson({...call.raw, if (call.roomId.isEmpty) 'room_id': roomId}, title: title, isCaller: true);

  /// Xona id'si → Tezkor advokat yozuvi. Ikkala ro'yxat ham ixtiyoriy
  /// ([mine] — mijozniki, [assigned] — advokatga biriktirilganlar); biri
  /// xato bersa, qolgani ishlatiladi (yozuvsiz xona baribir ishlaydi).
  Future<Map<String, ChatUrgentRecord>> urgentRecords({required bool mine, required bool assigned}) async {
    Future<List<ChatUrgentRecord>> load(Future<dynamic> Function() call) async {
      try {
        return mapList(listFrom(await call(), const ['items', 'data', 'requests']), ChatUrgentRecord.fromJson);
      } on ApiError {
        return const [];
      }
    }

    final lists = await Future.wait([
      if (assigned) load(_api.assignedUrgentRequests),
      if (mine) load(_api.myUrgentRequests),
    ]);
    return ChatUrgentRecord.byRoom(lists.expand((l) => l));
  }

  Future<ChatUrgentRecord> urgentRecord(String recordId) async =>
      ChatUrgentRecord.fromJson(dict(await _api.urgentRequest(recordId)));

  Future<void> completeUrgentChat(String recordId, String summary) => _api.completeUrgentChat(recordId, summary);

  /// Buyurtma xonasining qulfi; javobda shu buyurtma bo'lmasa null.
  Future<ChatOrderLock?> orderLock(String orderId) async =>
      ChatOrderLock.fromResponse(await _api.marketplaceOrder(orderId), orderId);
}
