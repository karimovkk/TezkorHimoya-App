import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';

/// Tezkor tanlovlar qatori (masalan, "Bugun / Ertaga / Keyingi hafta",
/// "15 daqiqa / 1 soat / 1 kun"): filtr bilan bir xil qoida — doim BITTA
/// qator ([CapsuleFilterBar]: sig'sa ichki joy kichrayadi, sig'masa so'nuvchi
/// chet bilan suriladi), lekin och ko'rinishda ([CapsuleTone.soft]):
/// tanlangani — och ko'k fon, ko'k chegara va yozuv. [value] — hozirgi
/// qiymatga mos kapsula (null — hech biri; qo'lda tanlangan sana va h.k.).
///
/// ```dart
/// FormQuickChips<_Day>(
///   items: [(_Day.today, l.calendarToday), (_Day.tomorrow, l.calendarTomorrow), (_Day.nextWeek, l.calendarNextWeek)],
///   value: _quickDay,
///   onChanged: (d) => setState(() => _date = d.apply(now)),
/// )
/// ```
class FormQuickChips<T> extends StatelessWidget {
  const FormQuickChips({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
  });

  /// Qiymat va yozuv, tartibda.
  final List<(T, String)> items;
  final T? value;
  final ValueChanged<T> onChanged;

  /// Qator chetlaridagi joy (ekran chetigacha surish uchun).
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => CapsuleFilterBar<T?>(
    items: [for (final (v, label) in items) CapsuleFilter<T?>(value: v, label: label)],
    value: value,
    onChanged: (v) {
      if (v is T) onChanged(v);
    },
    padding: padding,
    semanticLabel: semanticLabel,
    tone: CapsuleTone.soft,
  );
}
