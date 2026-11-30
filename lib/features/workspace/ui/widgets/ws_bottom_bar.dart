import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_button_pair.dart';

/// Pastki panel: "Yangi papka" va "Yuklash" (asosiy). Sig'sa yonma-yon,
/// sig'masa ustma-ust; panel matni ×1,6 dan oshmaydi — ro'yxatga joy qolsin.
class WsBottomBar extends StatelessWidget {
  const WsBottomBar({super.key, required this.onNewFolder, required this.onUpload});

  final VoidCallback? onNewFolder;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: WsButtonPair(
              first: WideButton(
                key: const ValueKey('ws-new-folder'),
                label: l.workspaceNewFolder,
                icon: AppIcons.folder,
                kind: WideButtonKind.secondary,
                onPressed: onNewFolder,
              ),
              second: WideButton(
                key: const ValueKey('ws-upload'),
                label: l.workspaceUpload,
                icon: AppIcons.upload,
                onPressed: onUpload,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
