import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';

/// Formadagi dalil fayli qatori (`FormSection` kartasi ichida): chapda turi
/// glifi (rasm yoki hujjat; xatoda — qizil ogohlantirish), nom (kesilmaydi —
/// uzun bo'lak sig'masa shrift kichrayadi), ostida holat: yuklanish chizig'i
/// va foiz (silliq to'ladi), "Yuklandi" yoki xato matni. O'ngda — qayta
/// urinish va olib tashlash (48 pt; yuklanayotganda yo'q).
class MeritFileTile extends StatelessWidget {
  const MeritFileTile({super.key, required this.row, this.onRetry, this.onRemove});

  final FileRow row;
  final VoidCallback? onRetry;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = row.name.isEmpty ? l.commonFile : row.name;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final percent = (row.progress * 100).round().clamp(0, 100);
    final Widget status;
    if (row.uploading) {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: row.progress.clamp(0.0, 1.0)),
              duration: motionDurationOf(context, const Duration(milliseconds: 240)),
              builder: (context, v, _) => LinearProgressIndicator(value: v > 0 ? v : null, minHeight: 4),
            ),
          ),
          const SizedBox(height: 4),
          FitText(l.sellerMeritsFileUploading(percent), style: muted),
        ],
      );
    } else if (row.failed) {
      status = Padding(
        padding: const EdgeInsets.only(top: 2),
        child: FitText(row.error, style: theme.textTheme.bodySmall!.copyWith(color: cs.error, height: 1.35)),
      );
    } else {
      status = Padding(
        padding: const EdgeInsets.only(top: 2),
        child: FitText(l.sellerMeritsFileDone, style: muted),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
        child: Row(
          children: [
            TintedGlyph(
              image: row.failed ? MeritGlyphs.shieldWarning : MeritGlyphs.file(name),
              size: 24,
              color: row.failed ? cs.error : null,
            ),
            const SizedBox(width: FormRowLabel.glyphGap),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FitText(
                      name,
                      minScale: 0.5,
                      style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                    ),
                    status,
                  ],
                ),
              ),
            ),
            if (!row.uploading && row.failed && onRetry != null)
              IconButton(
                tooltip: l.commonRetry,
                icon: Icon(AppIcons.refresh, size: 20, color: cs.primary),
                onPressed: onRetry,
              ),
            if (!row.uploading && onRemove != null)
              IconButton(
                tooltip: l.sellerMeritsRemoveFile,
                icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                onPressed: onRemove,
              )
            else
              const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}
