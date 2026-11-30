import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

/// Ko'ruvchi sarlavhasi: orqaga, hujjat nomi (3 qatorgacha; sig'masa shrift
/// biroz kichrayadi, keyin o'raladi — hech qachon "…" emas) va ostida tur va
/// varaqlar soni ("Namuna · 2 bet"). Tizim matni ×1,6 dan oshmaydi — hujjat
/// uchun joy qolsin (hujjatning o'zi "O'qish" rejimida kattalashadi).
///
/// [compact] — hujjat pastga surilganda: izoh yig'iladi, nom bir qatorga
/// intiladi (shrift kichrayadi; sig'masa baribir o'raladi — kesilmaydi),
/// matn ×1,3 dan oshmaydi. Silliq o'tadi ("Harakatni kamaytirish"da — darhol).
class DocViewerHeader extends StatelessWidget {
  const DocViewerHeader({super.key, required this.title, this.subtitle = '', this.compact = false});

  final String title;
  final String subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // "Harakatni kamaytirish"da AnimatedSize yo'q (0 davomiylik o'lchash paytida
    // o'zini qayta "iflos" qilardi) — darhol almashadi.
    final animate = !reduceMotionOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(
            bottom: false,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: compact ? 1.3 : 1.6,
              child: _Resize(
                animate: animate,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4, 4, 16, compact ? 6 : 10),
                  child: Row(
                    crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.maybePop(context),
                        icon: Icon(AppIcons.back, color: cs.onSurface),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: compact ? 0 : 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: LineFitText(
                                  title,
                                  maxLines: compact ? 1 : 3,
                                  // Ixcham: bir qatorga intiladi — shrift ko'proq kichrayishi mumkin.
                                  minScale: compact ? 0.72 : 0.82,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                              if (subtitle.isNotEmpty && !compact) ...[
                                const SizedBox(height: 3),
                                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bola o'lchami silliq o'zgaradi (sarlavha ixchamlashganda); [animate] false —
/// darhol.
class _Resize extends StatelessWidget {
  const _Resize({required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  Widget build(BuildContext context) => animate
      ? ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: child,
          ),
        )
      : child;
}
