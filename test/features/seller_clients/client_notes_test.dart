// Mijozning "Holat tafsilotlari" va "Izoh"i: 2026-11-28 dan alohida `situation` va `notes` (backend 2026-11-27);
// eski yozuvlardagi sarlavhali `notes` kartada ajratib ko'rsatiladi.
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_notes.dart';

void main() {
  test('the input sends situation and notes as separate fields', () {
    const input = ClientInput(name: 'Ali Valiyev', situation: ' Ishdan bo\'shatildi. ', notes: ' Kechqurun ');
    final body = input.toJson();
    expect(body['situation'], "Ishdan bo'shatildi.");
    expect(body['notes'], 'Kechqurun');
    expect(const ClientInput(name: 'A B').toJson().containsKey('situation'), isFalse, reason: 'empty is not sent');
  });

  test('only a note — read as is', () {
    expect(ClientNotes.parse('Izoh'), (situation: '', notes: 'Izoh'));
    expect(ClientNotes.of(situation: '', notes: ' Izoh '), (situation: '', notes: 'Izoh'));
  });

  test('a separate situation wins; notes stay as written', () {
    expect(ClientNotes.of(situation: ' Holat ', notes: 'Izoh:\nmatn'), (situation: 'Holat', notes: 'Izoh:\nmatn'));
  });

  test('an old headed note is split back (not migrated by the backend)', () {
    const text = "Holat tafsilotlari:\nIshdan bo'shatildi, 2 oy maosh berilmagan.\n\nIzoh:\nQo'ng'iroq kechqurun";
    expect(ClientNotes.of(situation: '', notes: text), (
      situation: "Ishdan bo'shatildi, 2 oy maosh berilmagan.",
      notes: "Qo'ng'iroq kechqurun",
    ));
    expect(ClientNotes.parse('Holat tafsilotlari:\nBirinchi.\n\nIkkinchi.'), (
      situation: 'Birinchi.\n\nIkkinchi.',
      notes: '',
    ));
  });
}
