import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_text.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_timeline.dart';

SecureMessage _m(String id, String type, String content) => SecureMessage.fromJson({
  'id': id,
  'sender_user_id': 'u-1',
  'message_type': type,
  'content': content,
  'created_at': '2026-11-28T10:00:0${id.length}Z',
});

/// Rasmiylashtirish va hisob-kitob haqidagi tizim izohlari bu nashrda chiqmaydi; odam yozgan xabar — doim chiqadi.
void main() {
  test('system notices about settlement are hidden, the rest stay', () {
    expect(isHiddenNotice('system', "Buyurtma uchun to'lov qabul qilindi"), isTrue);
    expect(isHiddenNotice('system', 'Оплата подтверждена'), isTrue);
    expect(isHiddenNotice('system', 'Mutaxassis ishni boshladi'), isFalse);
    expect(isHiddenNotice('text', "To'lovni qachon qilaman?"), isFalse, reason: 'a person wrote it');
    expect(isSkippedMessage(_m('m1', 'reaction', '👍')), isTrue);
  });

  test('the timeline drops hidden notices', () {
    var order = 0;
    MessageEntry entry(SecureMessage m) => MessageEntry(key: m.id, message: m, order: order++);
    final entries = [
      entry(_m('a', 'system', "To'lov qabul qilindi")),
      entry(_m('bb', 'system', 'Chat ochildi')),
      entry(_m('ccc', 'text', 'Salom')),
    ];
    final kept = sortEntries(entries).whereType<MessageEntry>().map((e) => e.message.id);
    expect(kept, ['bb', 'ccc']);
  });
}
