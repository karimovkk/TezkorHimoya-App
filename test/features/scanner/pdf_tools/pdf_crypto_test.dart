import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/scanner/pdf_tools/data/pdf_crypto.dart';

Uint8List _hex(String s) =>
    Uint8List.fromList([for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

String _str(List<int> b) => b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('AES-128', () {
    test('FIPS-197 C.1: one block both ways', () {
      final aes = Aes128(_hex('000102030405060708090a0b0c0d0e0f'));
      final out = Uint8List(16);
      aes.encryptBlock(_hex('00112233445566778899aabbccddeeff'), 0, out, 0);
      expect(_str(out), '69c4e0d86a7b0430d8cdb78070b4c55a');
      final back = Uint8List(16);
      aes.decryptBlock(out, 0, back, 0);
      expect(_str(back), '00112233445566778899aabbccddeeff');
    });

    test('SP 800-38A F.2.1: CBC blocks (the IV goes first, PKCS#7 tail)', () {
      final aes = Aes128(_hex('2b7e151628aed2a6abf7158809cf4f3c'));
      final iv = _hex('000102030405060708090a0b0c0d0e0f');
      final plain = _hex(
        '6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51'
        '30c81c46a35ce411e5fbc1191a0a52eff69f2445df4f9b17ad2b417be66c3710',
      );
      final out = aes.encryptCbc(iv, plain);
      expect(out.length, 16 + plain.length + 16, reason: 'a whole padding block');
      expect(
        _str(out.sublist(16, 16 + 64)),
        '7649abac8119b246cee98e9b12e9197d5086cb9b507219ee95db113a917678b2'
        '73bed6b8e3c1743b7116e69e222295163ff1caa1681fac09120eca307586e1a7',
      );
      expect(aes.decryptCbc(out), plain);
    });

    test('any length round-trips; a broken tail is refused', () {
      final rnd = math.Random(7);
      final aes = Aes128(List.generate(16, (_) => rnd.nextInt(256)));
      for (final n in [0, 1, 15, 16, 17, 1000]) {
        final data = Uint8List.fromList(List.generate(n, (_) => rnd.nextInt(256)));
        final iv = List.generate(16, (_) => rnd.nextInt(256));
        expect(aes.decryptCbc(aes.encryptCbc(iv, data)), data, reason: 'length $n');
      }
      final bad = aes.encryptCbc(List.filled(16, 1), [1, 2, 3]);
      bad[bad.length - 1] ^= 0x55;
      expect(aes.decryptCbc(bad), isNull);
      expect(aes.decryptCbc(Uint8List(20)), isNull, reason: 'not whole blocks');
    });
  });

  test('RC4: RFC 6229 key "Key" / "Plaintext"', () {
    final out = rc4('Key'.codeUnits, 'Plaintext'.codeUnits);
    expect(_str(out), 'bbf316e8d940af0ad3');
    expect(rc4('Key'.codeUnits, out), 'Plaintext'.codeUnits);
  });

  group('PDF standard security (R4, AESV2)', () {
    final id = _hex('9f2a6c1e00b4d3e5f60718293a4b5c6d');

    test('the right password opens with the same key; a wrong one does not', () {
      final sec = PdfStandardSecurity.create(userPassword: 'Tezkor2026', id: id, random: math.Random(1));
      expect(sec.revision, 4);
      expect(sec.aes, isTrue);
      expect((sec.o.length, sec.u.length, sec.key.length), (32, 32, 16));
      final open = PdfStandardSecurity.open(
        password: 'Tezkor2026',
        o: sec.o,
        u: sec.u,
        p: sec.p,
        id: id,
        revision: 4,
        aes: true,
      );
      expect(open, isNotNull);
      expect(open!.key, sec.key);
      for (final wrong in ['tezkor2026', 'Tezkor202', '', 'Tezkor2026 ']) {
        expect(
          PdfStandardSecurity.open(password: wrong, o: sec.o, u: sec.u, p: sec.p, id: id, revision: 4, aes: true),
          isNull,
          reason: wrong,
        );
      }
    });

    test('objects get their own keys; strings and streams round-trip', () {
      final sec = PdfStandardSecurity.create(userPassword: 'abcd', id: id, random: math.Random(2));
      final data = Uint8List.fromList(List.generate(300, (i) => i % 256));
      final a = sec.encrypt(5, 0, data, iv: List.filled(16, 9));
      final b = sec.encrypt(6, 0, data, iv: List.filled(16, 9));
      expect(_str(a) == _str(b), isFalse, reason: 'another object — another key');
      expect(sec.decrypt(5, 0, a), data);
      expect(sec.objectKey(5, 0).length, 16);
    });

    test('the owner value is fixed by both passwords (Algorithm 3, R3+)', () {
      final o1 = PdfStandardSecurity.ownerValue(
        owner: 'own'.codeUnits,
        user: 'usr'.codeUnits,
        revision: 4,
        keyBytes: 16,
      );
      final o2 = PdfStandardSecurity.ownerValue(
        owner: 'own'.codeUnits,
        user: 'usr'.codeUnits,
        revision: 4,
        keyBytes: 16,
      );
      final o3 = PdfStandardSecurity.ownerValue(
        owner: 'own'.codeUnits,
        user: 'usx'.codeUnits,
        revision: 4,
        keyBytes: 16,
      );
      expect(o1, o2);
      expect(_str(o1) == _str(o3), isFalse);
    });
  });

  test('password rule: 4–32 ASCII characters', () {
    expect(PdfPassword.isValid('abc'), isFalse);
    expect(PdfPassword.isValid('abcd'), isTrue);
    expect(PdfPassword.isValid('a' * 32), isTrue);
    expect(PdfPassword.isValid('a' * 33), isFalse);
    expect(PdfPassword.isValid('parol1'), isTrue);
    expect(PdfPassword.isValid("o'g'il1"), isTrue);
    expect(PdfPassword.isValid('паро ль'), isFalse, reason: 'Cyrillic is not in Latin-1 for old readers');
    expect(PdfPassword.isValid('oʻgʻil1'), isFalse, reason: 'the Uzbek okina is not ASCII');
  });
}
