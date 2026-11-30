import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

/// Sahifa boshi: qachon va qanday yordam olish haqida qisqa gap (ishonch
/// telefoni kartasi uning ostida).
class SosLead extends StatelessWidget {
  const SosLead({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(AppLocalizations.of(context).sosLead, style: theme.textTheme.titleMedium?.copyWith(height: 1.35));
  }
}
