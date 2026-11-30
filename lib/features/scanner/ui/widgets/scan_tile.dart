import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';

/// "Skanerlarim"dagi bitta skan: chapda birinchi sahifa eskizi (A4 varaq),
/// nom (kesilmaydi), "5 sahifa · 2.1 MB · 17:30" va o'ngda 48 pt "⋮". Karta
/// bosilsa — PDF ko'ruvchida.
class ScanTile extends StatelessWidget {
  const ScanTile({super.key, required this.scan, required this.onOpen, required this.onMenu});

  final SavedScan scan;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  static const thumbWidth = 52.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;
    final muted = text.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(ScanNames.display(l, scan), style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        RecMetaText([
          l.scannerPages(scan.pages),
          RecordingText.size(scan.bytes),
          formatTime(scan.createdAt),
        ], style: muted?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      ],
    );
    final menu = IconButton(
      tooltip: l.scannerPageActions,
      onPressed: onMenu,
      icon: Icon(AppIcons.moreVertical, color: cs.onSurfaceVariant),
    );
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          // Tor joyda (katta matn): matn butun enida, "⋮" eskiz qatorida o'ngda.
          final textWidth = c.maxWidth - thumbWidth - 12 - 48;
          final compact = textWidth < 11 * MediaQuery.textScalerOf(context).scale(14);
          final thumb = _Thumb(path: scan.thumbPath);
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [thumb, const Spacer(), menu]),
                const SizedBox(height: 8),
                Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: details),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              thumb,
              const SizedBox(width: 12),
              Expanded(
                child: Padding(padding: const EdgeInsets.only(top: 2), child: details),
              ),
              menu,
            ],
          );
        },
      ),
    );
  }
}

/// Eskiz: kulrang "stol"da oq varaq (PNG — saqlashda chizilgan); yo'q bo'lsa — PDF belgisi.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    const w = ScanTile.thumbWidth;
    const h = w * 297 / 210;
    final file = path;
    final placeholder = Center(child: Icon(AppIcons.filePdf, color: cs.primary, size: 24));
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: DocPalette.desk(cs),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: file == null
          ? placeholder
          : Image.file(
              File(file),
              fit: BoxFit.contain,
              cacheWidth: (w * dpr).ceil(),
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
