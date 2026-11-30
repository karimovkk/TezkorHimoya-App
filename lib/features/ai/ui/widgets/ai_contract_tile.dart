import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';

/// AI yaratgan shartnoma (PDF/DOCX): fayl kartasi. Fayl Bearer bilan
/// yuklanadi yoki `file_base64` dan olinadi va tizim ilovasida ochiladi —
/// havola sifatida ochilmaydi.
class AiContractTile extends StatefulWidget {
  const AiContractTile({super.key, required this.contract, required this.load});

  final AiContract contract;
  final Future<DownloadedFile> Function(AiContract contract) load;

  @override
  State<AiContractTile> createState() => _AiContractTileState();
}

class _AiContractTileState extends State<AiContractTile> {
  bool _busy = false;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final c = widget.contract;
    // Shartnoma turi — backend matni (ilova yozuvida); fayl nomi o'zgarmaydi.
    final title = c.contractType.isNotEmpty && !ApiError.isCodeLike(c.contractType)
        ? serverText(context, c.contractType)
        : c.displayFileName;
    final canOpen = c.hasFile && !_busy;
    final ext = c.extension.toLowerCase();
    final icon = ext == 'pdf' ? AppIcons.filePdf : (ext.startsWith('doc') ? AppIcons.fileDoc : AppIcons.file);
    final radius = BorderRadius.circular(14);
    return Material(
      color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: canOpen ? _open : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
          child: Row(
            children: [
              IconTile(icon: icon, size: 42, color: _failed ? cs.error : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      _failed ? l.commonOpenFailed : c.extension.toUpperCase(),
                      style: theme.textTheme.bodySmall?.copyWith(color: _failed ? cs.error : cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 200),
                child: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        tooltip: l.commonOpen,
                        style: IconButton.styleFrom(foregroundColor: cs.primary),
                        icon: const Icon(AppIcons.download, size: 20),
                        onPressed: canOpen ? _open : null,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final file = await widget.load(widget.contract);
      final ok = await FileOpener.open(file, fallbackName: widget.contract.displayFileName);
      if (!ok && mounted) showSnack(context, l.commonOpenFailed);
    } catch (e) {
      if (!mounted) return;
      setState(() => _failed = true);
      showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
