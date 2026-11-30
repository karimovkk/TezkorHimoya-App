import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

// Hisobdan chiqish (SecureStore.clear): tokenlar va sessiya bilan birga ishdagi
// tasdiqlangan AI natijalari (`case_ai.*`, w3-ai-work) ham o'chadi; boshqa
// kalitlarga tegilmaydi.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('clear() removes tokens, the session and every case_ai.* result; other keys stay', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'a',
      'refresh_token': 'r',
      'session_user': '{}',
      'case_ai.u1.c1.summary': 'xulosa',
      'case_ai.u1.c2.timeline': 'xronologiya',
      'case_ai.u2.c9.questions': 'savollar',
      'other_key': 'keep',
    });
    const raw = FlutterSecureStorage();
    final store = SecureStore();
    await store.clear();
    final left = await raw.readAll();
    expect(left.keys.where((k) => k.startsWith(SecureStore.caseAiPrefix)), isEmpty);
    expect(left.containsKey('access_token'), isFalse);
    expect(left.containsKey('session_user'), isFalse);
    expect(left['other_key'], 'keep');
  });
}
