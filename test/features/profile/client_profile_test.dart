import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/client_profile.dart';

void main() {
  test('GET /clients/me: account fields', () {
    final p = ClientProfile.fromJson({
      'name': ' Dilnoza Karimova ',
      'phone': '+998901234567',
      'email': 'dilnoza@mail.uz',
      'avatar_url': 'data:image/jpeg;base64,/9j/4AAQ',
    });
    expect(p.name, 'Dilnoza Karimova');
    expect(p.phone, '+998901234567');
    expect(p.email, 'dilnoza@mail.uz');
    expect(p.avatarUrl, startsWith('data:image/jpeg'));
  });

  test('missing fields: empty strings', () {
    final p = ClientProfile.fromJson({'name': 'Ali'});
    expect(p.email, '');
    expect(p.avatarUrl, '');
  });
}
