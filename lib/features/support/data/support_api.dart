import 'dart:math';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Yordam (operator bilan suhbat) HTTP chaqiruvlari — faqat [ApiClient]
/// orqali. Xodim (call-center) yo'llari bu yerda yo'q.
///
/// Web: `law/lib/services/support.ts`.
class SupportApi {
  SupportApi(this._api);

  final ApiClient _api;

  /// Sahifa hajmining yuqori chegarasi (web `SUPPORT_PAGE_MAX`).
  static const pageMax = 100;

  static int _cap(int n) => n.clamp(1, pageMax);
  static String _enc(String id) => Uri.encodeComponent(id);

  /// `GET /support/tickets/me?limit=&offset=&status=` — mening murojaatlarim.
  /// [status]: aniq holat yoki guruh (`active`/`closed`).
  Future<dynamic> myTickets({int limit = 20, int offset = 0, String? status}) =>
      _api.get('/support/tickets/me', query: {'limit': _cap(limit), 'offset': max(0, offset), 'status': status});

  /// `GET /support/tickets/{id}`.
  Future<dynamic> ticket(String id) => _api.get('/support/tickets/${_enc(id)}');

  /// `POST /support/tickets` — yangi murojaat.
  Future<dynamic> create(Map<String, dynamic> body) => _api.post('/support/tickets', body: body);

  /// `GET /support/tickets/{id}/messages?order=&limit=&offset=`.
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) => _api.get(
    '/support/tickets/${_enc(id)}/messages',
    query: {'order': order, 'limit': _cap(limit), 'offset': max(0, offset)},
  );

  /// `POST /support/tickets/{id}/messages` — matnli xabar (fayl yuborilmaydi).
  Future<dynamic> send(String id, String text) => _api.post(
    '/support/tickets/${_enc(id)}/messages',
    body: {'message': text, 'content': text, 'message_type': 'text', 'attachments': <Object>[]},
  );

  /// `POST /support/tickets/{id}/reopen {reason}` — yakunlangan suhbatni qayta ochish.
  Future<dynamic> reopen(String id, String reason) =>
      _api.post('/support/tickets/${_enc(id)}/reopen', body: {'reason': reason});

  /// `GET /support/meta` — kategoriyalar, muhimlik va holatlar.
  Future<dynamic> meta() => _api.get('/support/meta');

  /// Operator yuborgan fayl — faqat Bearer bilan ([ApiClient.download]).
  Future<DownloadedFile> download(String path) => _api.download(path);

  /// `GET /calendar/business-hours` — qo'ng'iroq markazi ish vaqti (Toshkent).
  Future<dynamic> businessHours() => _api.get('/calendar/business-hours');

  /// `GET /secure-chats/{room}/calls/{call}` — operator qo'ng'irog'i holati.
  Future<dynamic> call(String roomId, String callId) => _api.get('/secure-chats/${_enc(roomId)}/calls/${_enc(callId)}');

  /// `GET /secure-chats/{room}/calls/{call}/join-token` — LiveKit kirish ma'lumoti.
  Future<dynamic> joinToken(String roomId, String callId) =>
      _api.get('/secure-chats/${_enc(roomId)}/calls/${_enc(callId)}/join-token');
}
