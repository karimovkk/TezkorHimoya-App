import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_fact_row.dart';

/// Ma'lumot qatorlari: chapda nomi (kulrang), o'ngda qiymati (qalin) —
/// [ServiceFactRow]: qiymat doim o'ng chetda, sig'masa nom ostiga tushadi,
/// hech narsa kesilmaydi. "Xizmat haqida" oynasi uchun.
class ServiceFactList extends StatelessWidget {
  const ServiceFactList({super.key, required this.facts});

  /// (nomi, qiymati) — matnlar tayyor.
  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final label = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final value = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (name, text) in facts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: ServiceFactRow(label: name, value: text, labelStyle: label, valueStyle: value),
          ),
      ],
    );
  }
}
