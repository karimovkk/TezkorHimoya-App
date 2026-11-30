import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';

/// Qo'lda qo'shiladigan mijoz (Tezkor Himoyadan tashqari) —
/// `POST /lawyers/me/clients {name, phone?, pinfl?, company?, opponents[],
/// representatives[], situation?, notes?}`. `situation` — holat tafsilotlari, 4000 belgigacha (backend
/// 2026-11-27 javobi; avval `notes` ichida sarlavha bilan yozilardi — endi alohida).
///
/// JShShIR va telefon faqat shu so'rovda ketadi: saqlanmaydi, log qilinmaydi.
///
/// Web: `createLawyerClient` (`law/lib/services/backend.ts`), `NewClientModal`.
@immutable
class ClientInput {
  const ClientInput({
    required this.name,
    this.phone = '',
    this.pinfl = '',
    this.company = '',
    this.opponents = const [],
    this.representatives = const [],
    this.situation = '',
    this.notes = '',
  });

  final String name;

  /// E.164 (`+998901234567`) yoki ''.
  final String phone;
  final String pinfl;
  final String company;
  final List<String> opponents;
  final List<String> representatives;

  /// Holat tafsilotlari: nima bo'lgan, qachon va mijozga nima kerak.
  final String situation;
  final String notes;

  /// `situation` chegarasi (backend: 422 `client_situation_invalid`, `max_length: 4000`).
  static const situationMax = 4000;

  /// Bir nechta qiymat: vergul, nuqtali vergul yoki yangi qator bilan
  /// ajratilgan, bo'shlar tashlanadi, takrorlanganlari (katta-kichik harfdan
  /// qat'i nazar) bir marta.
  static List<String> splitValues(String text) => mergeValues(const [], text.split(RegExp(r'[,;\n]')));

  /// [current] ga [added] qo'shiladi (trim, bo'shlarsiz, takrorlanmasdan).
  static List<String> mergeValues(List<String> current, Iterable<String> added) {
    final out = <String>[];
    final seen = <String>{};
    for (final v in [...current, ...added]) {
      final s = v.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (s.isNotEmpty && seen.add(s.toLowerCase())) out.add(s);
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    if (phone.isNotEmpty) 'phone': phone,
    if (pinfl.isNotEmpty) 'pinfl': pinfl,
    if (company.trim().isNotEmpty) 'company': company.trim(),
    'opponents': opponents,
    'representatives': representatives,
    if (situation.trim().isNotEmpty) 'situation': situation.trim(),
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };

  /// Saqlashdan oldingi tekshiruvlar. Backend bitta `opponent` oladi:
  /// birinchi so'rov — telefon, JShShIR, birinchi qarshi tomon va vakillar;
  /// qolgan qarshi tomonlar — alohida (ko'pi bilan [maxExtraOpponents] ta).
  /// Tekshiradigan narsa yo'q — bo'sh ro'yxat.
  List<ConflictQuery> get conflictQueries {
    final first = ConflictQuery(
      phone: phone,
      pinfl: pinfl,
      opponent: opponents.isEmpty ? '' : opponents.first,
      representatives: representatives,
    );
    return [
      if (!first.isEmpty) first,
      for (final o in opponents.skip(1).take(maxExtraOpponents)) ConflictQuery(opponent: o),
    ];
  }

  /// Birinchisidan keyingi qarshi tomonlar uchun qo'shimcha tekshiruvlar soni.
  static const maxExtraOpponents = 4;
}
