import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Qulf yozuvi buzilgan ([invalid]) yoki ilovaning bu versiyasi tanimaydigan
/// yangi shaklda ([unsupported]). Har ikkisida qulf "yopiq" qoladi (xato holati).
enum LockRecordKind { invalid, unsupported }

/// Yozuvni o'qib bo'lmadi. Matnida yozuv mazmuni yo'q.
class LockRecordException implements Exception {
  const LockRecordException(this.kind);

  final LockRecordKind kind;

  @override
  String toString() => 'LockRecordException(${kind.name})';
}

Never _invalid() => throw const LockRecordException(LockRecordKind.invalid);

/// `v` maydoni: yo'q, son emas yoki < 1 — buzilgan; > [supported] — yangi shakl.
void checkVersion(Map<String, Object?> j, {int supported = 1}) {
  final v = j['v'];
  if (v is! int || v < 1) _invalid();
  if (v > supported) throw const LockRecordException(LockRecordKind.unsupported);
}

Map<String, Object?> _map(Object? j) {
  if (j is! Map) _invalid();
  return {for (final e in j.entries) '${e.key}': e.value};
}

bool _bool(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! bool) _invalid();
  return v;
}

int _int(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! int) _invalid();
  return v;
}

String _str(Map<String, Object?> j, String key) {
  final v = j[key];
  if (v is! String) _invalid();
  return v;
}

/// Qat'iy base64: to'g'ri alifbo, to'ldirish va aynan [bytes] bayt.
Uint8List _b64(Map<String, Object?> j, String key, int bytes) {
  final s = _str(j, key);
  if (s.isEmpty || s.length % 4 != 0 || !RegExp(r'^[A-Za-z0-9+/]+={0,2}$').hasMatch(s)) _invalid();
  final Uint8List out;
  try {
    out = base64.decode(s);
  } on FormatException {
    _invalid();
  }
  if (out.length != bytes || base64.encode(out) != s) _invalid();
  return out;
}

/// Backend bilan keyinchalik moslanadigan yagona qism (PIN va biometrik
/// belgi hech qachon telefondan chiqmaydi).
@immutable
class LockSettings {
  const LockSettings({required this.enabled, required this.biometric, required this.delaySec, required this.updatedAt});

  final bool enabled;
  final bool biometric;

  /// Avtomatik qulflash kechikishi (soniya, 0..3600).
  final int delaySec;

  /// Oxirgi o'zgarish vaqti (ISO-8601, UTC).
  final String updatedAt;

  factory LockSettings.fromJson(Object? raw) {
    final j = _map(raw);
    final delay = _int(j, 'delay_sec');
    return LockSettings(
      enabled: _bool(j, 'enabled'),
      biometric: _bool(j, 'biometric'),
      // Chegaradan tashqari — darhol (qat'iyroq tomonga).
      delaySec: delay < 0 || delay > 3600 ? 0 : delay,
      updatedAt: _str(j, 'updated_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'biometric': biometric,
    'delay_sec': delaySec,
    'updated_at': updatedAt,
  };

  LockSettings copyWith({bool? enabled, bool? biometric, int? delaySec, String? updatedAt}) => LockSettings(
    enabled: enabled ?? this.enabled,
    biometric: biometric ?? this.biometric,
    delaySec: delaySec ?? this.delaySec,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is LockSettings &&
      other.enabled == enabled &&
      other.biometric == biometric &&
      other.delaySec == delaySec &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(enabled, biometric, delaySec, updatedAt);

  @override
  String toString() => 'LockSettings(enabled: $enabled, biometric: $biometric, delay: $delaySec)';
}

/// PIN-kod xeshi (PBKDF2-HMAC-SHA256). Faqat himoyalangan xotirada.
/// [toString] da tuz va xesh chiqarilmaydi.
@immutable
class PinRecord {
  const PinRecord({
    required this.iter,
    required this.len,
    required this.salt,
    required this.hash,
    required this.setAt,
    this.alg = algorithm,
  });

  static const algorithm = 'pbkdf2-sha256';
  static const saltBytes = 16;
  static const hashBytes = 32;
  static const minIter = 10000;
  static const maxIter = 2000000;

  final String alg;
  final int iter;

  /// PIN-kod uzunligi (4..6).
  final int len;
  final Uint8List salt;
  final Uint8List hash;
  final String setAt;

  factory PinRecord.fromJson(Object? raw) {
    final j = _map(raw);
    return PinRecord(
      alg: _str(j, 'alg'),
      iter: _int(j, 'iter'),
      len: _int(j, 'len'),
      salt: _b64(j, 'salt', saltBytes),
      hash: _b64(j, 'hash', hashBytes),
      setAt: _str(j, 'set_at'),
    )..validate();
  }

  /// Yozuv tekshiruvi: algoritm, takrorlar, uzunlik, tuz va xesh o'lchami.
  void validate() {
    if (alg != algorithm) _invalid();
    if (iter < minIter || iter > maxIter) _invalid();
    if (len < 4 || len > 6) _invalid();
    if (salt.length != saltBytes || hash.length != hashBytes) _invalid();
  }

  Map<String, Object?> toJson() => {
    'alg': alg,
    'iter': iter,
    'len': len,
    'salt': base64.encode(salt),
    'hash': base64.encode(hash),
    'set_at': setAt,
  };

  @override
  String toString() => 'PinRecord($alg, iter: $iter, len: $len)';
}

/// Ilova qulfi yozuvi (`SecureStore.appLockKey`):
/// `{v, uid, settings, pin, bio: {token}}`. Hisobga bog'langan ([uid]).
@immutable
class LockConfig {
  const LockConfig({required this.uid, required this.settings, required this.pin, this.bioToken});

  static const version = 1;

  final String uid;
  final LockSettings settings;
  final PinRecord pin;

  /// Biometrik ma'lumotlar holati belgisi (o'zgarganini bilish uchun); null — yo'q.
  final String? bioToken;

  /// JSON satridan. Xato — [LockRecordException] (bo'sh satr ham buzilgan).
  static LockConfig parse(String raw) {
    if (raw.isEmpty) _invalid();
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      _invalid();
    }
    return LockConfig.fromJson(decoded);
  }

  factory LockConfig.fromJson(Object? raw) {
    final j = _map(raw);
    checkVersion(j);
    final uid = _str(j, 'uid');
    if (uid.isEmpty) _invalid();
    final bio = j['bio'];
    String? token;
    if (bio != null) {
      final b = _map(bio);
      final t = b['token'];
      if (t != null && t is! String) _invalid();
      token = t as String?;
    }
    return LockConfig(
      uid: uid,
      settings: LockSettings.fromJson(j['settings']),
      pin: PinRecord.fromJson(j['pin']),
      bioToken: token,
    );
  }

  Map<String, Object?> toJson() => {
    'v': version,
    'uid': uid,
    'settings': settings.toJson(),
    'pin': pin.toJson(),
    'bio': {'token': bioToken},
  };

  String encode() => jsonEncode(toJson());

  LockConfig copyWith({LockSettings? settings, PinRecord? pin, String? bioToken, bool clearBioToken = false}) =>
      LockConfig(
        uid: uid,
        settings: settings ?? this.settings,
        pin: pin ?? this.pin,
        bioToken: clearBioToken ? null : (bioToken ?? this.bioToken),
      );

  @override
  String toString() => 'LockConfig($settings, $pin, bio: ${bioToken == null ? 'yo\'q' : 'bor'})';
}
