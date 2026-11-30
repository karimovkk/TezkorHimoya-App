import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';

/// Profilning to'ldirilishi kerak bo'lgan qismlari — "Profilni
/// tahrirlash" tepasidagi "Profil N% to'ldirilgan" qatori (web
/// `SellerProfileEditor` dagi "To'ldirilmagan" ro'yxati bilan aynan bir xil
/// tartib va tarkib). Tartib — formadagi joylashuv bo'yicha.
enum ProfileItem {
  /// Profil rasmi.
  photo,

  /// E-pochta (hisob yozuvi).
  email,

  /// Viloyat.
  region,

  /// Tillar.
  languages,

  /// Advokatlik guvohnomasi tasdiqlangan (faqat advokat).
  license,

  /// Kasbiy yo'nalishlar.
  areas,

  /// "O'zim haqimda".
  bio,
}

/// To'liqlik hisobi — formadagi hozirgi (saqlanmagan ham) qiymatlardan.
/// Foiz — shu ro'yxat bo'yicha (bajarilgan / jami), ro'yxat va foiz doim
/// mos: "75 %" yonida yetishmayotganlarning aynan o'zi turadi. Jins,
/// ixtisoslik va ish tarixi yo'q — web ularni faqat brauzerda saqlaydi.
/// Formada yo'q qism hisobga olinmaydi (to'ldirib bo'lmaydigan qism foizni
/// tushirib turmasin).
@immutable
class ProfileCompleteness {
  const ProfileCompleteness._(this.items, this.missing);

  /// [advocate] — advokat (guvohnoma ham hisobga olinadi); [licenseStatus] —
  /// `advocate_status_verification_status` (`approved` yoki `verified` —
  /// tasdiqlangan). Bo'shliqdan iborat matn — bo'sh.
  factory ProfileCompleteness.of({
    required bool advocate,
    required String photo,
    required String email,
    required String region,
    required List<String> languages,
    required String licenseStatus,
    required List<String> areas,
    required String bio,
  }) {
    final status = licenseStatus.trim().toLowerCase();
    final done = <ProfileItem, bool>{
      ProfileItem.photo: photo.trim().isNotEmpty,
      ProfileItem.email: email.trim().isNotEmpty,
      ProfileItem.region: region.trim().isNotEmpty,
      ProfileItem.languages: languages.any((s) => s.trim().isNotEmpty),
      if (advocate) ProfileItem.license: status == PracticeStatus.approved || status == 'verified',
      ProfileItem.areas: areas.any((s) => s.trim().isNotEmpty),
      ProfileItem.bio: bio.trim().isNotEmpty,
    };
    return ProfileCompleteness._(
      [
        for (final i in ProfileItem.values)
          if (done.containsKey(i)) i,
      ],
      [
        for (final i in ProfileItem.values)
          if (done[i] == false) i,
      ],
    );
  }

  /// Hisobga olinadigan qismlar (yuristda guvohnoma yo'q).
  final List<ProfileItem> items;

  /// Yetishmayotganlar — formadagi tartibda.
  final List<ProfileItem> missing;

  /// 0–100, butun.
  int get percent => items.isEmpty ? 100 : ((items.length - missing.length) * 100 / items.length).round();

  bool get complete => missing.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is ProfileCompleteness && listEquals(other.items, items) && listEquals(other.missing, missing);

  @override
  int get hashCode => Object.hash(Object.hashAll(items), Object.hashAll(missing));
}
