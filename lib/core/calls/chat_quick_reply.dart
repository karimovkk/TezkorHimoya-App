import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/session_controller.dart';

/// "Xabar bilan javob berish" (iPhone'dagi "Respond with Text"): kiruvchi
/// qo'ng'iroq rad etiladi va tayyor qisqa javob shu chatga ketadi.
///
/// Yadroda: yozadi qo'ng'iroq bo'limi (jiringlash sahifasi), yuboradi chat
/// xonasi — ochiq bo'lsa darhol, ochilganda tarix yuklangach — oddiy xabar
/// sifatida (o'sha socket/REST yo'li, kontakt tekshiruvi bilan) va yozuvni
/// o'chiradi. Xona → matn; hisob almashsa — bo'shaydi.
final chatQuickReplyProvider = NotifierProvider<ChatQuickReplyController, Map<String, String>>(
  ChatQuickReplyController.new,
);

class ChatQuickReplyController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    return const {};
  }

  /// [roomId] xonasiga yuboriladigan javob (oldingisi bo'lsa — almashadi).
  void put(String roomId, String text) {
    final room = roomId.trim();
    final t = text.trim();
    if (room.isEmpty || t.isEmpty) return;
    state = Map.unmodifiable({...state, room: t});
  }

  /// Xonaning javobini oladi va o'chiradi (null — yo'q).
  String? take(String roomId) {
    final text = state[roomId];
    if (text == null) return null;
    state = Map.unmodifiable({...state}..remove(roomId));
    return text;
  }
}
