import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// AI yordamchi HTTP chaqiruvlari (`law/lib/api.ts`).
///
/// - `{clientId}` — kirgan foydalanuvchining `/auth/me` `id` si, mehmon uchun
///   qurilmadagi tasodifiy UUID.
/// - Mehmon so'rovlari tokensiz yuboriladi (`authorized: false`): Bearer ham,
///   refresh ham yo'q. Mehmon tokeni (`X-Guest-Token`) bo'lsa — sarlavhada
///   (2026-11-23: u `POST .../chats` javobining sarlavhasida keladi).
/// - AI javobi `POST .../messages` javobining o'zida keladi va 1 daqiqadan
///   oshishi mumkin — [ApiClient.longReceiveTimeout]. AI WebSocket ochilmaydi.
class AiApi {
  AiApi(this._client);

  final ApiClient _client;

  String _chats(String clientId) => '/clients/${Uri.encodeComponent(clientId)}/chats';

  String _chat(String clientId, String chatId) => '${_chats(clientId)}/${Uri.encodeComponent(chatId)}';

  /// Mehmon tokeni sarlavhasi.
  static const guestTokenHeader = 'X-Guest-Token';

  static Map<String, String>? _guestHeaders(bool guest, String? token) =>
      guest && token != null && token.trim().isNotEmpty ? {guestTokenHeader: token.trim()} : null;

  /// `GET /clients/{clientId}/chats`
  Future<dynamic> listChats(String clientId, {required bool guest, String? guestToken}) =>
      _client.send('GET', _chats(clientId), authorized: !guest, headers: _guestHeaders(guest, guestToken));

  /// `POST /clients/{clientId}/chats {title}`. Mehmonda javob sarlavhasidagi
  /// `X-Guest-Token` ham qaytadi (null — kelmadi).
  Future<({dynamic data, String? guestToken})> createChat(
    String clientId,
    String title, {
    required bool guest,
    String? guestToken,
  }) async {
    if (!guest) return (data: await _client.send('POST', _chats(clientId), body: {'title': title}), guestToken: null);
    final r = await _client.sendWithHeaders(
      'POST',
      _chats(clientId),
      body: {'title': title},
      authorized: false,
      headers: _guestHeaders(true, guestToken),
    );
    return (data: r.data, guestToken: r.headers.value(guestTokenHeader));
  }

  /// `GET /clients/{clientId}/chats/{chatId}`
  Future<dynamic> chat(String clientId, String chatId, {required bool guest, String? guestToken}) =>
      _client.send('GET', _chat(clientId, chatId), authorized: !guest, headers: _guestHeaders(guest, guestToken));

  /// `POST /clients/{clientId}/chats/{chatId}/messages {content}`
  Future<dynamic> postMessage(
    String clientId,
    String chatId,
    String content, {
    required bool guest,
    String? guestToken,
  }) => _client.send(
    'POST',
    '${_chat(clientId, chatId)}/messages',
    body: {'content': content},
    receiveTimeout: ApiClient.longReceiveTimeout,
    authorized: !guest,
    headers: _guestHeaders(guest, guestToken),
  );

  /// `GET /contracts/{id}/file` — Bearer bilan, PDF yoki DOCX.
  Future<DownloadedFile> contractFile(String contractId) =>
      _client.download('/contracts/${Uri.encodeComponent(contractId)}/file');
}
