import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

/// Oyna ichidagi "bajarildi" ko'rinishi: yashil belgi ("✓" chiziladi),
/// sarlavha va izoh. Oyna uni ko'rsatib, o'zi yopiladi.
class DocSheetSuccess extends StatelessWidget {
  const DocSheetSuccess({super.key, required this.title, required this.lead});

  final String title;
  final String lead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: ProcessBadge(size: 96)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            lead,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}
