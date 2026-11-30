import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';

void main() {
  test('finds phones, emails, links and handles', () {
    expect(findContacts('Menga +998 90 123 45 67 ga yozing').map((h) => h.kind), [ContactKind.phone]);
    expect(findContacts('pochta: ali@example.com').first.kind, ContactKind.email);
    expect(findContacts('sayt: www.example.uz').first.kind, ContactKind.link);
    expect(findContacts('telegram: @ali_lawyer').isNotEmpty, isTrue);
  });

  test('ordinary legal text is not a contact', () {
    expect(findContacts('2015–2023 yillarda Oila kodeksining 39-moddasi bo\'yicha'), isEmpty);
    expect(findContacts('Telegram orqali emas, shu yerda yozing'), isEmpty);
    expect(findContacts('Manba: https://lex.uz/docs/123'), isEmpty);
  });

  test('chat allows zoom links', () {
    expect(chatContacts('Uchrashuv: https://zoom.us/j/123456'), isEmpty);
    expect(maskContacts('raqam 901234567'), 'raqam •••');
  });

  test('request guard only checks peer-text endpoints', () {
    expect(contactKindsInRequest('POST', '/secure-chats/r1/messages', body: {'content': 'ali@example.com', 'message_type': 'text'}),
        [ContactKind.email]);
    expect(contactKindsInRequest('POST', '/auth/login', body: {'phone': '+998901234567'}), isEmpty);
    expect(contactKindsInRequest('GET', '/secure-chats/r1/messages'), isEmpty);
    // Mashina maydonlari (id, url, status) tekshirilmaydi.
    expect(contactKindsInRequest('POST', '/orders', body: {'service_id': '998901234567', 'details': {'note': 'salom'}}), isEmpty);
  });
}
