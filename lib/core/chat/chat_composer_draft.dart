import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/session_controller.dart';

/// Chat yozish maydoniga qo'yiladigan qoralama (MD 2026-11-26 §5 — TH AI tayyorlagan "Mijozga savollar").
/// [chatQuickReplyProvider] dan farqi: bu matn YUBORILMAYDI — xona ochilganda yozish maydoniga tushadi,
/// advokat tahrirlab o'zi yuboradi. Xona → matn; hisob almashsa — bo'shaydi.
final chatComposerDraftProvider = NotifierProvider<ChatComposerDraftController, Map<String, String>>(
  ChatComposerDraftController.new,
);

class ChatComposerDraftController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    return const {};
  }

  void put(String roomId, String text) {
    final room = roomId.trim();
    final t = text.trim();
    if (room.isEmpty || t.isEmpty) return;
    state = Map.unmodifiable({...state, room: t});
  }

  /// Xonaning qoralamasini oladi va o'chiradi (null — yo'q).
  String? take(String roomId) {
    final text = state[roomId];
    if (text == null) return null;
    state = Map.unmodifiable({...state}..remove(roomId));
    return text;
  }
}
