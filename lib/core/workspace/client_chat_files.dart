import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Mijoz bilan chatlardagi fayl turi.
enum ChatFileKind { document, image, voice, video }

/// Chatdagi bitta fayl (xabar ichidagi `meta`: `file_name`, `download_url`, `mime_type`, `size`).
class ChatFileItem {
  const ChatFileItem({
    required this.roomId,
    required this.messageId,
    required this.name,
    required this.url,
    required this.kind,
    this.mimeType = '',
    this.size = 0,
    this.createdAt,
    this.fromClient = false,
  });

  final String roomId;
  final String messageId;
  final String name;

  /// Bearer bilan yuklanadigan havola (o'z backendimiz).
  final String url;
  final ChatFileKind kind;
  final String mimeType;
  final int size;
  final DateTime? createdAt;

  /// Mijoz yuborgan (aks holda — advokatning o'zi).
  final bool fromClient;

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  static ChatFileKind kindOf(String type, String mime, String name) {
    final t = type.toLowerCase(), m = mime.toLowerCase(), n = name.toLowerCase();
    if (t == 'voice' || t == 'audio' || m.startsWith('audio/')) return ChatFileKind.voice;
    if (t == 'image' || m.startsWith('image/') || RegExp(r'\.(png|jpe?g|gif|webp|heic|heif)$').hasMatch(n)) {
      return ChatFileKind.image;
    }
    if (t == 'video' || m.startsWith('video/')) return ChatFileKind.video;
    return ChatFileKind.document;
  }

  /// `GET /lawyers/me/clients/{id}/files` elementi (MD 2026-11-26 §2).
  static ChatFileItem? fromServer(Map<String, dynamic> d, {required String me}) {
    final url = str(d['download_url']).trim();
    if (url.isEmpty) return null;
    final name = str(d['file_name']).trim();
    final mime = str(d['mime_type']).trim();
    final sender = str(d['sender_user_id']).trim();
    return ChatFileItem(
      roomId: str(d['room_id']).trim(),
      messageId: str(d['message_id']).trim(),
      name: name.isEmpty ? 'file' : name,
      url: url,
      kind: kindOf(str(pick(d, const ['type', 'message_type'])), mime, name),
      mimeType: mime,
      size: intOf(d['size'], 0),
      createdAt: dateOf(d['created_at']),
      fromClient: sender.isNotEmpty && sender != me,
    );
  }

  /// Xabar JSON'idan (fayl yo'q bo'lsa — null).
  static ChatFileItem? fromMessage(String roomId, Map<String, dynamic> d, {required String me}) {
    final meta = dict(d['meta']);
    final file = dict(d['file']);
    String read(List<String> keys) => str(pick(meta, keys) ?? pick(file, keys) ?? pick(d, keys)).trim();
    final url = read(const ['download_url', 'file_url', 'url']);
    final name = read(const ['file_name', 'name', 'filename']);
    if (url.isEmpty) return null;
    final type = str(d['message_type']);
    final mime = read(const ['mime_type', 'content_type']);
    final sender = str(pickDefined(d, const ['sender_user_id', 'sender_id', 'senderId'])).trim();
    return ChatFileItem(
      roomId: roomId,
      messageId: str(d['id']).trim(),
      name: name.isEmpty ? 'file' : name,
      url: url,
      kind: kindOf(type, mime, name),
      mimeType: mime,
      size: intOf(pick(meta, const ['size', 'file_size']) ?? pick(file, const ['size']), 0),
      createdAt: dateOf(d['created_at']),
      fromClient: sender.isNotEmpty && sender != me,
    );
  }
}

/// Mijoz bilan chatlardagi fayllar (2026-11-26, egasi: "mijoz bilan chatdagi hujjat va rasmlar o'sha mijozning
/// papkasiga tushishi kerak, ovozli xabarlar va ularning matni ham"). Fayllar nusxalanmaydi — chatdan o'qiladi.
///
/// MD 2026-11-26 §2: `GET /lawyers/me/clients/{id}/files?limit=100&offset=` — server hamma ruxsat etilgan xonalar
/// bo'yicha sahifalaydi (eng yangisi birinchi), ko'pi bilan [maxFiles] ta. Endpoint yo'q (404/405, eski backend) —
/// avvalgi yo'l: mijoz xonalari → har xonaning xabarlari (≤ 10 xona). 403 `client_files_forbidden` — xato.
final clientChatFilesProvider = FutureProvider.autoDispose.family<List<ChatFileItem>, String>((ref, clientId) async {
  final api = ref.read(apiClientProvider);
  final me = ref.read(sessionProvider).user?.id ?? '';
  final base = '/lawyers/me/clients/${Uri.encodeComponent(clientId)}/files';
  try {
    final out = <ChatFileItem>[];
    var offset = 0;
    while (out.length < maxFiles) {
      final body = dict(await api.get(base, query: {'limit': '$pageSize', 'offset': '$offset'}));
      final items = listOf(body['items']);
      for (final it in items) {
        final f = ChatFileItem.fromServer(dict(it), me: me);
        if (f != null) out.add(f);
      }
      offset += items.length;
      final total = intOf(body['total'], 0);
      if (items.isEmpty || items.length < pageSize || offset >= total) break;
    }
    return out;
  } on ApiError catch (e) {
    if (e.status != 404 && e.status != 405) rethrow;
  }
  return _legacyFiles(api, clientId, me);
});

const pageSize = 100;
const maxFiles = 500;

Future<List<ChatFileItem>> _legacyFiles(ApiClient api, String clientId, String me) async {
  final detail = dict(await api.get('/lawyers/me/clients/${Uri.encodeComponent(clientId)}'));
  final rooms = <String>{};
  for (final c in listOf(detail['chats'])) {
    final id = str(pick(dict(c), const ['id', 'room_id'])).trim();
    if (id.isNotEmpty) rooms.add(id);
  }
  for (final o in listOf(detail['orders'])) {
    final d = dict(o);
    final id = str(pick(d, const ['secure_chat_room_id', 'room_id', 'chat_room_id'])).trim();
    if (id.isNotEmpty) rooms.add(id);
  }
  final out = <ChatFileItem>[];
  for (final room in rooms.take(10)) {
    try {
      final body = await api.get('/secure-chats/${Uri.encodeComponent(room)}/messages');
      for (final m in listFrom(body, const ['items', 'messages', 'data'])) {
        final f = ChatFileItem.fromMessage(room, dict(m), me: me);
        if (f != null) out.add(f);
      }
    } catch (_) {
      // Bitta xona o'qilmasa — qolganlari ko'rsatiladi.
    }
  }
  out.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
  return out;
}
