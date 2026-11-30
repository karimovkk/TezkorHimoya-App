/// Kasbiy profil qoidalari (web `SellerProfileEditor.tsx`).
library;

import 'package:flutter/foundation.dart' show immutable;

/// Jami ishlar to'liq va qisman yutuqlar yig'indisidan kam bo'lmasin.
bool caseStatsValid({required int total, required int won, required int partial}) => total >= won + partial;

const successRateMinCases = 5;

/// "Men haqimda" — ko'pi bilan 1000 belgi.
const bioMaxLength = 1000;

/// F.I.Sh. qismining eng kam uzunligi (web `errors.nameShort`).
const namePartMinLength = 2;

/// F.I.Sh. qismidagi muammo (matnni UI tanlaydi).
enum NamePartIssue {
  /// Majburiy qism bo'sh (familiya, ism).
  empty,

  /// [namePartMinLength] dan qisqa.
  short,
}

/// Familiya, ism va otasining ismi — alohida maydonlar, lekin backendda
/// BITTA `name` (hisob yozuvi, `PUT /clients/me`). Qoida web bilan aynan bir
/// xil (`SellerProfileEditor.splitName` / `setName`), aks holda veb-sayt
/// ilova saqlagan ismni boshqacha bo'lib ko'rsatadi:
///
/// - yig'ish — "Ism Familiya Otasining ismi" (bo'shliqlar bittaga
///   qisqaradi, bo'sh qismlar tushib qoladi);
/// - ajratish — birinchi so'z ism, ikkinchisi familiya, qolgani otasining
///   ismi.
@immutable
class SellerFullName {
  const SellerFullName({this.lastName = '', this.firstName = '', this.middleName = ''});

  /// Saqlangan to'liq ismdan (web `splitName`).
  factory SellerFullName.split(String full) {
    final parts = full.trim().split(_spaces).where((s) => s.isNotEmpty).toList();
    return SellerFullName(
      firstName: parts.isNotEmpty ? parts[0] : '',
      lastName: parts.length > 1 ? parts[1] : '',
      middleName: parts.length > 2 ? parts.sublist(2).join(' ') : '',
    );
  }

  static final _spaces = RegExp(r'\s+');

  final String lastName;
  final String firstName;
  final String middleName;

  /// Saqlanadigan to'liq ism (web `setName`: `first last middle`).
  String get joined => '$firstName $lastName $middleName'.replaceAll(_spaces, ' ').trim();

  /// Familiya va ism majburiy, kamida [namePartMinLength] belgi; otasining
  /// ismi ixtiyoriy, yozilsa — u ham kamida shuncha. null — to'g'ri.
  static NamePartIssue? issueOf(String part, {bool required = true}) {
    final v = part.trim();
    if (v.isEmpty) return required ? NamePartIssue.empty : null;
    return v.runes.length < namePartMinLength ? NamePartIssue.short : null;
  }

  NamePartIssue? get lastNameIssue => issueOf(lastName);
  NamePartIssue? get firstNameIssue => issueOf(firstName);
  NamePartIssue? get middleNameIssue => issueOf(middleName, required: false);

  /// Uchala qism ham to'g'ri.
  bool get valid => lastNameIssue == null && firstNameIssue == null && middleNameIssue == null;

  @override
  bool operator ==(Object other) =>
      other is SellerFullName &&
      other.lastName == lastName &&
      other.firstName == firstName &&
      other.middleName == middleName;

  @override
  int get hashCode => Object.hash(lastName, firstName, middleName);
}

/// E-pochta manzili shakli (bo'sh — to'g'ri: e-pochta ixtiyoriy, `''` uni
/// o'chiradi). Web qoidasining (`EMAIL`) to'g'ri yozilgani: bo'shliqsiz, bitta
/// `@`, nuqtali domen va kamida 2 harfli oxirgi qism.
bool sellerEmailValid(String email) {
  final v = email.trim();
  return v.isEmpty || _email.hasMatch(v);
}

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]{2,}$');
