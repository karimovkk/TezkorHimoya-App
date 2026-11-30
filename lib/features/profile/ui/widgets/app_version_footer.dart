import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';

/// Sahifa oxiridagi kichik logo va ilova versiyasi.
class AppVersionFooter extends StatelessWidget {
  const AppVersionFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: 0.75,
      child: Column(
        children: [
          const AppLogo.full(height: 22),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context).profileAppVersion(Env.appVersion),
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
