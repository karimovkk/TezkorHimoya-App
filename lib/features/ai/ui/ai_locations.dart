import 'package:tezkor_himoya_app/core/router/routes.dart';

/// AI suhbat yo'li: kirgan mijoz uchun `Routes.aiChat`, mehmon uchun
/// `Routes.guestAi/<chatId>` (router ikkalasini ham `AiChatScreen` ga ulaydi).
///
/// [question] — yangi chat ochilishi bilan darhol yuboriladigan savol
/// (`?q=`, web'dagi `/portal/client/ai?q=` kabi). Bo'sh bo'lsa qo'shilmaydi.
String aiChatLocation(String chatId, {required bool guest, String question = ''}) {
  final path = guest ? '${Routes.guestAi}/${Uri.encodeComponent(chatId)}' : Routes.aiChat(chatId);
  final q = question.trim();
  return q.isEmpty ? path : '$path?q=${Uri.encodeQueryComponent(q)}';
}
