import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_message.dart';

/// `GET /clients/{clientId}/chats/{chatId}` — bitta suhbatning xabarlari.
///
/// Javob ro'yxat yoki `messages` / `items` / `data` ichida keladi. Ba'zan
/// shartnomalar top-level `contracts` da keladi: ular shartnomasi yo'q oxirgi
/// AI xabariga biriktiriladi. Web manbasi: `law/lib/api.ts` (`getChatMessages`).
class AiThread {
  const AiThread(this.messages);

  final List<AiMessage> messages;

  factory AiThread.fromJson(Object? body) {
    final messages =
        listFrom(body, const ['messages', 'items', 'data']).map(AiMessage.fromJson).toList();
    final top = AiContract.listFrom(dict(body)['contracts']);
    if (top.isNotEmpty) {
      for (var i = messages.length - 1; i >= 0; i--) {
        if (messages[i].role != AiRole.assistant) continue;
        if (messages[i].contracts.isEmpty) messages[i] = messages[i].copyWith(contracts: top);
        break;
      }
    }
    return AiThread(messages);
  }
}
