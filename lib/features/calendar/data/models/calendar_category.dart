import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Foydalanuvchi kalendari (iOS "Kalendarlar": "Ish", "Shaxsiy" …) rangi
/// bilan — `GET /calendar-categories` (backend hali yo'q —
/// [CalendarCaps.categories]). Rang — ilova palitrasidagi kalit
/// (`blue`, `indigo`, `teal`, `amber`, `violet`, `slate`) yoki `#RRGGBB`.
class CalendarCategory {
  const CalendarCategory({required this.id, required this.name, this.color = 'blue', this.isDefault = false});

  final String id;
  final String name;
  final String color;
  final bool isDefault;

  factory CalendarCategory.fromJson(Map<String, dynamic> j) => CalendarCategory(
    id: str(pick(j, const ['id', 'category_id', 'calendar_id'])).trim(),
    name: str(pick(j, const ['name', 'title'])).trim(),
    color: str(pick(j, const ['color', 'colour']), 'blue').trim().toLowerCase(),
    isDefault: boolOf(pick(j, const ['is_default', 'default'])),
  );
}
