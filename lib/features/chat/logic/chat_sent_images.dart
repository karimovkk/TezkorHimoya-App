import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shu telefondan yuborilgan rasmlar: server xabari → telefondagi fayl (2026-11-28, Telegram'dagidek: yuborilgan
/// rasm serverdan qayta yuklanmaydi, pufakcha bo'sh qutiga aylanib miltillamaydi). Faqat xotirada va faqat yo'l
/// (rasmning o'zi emas); fayl o'chgan bo'lsa (kamera surati xona yopilganda o'chadi) — serverdan.
class ChatSentImages {
  final _paths = <String, String>{};

  /// Ko'pi bilan shuncha yozuv (eskisi tushib qoladi).
  static const limit = 200;

  static String _key(String roomId, String messageId) => '$roomId/$messageId';

  void put(String roomId, String messageId, String path) {
    if (messageId.isEmpty || path.isEmpty) return;
    final key = _key(roomId, messageId);
    _paths.remove(key);
    _paths[key] = path;
    while (_paths.length > limit) {
      _paths.remove(_paths.keys.first);
    }
  }

  String? pathOf(String roomId, String messageId) => _paths[_key(roomId, messageId)];
}

final chatSentImagesProvider = Provider<ChatSentImages>((ref) => ChatSentImages());
