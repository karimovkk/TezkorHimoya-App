import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_client_id.dart';

/// AI chatlar tarixi. Argument — mehmon rejimimi.
final aiChatsProvider =
    AsyncNotifierProvider.autoDispose.family<AiChatsController, List<AiChat>, bool>(AiChatsController.new);

/// `GET /clients/{clientId}/chats`. Ro'yxat yangi chat yaratilganda va javob
/// kelganda mahalliy yangilanadi (web kabi), to'liq yangilash — tortib yangilash.
/// 404 — bu `clientId` uchun hali chat yo'q (yangi mehmon yoki hali yozmagan
/// mijoz): xato emas, bo'sh tarix (`law/components/chat/ChatPage.tsx`).
class AiChatsController extends AsyncNotifier<List<AiChat>> {
  AiChatsController(this.guest);

  final bool guest;

  @override
  Future<List<AiChat>> build() async {
    // Boshqa hisobga kirilsa, tarix qayta yuklanadi.
    if (!guest) ref.watch(sessionProvider.select((s) => s.user?.id));
    final clientId = await resolveAiClientId(ref, guest: guest);
    try {
      return await ref.read(aiRepositoryProvider).chats(clientId, guest: guest);
    } on ApiError catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }

  /// Chatni ro'yxat boshiga qo'yadi. Ro'yxatda yo'q va nomsiz chat qo'shilmaydi.
  void touch(AiChat chat) {
    final list = state.value;
    if (list == null) return;
    AiChat? old;
    for (final c in list) {
      if (c.id == chat.id) {
        old = c;
        break;
      }
    }
    if (old == null && chat.title.isEmpty) return;
    final merged = old == null
        ? chat
        : old.copyWith(
            title: chat.title.isNotEmpty ? chat.title : null,
            lastMessage: chat.lastMessage,
            updatedAt: chat.updatedAt,
          );
    state = AsyncData([merged, ...list.where((c) => c.id != chat.id)]);
  }

  /// Ro'yxatdagi chat nomi ('' — topilmadi yoki nomsiz).
  String titleOf(String chatId) {
    for (final c in state.value ?? const <AiChat>[]) {
      if (c.id == chatId) return c.title;
    }
    return '';
  }
}
