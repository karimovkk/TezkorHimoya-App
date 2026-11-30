import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_files.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';

/// Himoyalangan fayl "pill"i: bosilganda Bearer bilan yuklab, tizim
/// ilovasida ochiladi (yuklanayotganda — aylana). Bosiladigan joy 48 pt.
class EvidenceChip extends ConsumerStatefulWidget {
  const EvidenceChip({super.key, required this.name, required this.url, required this.fallbackPath});

  final String name;

  /// Server havolasi ('' — [fallbackPath]).
  final String url;
  final String fallbackPath;

  @override
  ConsumerState<EvidenceChip> createState() => _EvidenceChipState();
}

class _EvidenceChipState extends ConsumerState<EvidenceChip> {
  bool _busy = false;

  Future<void> _open() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final ok = await ref
          .read(cabinetFilesProvider)
          .open(widget.url, fallbackPath: widget.fallbackPath, name: widget.name);
      if (!ok && mounted) showSnack(context, l.commonOpenFailed);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lower = widget.name.toLowerCase();
    final icon = lower.endsWith('.pdf')
        ? AppIcons.filePdf
        : (lower.endsWith('.doc') || lower.endsWith('.docx'))
        ? AppIcons.fileDoc
        : (lower.endsWith('.png') || lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.webp'))
        ? AppIcons.image
        : AppIcons.file;
    return Material(
      color: insetColorOf(theme),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _busy ? null : _open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: _busy
                      ? const Padding(padding: EdgeInsets.all(1), child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(icon, size: 18, color: cs.primary),
                ),
                const SizedBox(width: 8),
                Flexible(
                  // Fayl nomi kesilmaydi: o'raladi, uzun bo'lak sig'masa shrift kichrayadi.
                  child: FitText(
                    widget.name.isEmpty ? l.commonFile : widget.name,
                    minScale: 0.5,
                    style: theme.textTheme.labelMedium!.copyWith(color: cs.onSurface, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
