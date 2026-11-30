/// Kabinet ekranlari uchun umumiy ko'rinish yordamchilari: ketma-ket paydo
/// bo'lish, bosh harflar, kasrli son va sirt ranglari.
library;

import 'package:material_ui/material_ui.dart';

/// Ro'yxatdagi [i]-bo'lim paydo bo'lishi kechikishi: 40 ms qadam, ko'pi bilan 6 qadam.
Duration staggerOf(int i) => Duration(milliseconds: 40 * (i < 6 ? i : 6));

final _spaces = RegExp(r'\s+');

/// Ismning birinchi ikki so'zidan bosh harflar ("Dilnoza Rahimova" → "DR").
String initialsOf(String name) => name
    .trim()
    .split(_spaces)
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => String.fromCharCode(w.runes.first).toUpperCase())
    .join();

/// Kasrli son: kerak bo'lsa bir xona, o'zbek va rus tilida vergul bilan.
String decimalOf(num v, String lang, {int digits = 1}) {
  final d = v % 1 == 0 ? 0 : digits;
  final s = v.toStringAsFixed(d);
  return lang == 'en' ? s : s.replaceAll('.', ',');
}

/// Karta foni (qorong'i temada — ochroq sirt).
Color cardColorOf(ThemeData theme) =>
    theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerLow : theme.colorScheme.surface;

/// Karta ichidagi och kulrang blok foni (ko'rsatkich, izoh).
Color insetColorOf(ThemeData theme) =>
    theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainer : theme.colorScheme.surfaceContainerLow;
