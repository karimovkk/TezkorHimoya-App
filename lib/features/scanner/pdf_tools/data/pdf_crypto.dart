import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show md5;

/// AES-128 blok shifri (FIPS-197) — PDF parolida (AESV2) ishlatiladi. Tashqi
/// paketsiz, sof Dart: fon isolate'da ham, testda ham ishlaydi. Jadvalli
/// (T-table) usul — 20 MB skan telefonda bir necha soniyada shifrlanadi.
final class Aes128 {
  Aes128(List<int> key) : _enc = _expand(key), _dec = Uint32List(44) {
    _invertKey();
  }

  final Uint32List _enc;
  final Uint32List _dec;

  static Uint32List _expand(List<int> key) {
    if (key.length != 16) throw ArgumentError.value(key.length, 'key', 'AES-128 needs 16 bytes');
    final s = _AesTables.sbox;
    final w = Uint32List(44);
    for (var i = 0; i < 4; i++) {
      w[i] = (key[4 * i] << 24) | (key[4 * i + 1] << 16) | (key[4 * i + 2] << 8) | key[4 * i + 3];
    }
    var rcon = 1;
    for (var i = 4; i < 44; i++) {
      var t = w[i - 1];
      if (i % 4 == 0) {
        // RotWord + SubWord + Rcon.
        t = ((s[(t >> 16) & 0xFF] << 24) | (s[(t >> 8) & 0xFF] << 16) | (s[t & 0xFF] << 8) | s[t >> 24]) ^ (rcon << 24);
        rcon = _AesTables.xtime(rcon);
      }
      w[i] = w[i - 4] ^ t;
    }
    return w;
  }

  /// Teskari shifr kalitlari (raundlar teskari tartibda, ichkilariga InvMixColumns).
  void _invertKey() {
    final s = _AesTables.sbox;
    final t0 = _AesTables.td0, t1 = _AesTables.td1, t2 = _AesTables.td2, t3 = _AesTables.td3;
    for (var r = 0; r <= 10; r++) {
      for (var c = 0; c < 4; c++) {
        _dec[4 * r + c] = _enc[4 * (10 - r) + c];
      }
    }
    // `td[sbox[x]]` — x baytining InvMixColumns ustuni.
    for (var i = 4; i < 40; i++) {
      final v = _dec[i];
      _dec[i] = t0[s[v >> 24]] ^ t1[s[(v >> 16) & 0xFF]] ^ t2[s[(v >> 8) & 0xFF]] ^ t3[s[v & 0xFF]];
    }
  }

  static int _word(Uint8List b, int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  static void _put(Uint8List b, int o, int v) {
    b[o] = (v >> 24) & 0xFF;
    b[o + 1] = (v >> 16) & 0xFF;
    b[o + 2] = (v >> 8) & 0xFF;
    b[o + 3] = v & 0xFF;
  }

  /// 16 bayt [input] ([inOff] dan) → [out] ([outOff] ga).
  void encryptBlock(Uint8List input, int inOff, Uint8List out, int outOff) {
    final k = _enc;
    final t0 = _AesTables.te0, t1 = _AesTables.te1, t2 = _AesTables.te2, t3 = _AesTables.te3;
    final s = _AesTables.sbox;
    var s0 = _word(input, inOff) ^ k[0];
    var s1 = _word(input, inOff + 4) ^ k[1];
    var s2 = _word(input, inOff + 8) ^ k[2];
    var s3 = _word(input, inOff + 12) ^ k[3];
    for (var r = 1; r < 10; r++) {
      final o = 4 * r;
      final a = t0[s0 >> 24] ^ t1[(s1 >> 16) & 0xFF] ^ t2[(s2 >> 8) & 0xFF] ^ t3[s3 & 0xFF] ^ k[o];
      final b = t0[s1 >> 24] ^ t1[(s2 >> 16) & 0xFF] ^ t2[(s3 >> 8) & 0xFF] ^ t3[s0 & 0xFF] ^ k[o + 1];
      final c = t0[s2 >> 24] ^ t1[(s3 >> 16) & 0xFF] ^ t2[(s0 >> 8) & 0xFF] ^ t3[s1 & 0xFF] ^ k[o + 2];
      final d = t0[s3 >> 24] ^ t1[(s0 >> 16) & 0xFF] ^ t2[(s1 >> 8) & 0xFF] ^ t3[s2 & 0xFF] ^ k[o + 3];
      s0 = a;
      s1 = b;
      s2 = c;
      s3 = d;
    }
    _put(out, outOff, _last(s, s0, s1, s2, s3) ^ k[40]);
    _put(out, outOff + 4, _last(s, s1, s2, s3, s0) ^ k[41]);
    _put(out, outOff + 8, _last(s, s2, s3, s0, s1) ^ k[42]);
    _put(out, outOff + 12, _last(s, s3, s0, s1, s2) ^ k[43]);
  }

  /// 16 bayt shifrlangan [input] → ochiq [out].
  void decryptBlock(Uint8List input, int inOff, Uint8List out, int outOff) {
    final k = _dec;
    final t0 = _AesTables.td0, t1 = _AesTables.td1, t2 = _AesTables.td2, t3 = _AesTables.td3;
    final si = _AesTables.inverse;
    var s0 = _word(input, inOff) ^ k[0];
    var s1 = _word(input, inOff + 4) ^ k[1];
    var s2 = _word(input, inOff + 8) ^ k[2];
    var s3 = _word(input, inOff + 12) ^ k[3];
    for (var r = 1; r < 10; r++) {
      final o = 4 * r;
      final a = t0[s0 >> 24] ^ t1[(s3 >> 16) & 0xFF] ^ t2[(s2 >> 8) & 0xFF] ^ t3[s1 & 0xFF] ^ k[o];
      final b = t0[s1 >> 24] ^ t1[(s0 >> 16) & 0xFF] ^ t2[(s3 >> 8) & 0xFF] ^ t3[s2 & 0xFF] ^ k[o + 1];
      final c = t0[s2 >> 24] ^ t1[(s1 >> 16) & 0xFF] ^ t2[(s0 >> 8) & 0xFF] ^ t3[s3 & 0xFF] ^ k[o + 2];
      final d = t0[s3 >> 24] ^ t1[(s2 >> 16) & 0xFF] ^ t2[(s1 >> 8) & 0xFF] ^ t3[s0 & 0xFF] ^ k[o + 3];
      s0 = a;
      s1 = b;
      s2 = c;
      s3 = d;
    }
    _put(out, outOff, _last(si, s0, s3, s2, s1) ^ k[40]);
    _put(out, outOff + 4, _last(si, s1, s0, s3, s2) ^ k[41]);
    _put(out, outOff + 8, _last(si, s2, s1, s0, s3) ^ k[42]);
    _put(out, outOff + 12, _last(si, s3, s2, s1, s0) ^ k[43]);
  }

  static int _last(Uint8List box, int a, int b, int c, int d) =>
      (box[a >> 24] << 24) | (box[(b >> 16) & 0xFF] << 16) | (box[(c >> 8) & 0xFF] << 8) | box[d & 0xFF];

  /// CBC + PKCS#7: natija — [iv] (16 bayt) va shifrlangan matn (PDF'dagi AESV2 shakli).
  Uint8List encryptCbc(List<int> iv, List<int> data) {
    if (iv.length != 16) throw ArgumentError.value(iv.length, 'iv');
    final pad = 16 - data.length % 16;
    final out = Uint8List(16 + data.length + pad);
    out.setRange(0, 16, iv);
    out.setRange(16, 16 + data.length, data);
    out.fillRange(16 + data.length, out.length, pad);
    for (var o = 16; o < out.length; o += 16) {
      for (var i = 0; i < 16; i++) {
        out[o + i] ^= out[o - 16 + i];
      }
      encryptBlock(out, o, out, o);
    }
    return out;
  }

  /// [encryptCbc] ning teskarisi (oldida 16 bayt IV). Buzilgan (uzunlik yoki
  /// to'ldiruvchi noto'g'ri) — null.
  Uint8List? decryptCbc(List<int> data) {
    if (data.length < 32 || data.length % 16 != 0) return null;
    final src = data is Uint8List ? data : Uint8List.fromList(data);
    final out = Uint8List(src.length - 16);
    for (var o = 16; o < src.length; o += 16) {
      decryptBlock(src, o, out, o - 16);
      for (var i = 0; i < 16; i++) {
        out[o - 16 + i] ^= src[o - 16 + i];
      }
    }
    final pad = out.last;
    if (pad < 1 || pad > 16 || pad > out.length) return null;
    for (var i = out.length - pad; i < out.length; i++) {
      if (out[i] != pad) return null;
    }
    return Uint8List.sublistView(out, 0, out.length - pad);
  }
}

/// AES jadvallari: S-blok GF(2⁸) dan hisoblanadi (qo'lda yozilgan 256 son yo'q).
abstract final class _AesTables {
  static int xtime(int a) => ((a << 1) ^ ((a & 0x80) != 0 ? 0x1B : 0)) & 0xFF;

  static int _mul(int a, int b) {
    var r = 0;
    var x = a;
    var y = b;
    while (y > 0) {
      if (y & 1 != 0) r ^= x;
      x = xtime(x);
      y >>= 1;
    }
    return r;
  }

  static final Uint8List sbox = _sbox();
  static final Uint8List inverse = () {
    final out = Uint8List(256);
    for (var i = 0; i < 256; i++) {
      out[sbox[i]] = i;
    }
    return out;
  }();

  static Uint8List _sbox() {
    final out = Uint8List(256);
    int rotl(int x, int n) => ((x << n) | (x >> (8 - n))) & 0xFF;
    var p = 1, q = 1;
    do {
      // p ×= 3, q ÷= 3 (q — p ning teskarisi).
      p = (p ^ (p << 1) ^ ((p & 0x80) != 0 ? 0x1B : 0)) & 0xFF;
      q ^= q << 1;
      q ^= q << 2;
      q ^= q << 4;
      q &= 0xFF;
      if (q & 0x80 != 0) q ^= 0x09;
      out[p] = q ^ rotl(q, 1) ^ rotl(q, 2) ^ rotl(q, 3) ^ rotl(q, 4) ^ 0x63;
    } while (p != 1);
    out[0] = 0x63;
    return out;
  }

  static Uint32List _table(int Function(int x) word, int rotate) {
    final out = Uint32List(256);
    for (var x = 0; x < 256; x++) {
      final v = word(x);
      out[x] = rotate == 0 ? v : ((v >> rotate) | (v << (32 - rotate))) & 0xFFFFFFFF;
    }
    return out;
  }

  static int _te(int x) {
    final s = sbox[x];
    return (_mul(s, 2) << 24) | (s << 16) | (s << 8) | _mul(s, 3);
  }

  static int _tdWord(int x) {
    final s = inverse[x];
    return (_mul(s, 14) << 24) | (_mul(s, 9) << 16) | (_mul(s, 13) << 8) | _mul(s, 11);
  }

  static final Uint32List te0 = _table(_te, 0);
  static final Uint32List te1 = _table(_te, 8);
  static final Uint32List te2 = _table(_te, 16);
  static final Uint32List te3 = _table(_te, 24);
  static final Uint32List td0 = _table(_tdWord, 0);
  static final Uint32List td1 = _table(_tdWord, 8);
  static final Uint32List td2 = _table(_tdWord, 16);
  static final Uint32List td3 = _table(_tdWord, 24);
}

/// RC4 oqim shifri — PDF parol qiymatlari (/O, /U) va eski (R2–R3) fayllar uchun.
Uint8List rc4(List<int> key, List<int> data) {
  final s = Uint8List(256);
  for (var i = 0; i < 256; i++) {
    s[i] = i;
  }
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + s[i] + key[i % key.length]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  final out = Uint8List(data.length);
  var i = 0;
  j = 0;
  for (var k = 0; k < data.length; k++) {
    i = (i + 1) & 0xFF;
    j = (j + s[i]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
    out[k] = data[k] ^ s[(s[i] + s[j]) & 0xFF];
  }
  return out;
}

/// PDF "Standard" xavfsizligi (ISO 32000-1, 7.6.3): ochish paroli (user) va
/// tasodifiy egasi paroli (owner).
///
/// - Yozish: R4 + AESV2 (AES-128) — iPhone (PDFKit), Android'dagi PDF
///   ilovalari, Acrobat va Preview ochadi.
/// - O'qish: R4 (AESV2 yoki RC4), R3 va R2 (RC4) — ilovaning o'z skanlari
///   va oddiy PDF'lar uchun ([open]).
///
/// Parol baytlari — Latin-1 (R2–R4 cheklovi): ilova faqat ASCII belgilarni
/// qabul qiladi ([PdfPassword.isValid]). Parol hech qayerda saqlanmaydi.
final class PdfStandardSecurity {
  PdfStandardSecurity._({
    required this.revision,
    required this.aes,
    required this.key,
    required this.o,
    required this.u,
    required this.p,
    required this.id,
    required this.encryptMetadata,
  });

  /// Algoritm 2–5 dagi to'ldiruvchi (32 bayt).
  static const padding = <int>[
    0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08, //
    0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
  ];

  /// Hamma ruxsatlar (chop etish, nusxa, izoh …) — parolni bilgan odam uchun.
  static const allowAll = -4;

  final int revision;

  /// Oqim va satrlar AES-128 (AESV2) bilan, aks holda RC4.
  final bool aes;

  /// Fayl kaliti (R2 — 5 bayt, qolgani — 16 bayt).
  final Uint8List key;
  final Uint8List o;
  final Uint8List u;
  final int p;

  /// Trailer /ID ning birinchi qiymati.
  final Uint8List id;
  final bool encryptMetadata;

  /// Yangi fayl uchun (R4, AESV2): [userPassword] — ochish paroli, egasi
  /// paroli tasodifiy (32 bayt) va hech qayerga yozilmaydi.
  factory PdfStandardSecurity.create({required String userPassword, required Uint8List id, math.Random? random}) {
    final rnd = random ?? math.Random.secure();
    final user = PdfPassword.bytesOf(userPassword);
    final owner = Uint8List.fromList(List.generate(32, (_) => rnd.nextInt(256)));
    const revision = 4;
    final o = ownerValue(owner: owner, user: user, revision: revision, keyBytes: 16);
    final key = fileKey(user: user, o: o, p: allowAll, id: id, revision: revision, keyBytes: 16);
    final u = userValue(key: key, id: id, revision: revision);
    return PdfStandardSecurity._(
      revision: revision,
      aes: true,
      key: key,
      o: o,
      u: u,
      p: allowAll,
      id: id,
      encryptMetadata: true,
    );
  }

  /// O'qish: parol to'g'ri bo'lsa — kalit, aks holda null. [keyBits] — /Length
  /// (R2 da 40); [aes] — /CF ichidagi /CFM /AESV2.
  static PdfStandardSecurity? open({
    required String password,
    required List<int> o,
    required List<int> u,
    required int p,
    required List<int> id,
    required int revision,
    int keyBits = 128,
    bool aes = false,
    bool encryptMetadata = true,
  }) {
    if (revision < 2 || revision > 4 || o.length < 32 || u.length < 32) return null;
    final keyBytes = revision == 2 ? 5 : (keyBits ~/ 8).clamp(5, 16);
    final user = PdfPassword.bytesOf(password);
    final oo = Uint8List.fromList(o.sublist(0, 32));
    final ids = Uint8List.fromList(id);
    final key = fileKey(
      user: user,
      o: oo,
      p: p,
      id: ids,
      revision: revision,
      keyBytes: keyBytes,
      encryptMetadata: encryptMetadata,
    );
    final expected = userValue(key: key, id: ids, revision: revision);
    final n = revision == 2 ? 32 : 16;
    for (var i = 0; i < n; i++) {
      if (expected[i] != u[i]) return null;
    }
    return PdfStandardSecurity._(
      revision: revision,
      aes: aes,
      key: key,
      o: oo,
      u: Uint8List.fromList(u.sublist(0, 32)),
      p: p,
      id: ids,
      encryptMetadata: encryptMetadata,
    );
  }

  static Uint8List _padded(List<int> password) {
    final out = Uint8List(32);
    final n = math.min(32, password.length);
    out.setRange(0, n, password);
    out.setRange(n, 32, padding);
    return out;
  }

  static Uint8List _md5(List<int> data) => Uint8List.fromList(md5.convert(data).bytes);

  /// Algoritm 3: /O qiymati.
  static Uint8List ownerValue({
    required List<int> owner,
    required List<int> user,
    required int revision,
    required int keyBytes,
  }) {
    var h = _md5(_padded(owner.isEmpty ? user : owner));
    if (revision >= 3) {
      for (var i = 0; i < 50; i++) {
        h = _md5(h.sublist(0, keyBytes));
      }
    }
    final k = h.sublist(0, revision == 2 ? 5 : keyBytes);
    var x = rc4(k, _padded(user));
    if (revision >= 3) {
      for (var i = 1; i <= 19; i++) {
        x = rc4([for (final b in k) b ^ i], x);
      }
    }
    return x;
  }

  /// Algoritm 2: fayl kaliti.
  static Uint8List fileKey({
    required List<int> user,
    required List<int> o,
    required int p,
    required List<int> id,
    required int revision,
    required int keyBytes,
    bool encryptMetadata = true,
  }) {
    final buf = BytesBuilder(copy: false)
      ..add(_padded(user))
      ..add(o)
      ..add([p & 0xFF, (p >> 8) & 0xFF, (p >> 16) & 0xFF, (p >> 24) & 0xFF])
      ..add(id);
    if (revision >= 4 && !encryptMetadata) buf.add(const [0xFF, 0xFF, 0xFF, 0xFF]);
    var h = _md5(buf.takeBytes());
    if (revision >= 3) {
      for (var i = 0; i < 50; i++) {
        h = _md5(h.sublist(0, keyBytes));
      }
    }
    return h.sublist(0, keyBytes);
  }

  /// Algoritm 4 (R2) va 5 (R3+): /U qiymati (32 bayt).
  static Uint8List userValue({required List<int> key, required List<int> id, required int revision}) {
    if (revision == 2) return rc4(key, padding);
    var x = rc4(key, _md5([...padding, ...id]));
    for (var i = 1; i <= 19; i++) {
      x = rc4([for (final b in key) b ^ i], x);
    }
    return Uint8List(32)..setRange(0, 16, x);
  }

  /// Algoritm 1: [num]-obyekt kaliti.
  Uint8List objectKey(int num, int gen) {
    final h = _md5([
      ...key,
      num & 0xFF,
      (num >> 8) & 0xFF,
      (num >> 16) & 0xFF,
      gen & 0xFF,
      (gen >> 8) & 0xFF,
      if (aes) ...const [0x73, 0x41, 0x6C, 0x54],
    ]);
    return h.sublist(0, math.min(key.length + 5, 16));
  }

  /// [num]-obyektdagi satr yoki oqimni shifrlaydi ([iv] — AES uchun 16 tasodifiy bayt).
  Uint8List encrypt(int num, int gen, List<int> data, {required List<int> iv}) {
    final k = objectKey(num, gen);
    return aes ? Aes128(k).encryptCbc(iv, data) : rc4(k, data);
  }

  /// [encrypt] ning teskarisi; buzilgan AES ma'lumot — null.
  Uint8List? decrypt(int num, int gen, List<int> data) {
    final k = objectKey(num, gen);
    return aes ? Aes128(k).decryptCbc(data) : rc4(k, data);
  }
}

/// PDF paroli qoidalari: 4–32 ta belgi, faqat ASCII (lotin harflari, raqamlar
/// va belgilar) — eski PDF ilovalari ham bir xil o'qisin.
abstract final class PdfPassword {
  static const minLength = 4;
  static const maxLength = 32;

  static bool isAscii(String s) => s.codeUnits.every((c) => c >= 0x20 && c <= 0x7E);

  static bool isValid(String s) => s.length >= minLength && s.length <= maxLength && isAscii(s);

  /// Parol baytlari (Latin-1, 32 tagacha).
  static Uint8List bytesOf(String s) {
    final units = s.codeUnits;
    final n = math.min(32, units.length);
    return Uint8List.fromList([for (var i = 0; i < n; i++) units[i] & 0xFF]);
  }
}
