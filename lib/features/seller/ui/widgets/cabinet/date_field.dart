import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';

/// Sana maydoni: qiymat `YYYY-MM-DD` ('' — tanlanmagan); bosilganda pastdan
/// ilova uslubidagi sana oynasi (`showDateSheet` — kun, oy, yil
/// g'ildiraklari; 2026-11-21 dan Material kalendar o'rniga). Nomi maydon
/// tepasida, maydonning o'zi formadagi boshqa maydonlar bilan bir xil.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.lastDate,
    this.firstDate,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final DateTime? lastDate;
  final DateTime? firstDate;
  final String? errorText;
  final bool enabled;

  static String format(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? parse(String v) => v.length >= 10 ? DateTime.tryParse(v.substring(0, 10)) : null;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final last = lastDate ?? DateTime(now.year + 10, 12, 31);
    final first = firstDate ?? DateTime(1950);
    var initial = parse(value) ?? DateTime(now.year, now.month, now.day);
    if (initial.isAfter(last)) initial = last;
    if (initial.isBefore(first)) initial = first;
    final picked = await showDateSheet(
      context,
      title: label,
      initial: initial,
      min: first,
      max: last,
      confirmLabel: AppLocalizations.of(context).commonDone,
    );
    if (picked != null) onChanged(format(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = parse(value);
    // Nom maydon tepasida (o'raladi): maydonning bir qatorli ichki yorlig'i
    // tor ekran va katta matnda kesilardi.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          child: InkWell(
            onTap: enabled ? () => _pick(context) : null,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              isEmpty: d == null,
              decoration: InputDecoration(
                hintText: l.sellerProfileV3PickDate,
                errorText: errorText,
                errorMaxLines: 3,
                enabled: enabled,
                prefixIcon: const Icon(AppIcons.calendar, size: 20),
                suffixIcon: const Icon(AppIcons.expand, size: 18),
              ),
              child: Text(d == null ? '' : formatDate(d)),
            ),
          ),
        ),
      ],
    );
  }
}
