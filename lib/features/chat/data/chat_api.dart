import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Maxfiy chat HTTP chaqiruvlari (faqat [ApiClient] orqali).
///
/// Mijoz `POST /secure-chats` bilan xona YARATMAYDI: xonalar buyurtma,
/// so'rov va hujjatlardan keladi (report chat_notif-4).
class ChatApi {
  ChatApi(this._api);

  final ApiClient _api;

  static String _room(String roomId) => '/secure-chats/${Uri.encodeComponent(roomId)}';

  /// `GET /secure-chats` — mening xonalarim.
  Future<dynamic> rooms() => _api.get('/secure-chats');

  /// `GET /secure-chats/{roomId}` — xona ro'yxatda bo'lmasa (zaxira).
  Future<dynamic> room(String roomId) => _api.get(_room(roomId));

  /// `GET /secure-chats/{roomId}/messages` — butun tarix (sahifalash yo'q).
  /// Server xonani shu so'rovda o'qilgan deb belgilaydi.
  Future<dynamic> messages(String roomId) => _api.get('${_room(roomId)}/messages');

  /// `POST /secure-chats/{roomId}/messages` — faqat xona socketi yopiq bo'lsa
  /// (REST xabari boshqa ishtirokchiga jonli yetib bormaydi).
  Future<dynamic> sendText(String roomId, String content, {String replyToId = ''}) => _api.post(
    '${_room(roomId)}/messages',
    body: {
      'message_type': 'text',
      'content': content,
      'meta': {if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId},
    },
  );

  /// `POST /secure-chats/{roomId}/messages/upload` — bitta fayl (multipart).
  Future<dynamic> upload(
    String roomId, {
    required String path,
    required String fileName,
    required String messageType,
    String caption = '',
    String replyToId = '',
    void Function(double fraction)? onProgress,
  }) => _api.upload(
    '${_room(roomId)}/messages/upload',
    () => FormData.fromMap({
      'file': MultipartFile.fromFileSync(path, filename: fileName),
      'message_type': messageType,
      if (caption.isNotEmpty) 'content': caption,
      if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId,
    }),
    fields: caption.isEmpty ? null : {'content': caption},
    onProgress: onProgress,
  );

  /// `PATCH /secure-chats/{roomId}/settings` `{auto_delete_hours: 0|24|168|720}` —
  /// xabarlarni avtomatik o'chirish muddati (0 — o'chiq). 403 sessiyaga hodisa
  /// yubormaydi: bu hisobga yopiq amal shunchaki ekrandan olinadi.
  Future<dynamic> setAutoDelete(String roomId, int hours) =>
      ApiClient.withSilentForbidden(() => _api.patch('${_room(roomId)}/settings', body: {'auto_delete_hours': hours}));

  /// `DELETE /secure-chats/{roomId}` — chatni o'chirish (backend ~30 kun arxivda
  /// saqlaydi). 403 — amal ekrandan olinadi (sessiyaga hodisa yo'q).
  /// `PATCH /secure-chats/{id}/me-settings` — faqat o'zgargan maydonlar (`muted_until: null` — ovozni yoqish).
  Future<dynamic> setMeSettings(String roomId, Map<String, dynamic> body) =>
      _api.patch('${_room(roomId)}/me-settings', body: body);

  /// `POST /secure-chats/{id}/read` — tarixni yuklamasdan o'qilgan qiladi (`{up_to_message_id}` — shu xabargacha).
  Future<dynamic> markRead(String roomId, {String upToMessageId = ''}) =>
      _api.post('${_room(roomId)}/read', body: {if (upToMessageId.isNotEmpty) 'up_to_message_id': upToMessageId});

  /// `PATCH /secure-chats/{id}/messages/{mid}` — o'z matnli xabarini tahrirlash (48 soat ichida).
  Future<dynamic> editMessage(String roomId, String messageId, String content) =>
      _api.patch('${_room(roomId)}/messages/${Uri.encodeComponent(messageId)}', body: {'content': content});

  /// `DELETE …/messages/{mid}?for=me|everyone`.
  Future<dynamic> deleteMessage(String roomId, String messageId, {required bool everyone}) => _api.delete(
    '${_room(roomId)}/messages/${Uri.encodeComponent(messageId)}',
    query: {'for': everyone ? 'everyone' : 'me'},
  );

  /// `PUT …/reactions {emoji}` / `DELETE …/reactions/{emoji}`.
  Future<dynamic> addReaction(String roomId, String messageId, String emoji) =>
      _api.put('${_room(roomId)}/messages/${Uri.encodeComponent(messageId)}/reactions', body: {'emoji': emoji});

  Future<dynamic> removeReaction(String roomId, String messageId, String emoji) => _api.delete(
    '${_room(roomId)}/messages/${Uri.encodeComponent(messageId)}/reactions/${Uri.encodeComponent(emoji)}',
  );

  /// `GET /secure-chat-config` — ruxsat etilgan emojilar, tahrirlash/o'chirish oynalari.
  Future<dynamic> config() => _api.get('/secure-chat-config');

  /// TH AI javob variantlari (MD 2026-11-26 §4): faqat qoralama — xabar yubormaydi. Javob ~20 s.
  Future<dynamic> aiSuggestions(String roomId, {String messageId = '', required String locale}) => _api.post(
    '/api/ai/chat-suggestions',
    body: {'room_id': roomId, if (messageId.isNotEmpty) 'message_id': messageId, 'locale': locale},
    receiveTimeout: ApiClient.longReceiveTimeout,
  );

  Future<dynamic> deleteRoom(String roomId) => ApiClient.withSilentForbidden(() => _api.delete(_room(roomId)));

  /// `GET /secure-chats/{roomId}/messages/{messageId}/file` — Bearer bilan.
  Future<DownloadedFile> file(String roomId, String messageId) =>
      _api.download('${_room(roomId)}/messages/${Uri.encodeComponent(messageId)}/file');

  /// `GET /secure-chats/{roomId}/calls`.
  Future<dynamic> calls(String roomId) => _api.get('${_room(roomId)}/calls');

  /// `POST /secure-chats/{roomId}/calls` — `{call_type, title,
  /// participant_user_ids}`. [title] — "Audio qo'ng'iroq" / "Video qo'ng'iroq"
  /// (web `SecureChat.beginCall`), suhbatdosh ismi EMAS: qabul qiluvchida
  /// qo'ng'iroq nomi bo'lib chiqadi.
  ///
  /// [participantUserIds] — kimga jiringlaydi (suhbatdosh). Backend
  /// jiringlashni (`/ws/users/me` dagi `call.incoming`, `GET /calls/invited`)
  /// faqat taklif qilinganlarga yuboradi va rad etishni ularning qatoriga
  /// yozadi; ro'yxatsiz qo'ng'iroq faqat o'sha chat ochiq turganda ko'rinardi
  /// (backend shartnomasi: "qo'ng'iroq boshqa tomonga borishi uchun
  /// `participant_user_ids` berilishi kerak"; web buyurtma sahifalari ham
  /// `participantUserIds: [counterpartId]` yuboradi).
  Future<dynamic> startCall(
    String roomId, {
    required String callType,
    required String title,
    List<String> participantUserIds = const [],
  }) => _api.post(
    '${_room(roomId)}/calls',
    body: {
      'call_type': callType,
      'title': title,
      if (participantUserIds.isNotEmpty) 'participant_user_ids': participantUserIds,
    },
  );

  /// `GET /secure-chats/{roomId}/calls/{callId}/join-token` — LiveKit kirish ma'lumoti.
  Future<dynamic> joinToken(String roomId, String callId) =>
      _api.get('${_room(roomId)}/calls/${Uri.encodeComponent(callId)}/join-token');

  static String _call(String roomId, String callId) => '${_room(roomId)}/calls/${Uri.encodeComponent(callId)}';

  /// `PATCH /secure-chats/{roomId}/calls/{callId}/participants/{me}`
  /// `{status: declined}` — kiruvchi qo'ng'iroqni rad etish (chaqiruvchi
  /// biladi). Fondagi amal: 403 sessiyaga hodisa yubormaydi
  /// ([ApiClient.withSilentForbidden]), xato baribir tashlanadi.
  Future<dynamic> declineCall(String roomId, String callId, String userId) => ApiClient.withSilentForbidden(
    () => _api.patch(
      '${_call(roomId, callId)}/participants/${Uri.encodeComponent(userId)}',
      body: {'status': 'declined'},
    ),
  );

  /// `POST /secure-chats/{roomId}/calls/{callId}/end` `{}` — o'zim boshlagan
  /// osilib qolgan qo'ng'iroqni yangisidan oldin tugatish. 403 sessiyaga
  /// hodisa yubormaydi.
  Future<dynamic> endCall(String roomId, String callId) =>
      ApiClient.withSilentForbidden(() => _api.post('${_call(roomId, callId)}/end', body: const <String, dynamic>{}));

  static String _urgent(String recordId) => '/urgent-advokat/requests/${Uri.encodeComponent(recordId)}';

  /// `GET /urgent-advokat/requests/me` — mijozning Tezkor advokat so'rovlari
  /// (xonani yozuvga bog'lash uchun, `secure_chat_room_id`).
  Future<dynamic> myUrgentRequests() => _api.get('/urgent-advokat/requests/me');

  /// `GET /urgent-advokat/requests/assigned` — advokatga biriktirilganlar
  /// (rol siyosatida `urgent_jobs` ochiq bo'lsagina).
  Future<dynamic> assignedUrgentRequests() => _api.get('/urgent-advokat/requests/assigned');

  /// `GET /urgent-advokat/requests/{id}` — bitta yozuv (holat, `lifecycle`, baholash oynasi).
  Future<dynamic> urgentRequest(String recordId) => _api.get(_urgent(recordId));

  /// `POST /urgent-advokat/requests/{id}/chat/complete` `{summary}` — chat
  /// konsultatsiyasini yakunlash (mijozga 403, allaqachon yakunlangan — 409).
  Future<void> completeUrgentChat(String recordId, String summary) =>
      _api.post('${_urgent(recordId)}/chat/complete', body: {'summary': summary});

  /// `GET /marketplace/me/orders/{orderId}` — buyurtma xonasining qulfi uchun.
  Future<dynamic> marketplaceOrder(String orderId) =>
      _api.get('/marketplace/me/orders/${Uri.encodeComponent(orderId)}');
}
