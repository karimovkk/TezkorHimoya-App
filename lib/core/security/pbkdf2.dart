import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 (RFC 8018): [password] va [salt] dan [length] baytli
/// kalit, [iterations] takror bilan. Bir necha blokli (32 baytdan uzun) kalit
/// ham. Xato matnida parol bo'lmaydi.
Uint8List pbkdf2HmacSha256(List<int> password, List<int> salt, int iterations, int length) {
  if (iterations < 1) throw ArgumentError.value(iterations, 'iterations', 'kamida 1');
  if (length < 1) throw ArgumentError.value(length, 'length', 'kamida 1');
  final hmac = Hmac(sha256, password);
  const hLen = 32;
  final blocks = (length + hLen - 1) ~/ hLen;
  final out = Uint8List(blocks * hLen);
  final first = Uint8List(salt.length + 4)..setRange(0, salt.length, salt);
  final t = Uint8List(hLen);
  for (var i = 1; i <= blocks; i++) {
    first[salt.length] = (i >> 24) & 0xff;
    first[salt.length + 1] = (i >> 16) & 0xff;
    first[salt.length + 2] = (i >> 8) & 0xff;
    first[salt.length + 3] = i & 0xff;
    var u = hmac.convert(first).bytes;
    t.setAll(0, u);
    for (var j = 1; j < iterations; j++) {
      u = hmac.convert(u).bytes;
      for (var k = 0; k < hLen; k++) {
        t[k] ^= u[k];
      }
    }
    out.setRange((i - 1) * hLen, i * hLen, t);
  }
  t.fillRange(0, hLen, 0);
  if (out.length == length) return out;
  final key = Uint8List.fromList(Uint8List.sublistView(out, 0, length));
  out.fillRange(0, out.length, 0);
  return key;
}

/// Ikki bayt ketma-ketligini doimiy vaqtda solishtiradi (butun uzunlik
/// bo'ylab XOR yig'iladi — birinchi farqda to'xtamaydi). Uzunlik farq qilsa — false.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
