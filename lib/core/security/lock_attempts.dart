import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/security/lock_config.dart';

/// Noto'g'ri PIN-kod urinishlari (`SecureStore.appLockAttemptsKey`):
/// `{v, uid, failed, until, at}`. Ilova o'chirib-yoqilsa ham saqlanadi —
/// urinishlar chegarasini "ilovani yopib" chetlab bo'lmaydi.
///
/// [until] va [at] — devor soati bo'yicha epoch millisoniyalar; [until] null —
/// kutish yo'q.
@immutable
class LockAttempts {
  const LockAttempts({required this.uid, required this.failed, required this.at, this.until});

  /// Urinishlar nolga qaytarilgan yozuv.
  LockAttempts.zero(this.uid, DateTime now) : failed = 0, until = null, at = now.millisecondsSinceEpoch;

  static const version = 1;

  /// `DateTime` chegarasi (±8,64·10¹⁵ ms): undan tashqari vaqt — buzilgan yozuv.
  static const maxEpochMs = 8640000000000000;

  final String uid;

  /// Ketma-ket xatolar soni.
  final int failed;

  /// Kutish tugaydigan vaqt (epoch ms) yoki null.
  final int? until;

  /// Oxirgi urinish vaqti (epoch ms).
  final int at;

  DateTime get atTime => DateTime.fromMillisecondsSinceEpoch(at);
  DateTime? get untilTime => until == null ? null : DateTime.fromMillisecondsSinceEpoch(until!);

  /// JSON satridan. Xato — [LockRecordException].
  static LockAttempts parse(String raw) {
    if (raw.isEmpty) throw const LockRecordException(LockRecordKind.invalid);
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const LockRecordException(LockRecordKind.invalid);
    }
    return LockAttempts.fromJson(decoded);
  }

  factory LockAttempts.fromJson(Object? raw) {
    if (raw is! Map) throw const LockRecordException(LockRecordKind.invalid);
    final j = {for (final e in raw.entries) '${e.key}': e.value};
    checkVersion(j);
    final uid = j['uid'];
    final failed = j['failed'];
    final until = j['until'];
    final at = j['at'];
    if (uid is! String || uid.isEmpty) throw const LockRecordException(LockRecordKind.invalid);
    if (failed is! int || failed < 0) throw const LockRecordException(LockRecordKind.invalid);
    if (until != null && (until is! int || until.abs() > maxEpochMs)) {
      throw const LockRecordException(LockRecordKind.invalid);
    }
    if (at is! int || at.abs() > maxEpochMs) throw const LockRecordException(LockRecordKind.invalid);
    return LockAttempts(uid: uid, failed: failed, until: until as int?, at: at);
  }

  Map<String, Object?> toJson() => {'v': version, 'uid': uid, 'failed': failed, 'until': until, 'at': at};

  String encode() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) =>
      other is LockAttempts && other.uid == uid && other.failed == failed && other.until == until && other.at == at;

  @override
  int get hashCode => Object.hash(uid, failed, until, at);

  @override
  String toString() => 'LockAttempts(failed: $failed, until: $until, at: $at)';
}
