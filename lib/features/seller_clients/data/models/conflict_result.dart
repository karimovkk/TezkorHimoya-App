/// Manfaatlar to'qnashuvi tekshiruvi — `POST /conflicts/check`.
///
/// So'rov: `{phone?, pinfl?, opponent?, representatives[]}`; javob:
/// `{status: clear | potential_conflict, matches: [{case_id, case_number,
/// client_record_id, title, reason}]}`.
///
/// Web: `checkConflict` (`law/lib/services/backend.ts`).
library;

import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Bitta tekshiruv so'rovi. Bo'sh qiymatlar yuborilmaydi; vakillar — doim
/// (bo'sh ro'yxat ham, web kabi).
@immutable
class ConflictQuery {
  const ConflictQuery({this.phone = '', this.pinfl = '', this.opponent = '', this.representatives = const []});

  /// E.164 (`+998901234567`) yoki ''.
  final String phone;
  final String pinfl;
  final String opponent;
  final List<String> representatives;

  /// Tekshiradigan narsa yo'q.
  bool get isEmpty => phone.isEmpty && pinfl.isEmpty && opponent.isEmpty && representatives.isEmpty;

  Map<String, dynamic> toJson() => {
    if (phone.isNotEmpty) 'phone': phone,
    if (pinfl.isNotEmpty) 'pinfl': pinfl,
    if (opponent.isNotEmpty) 'opponent': opponent,
    'representatives': representatives,
  };

  @override
  bool operator ==(Object other) =>
      other is ConflictQuery &&
      other.phone == phone &&
      other.pinfl == pinfl &&
      other.opponent == opponent &&
      listEquals(other.representatives, representatives);

  @override
  int get hashCode => Object.hash(phone, pinfl, opponent, Object.hashAll(representatives));
}

/// Bitta moslik: boshqa ish (`case_id`, `case_number`) yoki mijozlar
/// bazasidagi yozuv (`client_record_id`) va sababi (`reason` — kod).
@immutable
class ConflictMatch {
  const ConflictMatch({
    this.caseId = '',
    this.caseNumber = '',
    this.clientRecordId = '',
    this.title = '',
    this.reason = '',
  });

  final String caseId;
  final String caseNumber;
  final String clientRecordId;
  final String title;

  /// `phone_match`, `pinfl_match`, `opponent_match`,
  /// `counterparty_text_match`, `representative_text_match` (boshqasi ham bo'lishi mumkin).
  final String reason;

  factory ConflictMatch.fromJson(Map<String, dynamic> d) => ConflictMatch(
    caseId: str(d['case_id']).trim(),
    caseNumber: str(d['case_number']).trim(),
    clientRecordId: str(d['client_record_id']).trim(),
    title: str(d['title']).trim(),
    reason: str(d['reason']).trim(),
  );

  /// Bir xil moslikni ikki marta ko'rsatmaslik uchun kalit.
  String get key => [caseId, caseNumber, clientRecordId, title, reason].join('|');

  @override
  bool operator ==(Object other) => other is ConflictMatch && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Tekshiruv natijasi.
@immutable
class ConflictResult {
  const ConflictResult({required this.potential, this.matches = const []});

  /// To'qnashuv topilmadi.
  static const clear = ConflictResult(potential: false);

  /// `status: potential_conflict`.
  final bool potential;
  final List<ConflictMatch> matches;

  /// Ekranda ko'rsatiladigan mosliklar soni (web — 8 tagacha).
  static const shownLimit = 8;

  factory ConflictResult.fromJson(Map<String, dynamic> d) => ConflictResult(
    potential: str(d['status']).trim().toLowerCase() == 'potential_conflict',
    matches: mapList(d['matches'], ConflictMatch.fromJson),
  );

  /// Bir nechta tekshiruv (har qarshi tomon alohida) bitta natijaga:
  /// bittasida ehtimol bo'lsa — ehtimol; mosliklar takrorlanmaydi.
  static ConflictResult merge(Iterable<ConflictResult> results) {
    var potential = false;
    final seen = <String>{};
    final matches = <ConflictMatch>[];
    for (final r in results) {
      potential = potential || r.potential;
      for (final m in r.matches) {
        if (seen.add(m.key)) matches.add(m);
      }
    }
    return ConflictResult(potential: potential, matches: matches);
  }

  @override
  bool operator ==(Object other) =>
      other is ConflictResult && other.potential == potential && listEquals(other.matches, matches);

  @override
  int get hashCode => Object.hash(potential, Object.hashAll(matches));
}
