import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Javobi kutilayotgan "yangi chat"lar: birinchi savolda yaratilgan haqiqiy
/// chat id → o'sha suhbat holatining `draftKey` i.
///
/// Javob kutilayotganda suhbat holati ekrandan chiqilsa ham yashaydi
/// (`AiChatController.send`, `ref.keepAlive`). Chat tarixdan qayta ochilsa,
/// ekran yangi holat yaratmaydi (u faqat `GET` qilib, javobsiz savol va bo'sh
/// yozish maydonini ko'rsatardi), shu tirik holatga ulanadi: kutish va kelgan
/// javob ko'rinadi, savol ikkinchi marta yuborilmaydi.
final aiPendingDraftsProvider = Provider<AiPendingDrafts>((ref) => AiPendingDrafts());

class AiPendingDrafts {
  final _keys = <String, int>{};

  /// null — bu chat uchun javob kutayotgan "yangi chat" holati yo'q.
  int? draftKeyOf(String chatId, {required bool guest}) => _keys[_key(chatId, guest)];

  void add(String chatId, {required bool guest, required int draftKey}) => _keys[_key(chatId, guest)] = draftKey;

  void remove(String chatId, {required bool guest, required int draftKey}) {
    final k = _key(chatId, guest);
    if (_keys[k] == draftKey) _keys.remove(k);
  }

  static String _key(String chatId, bool guest) => '${guest ? 'guest' : 'client'}/$chatId';
}
