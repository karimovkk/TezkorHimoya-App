import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_file_size.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Holatga oid hujjat qatori (mijoz formasi, 2026-11-28): fonsiz belgi (skan, rasm yoki fayl), nomi (kesilmaydi —
/// kerak bo'lsa keyingi qatorga o'tadi), ostida "PDF · 1.2 MB", o'ngda «Olib tashlash» (48 pt).
class SituationDocRow extends StatelessWidget {
  const SituationDocRow({super.key, required this.file, required this.onRemove, this.enabled = true});

  final PickedDocFile file;
  final VoidCallback onRemove;
  final bool enabled;

  String get _glyph => switch (file.source) {
    DocPickSource.scan => 'assets/images/glyphs/scanner.png',
    DocPickSource.gallery => 'assets/images/glyphs/gallery.png',
    DocPickSource.files => file.isImage ? 'assets/images/glyphs/gallery.png' : 'assets/images/glyphs/document.png',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final meta = [file.kindLabel, formatDocFileSize(file.size)].where((s) => s.isNotEmpty).join(' · ');
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
        child: Row(
          children: [
            ExcludeSemantics(child: TintedGlyph(image: _glyph, size: 24)),
            const SizedBox(width: FormRowLabel.glyphGap),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FitText(file.name, minScale: 0.7, style: FormRowLabel.valueStyle(theme, enabled: enabled)!),
                    if (meta.isNotEmpty)
                      Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: l.sellerClientsDocRemove,
              onPressed: enabled ? onRemove : null,
              icon: Icon(AppIcons.close, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Hujjat biriktirish»: glif, nom, ostida qisqa izoh, o'ngda "›"; butun qator bosiladi (≥ 56 pt).
class SituationAddDocRow extends StatelessWidget {
  const SituationAddDocRow({super.key, required this.title, required this.note, this.onTap, this.busy = false});

  final String title;
  final String note;
  final VoidCallback? onTap;

  /// Tanlagich ochilmoqda — "›" o'rnida aylana.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 14, 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: TintedGlyph(
                    image: 'assets/images/glyphs/attach.png',
                    size: 24,
                    color: enabled ? null : cs.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: FormRowLabel.glyphGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tor ekran va katta matnda so'z bo'linmaydi — shrift biroz kichrayadi.
                      FitText(
                        title,
                        minScale: 0.7,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                          color: enabled ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FitText(
                        note,
                        minScale: 0.7,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (busy)
                  const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Icon(AppIcons.chevronRight, size: 20, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
