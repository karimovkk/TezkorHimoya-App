import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/pbkdf2.dart';

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  // Vektorlar Python `hashlib.pbkdf2_hmac('sha256', ...)` bilan tekshirilgan.
  group('pbkdf2HmacSha256 vectors', () {
    final password = utf8.encode('password');
    final salt = utf8.encode('salt');

    test('password/salt, 1 iteration', () {
      expect(
        _hex(pbkdf2HmacSha256(password, salt, 1, 32)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
    });

    test('password/salt, 2 iterations', () {
      expect(
        _hex(pbkdf2HmacSha256(password, salt, 2, 32)),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });

    test('password/salt, 4096 iterations', () {
      expect(
        _hex(pbkdf2HmacSha256(password, salt, 4096, 32)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
    });

    test('passwd/salt, 1 iteration, 64 bytes (two blocks)', () {
      expect(
        _hex(pbkdf2HmacSha256(utf8.encode('passwd'), salt, 1, 64)),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
        '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
      );
    });

    test('ASCII PIN "1357", salt 00..0f, 50 000 iterations', () {
      final s = List<int>.generate(16, (i) => i);
      expect(
        _hex(pbkdf2HmacSha256(ascii.encode('1357'), s, 50000, 32)),
        'bcea9166031ab9b2b6d6b75a9726baaca5a87c597f57d6b71279fb17fec8a01b',
      );
    });

    test('a shorter key is the prefix of the longer one', () {
      final long = pbkdf2HmacSha256(password, salt, 2, 32);
      final short = pbkdf2HmacSha256(password, salt, 2, 20);
      expect(short.length, 20);
      expect(short, long.sublist(0, 20));
    });

    test('iterations or length below 1 → ArgumentError', () {
      expect(() => pbkdf2HmacSha256(password, salt, 0, 32), throwsArgumentError);
      expect(() => pbkdf2HmacSha256(password, salt, 1, 0), throwsArgumentError);
    });
  });

  group('constantTimeEquals', () {
    test('equal', () => expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue));
    test('first byte differs', () => expect(constantTimeEquals([9, 2, 3], [1, 2, 3]), isFalse));
    test('last byte differs', () => expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse));
    test('length mismatch', () => expect(constantTimeEquals([1, 2, 3], [1, 2]), isFalse));
    test('empty lists are equal', () => expect(constantTimeEquals(const [], const []), isTrue));
  });
}
