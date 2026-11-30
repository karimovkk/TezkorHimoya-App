import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_icons.dart';

/// Tayyor fayl qatori: fayl turi belgisi (PDF yoki Word — bir rangli, ko'k;
/// 2026-11-20 gacha PDF qizil edi), nom (to'liq — kesilmaydi) va format.
class DocFileRow extends StatelessWidget {
  const DocFileRow({super.key, required this.name, this.ext = ''});

  final String name;

  /// `pdf`, `docx` ('' — noma'lum).
  final String ext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        child: Row(
          children: [
            IconTile(icon: docFileIcon(ext), size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FileName(name: name, style: theme.textTheme.titleSmall!),
                  if (ext.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      ext.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, letterSpacing: 0.6),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fayl nomi to'liq: "_" dan keyin keyingi qatorga o'tishi mumkin (bo'laklar
/// alohida), juda uzun bo'lak sig'masa — uning shrifti biroz kichrayadi.
/// Hech narsa kesilmaydi; ekran o'quvchi nomni butun o'qiydi.
class _FileName extends StatelessWidget {
  const _FileName({required this.name, required this.style});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = name.split('_');
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Wrap(
        children: [
          for (var i = 0; i < parts.length; i++)
            FitText(i < parts.length - 1 ? '${parts[i]}_' : parts[i], style: style),
        ],
      ),
    );
  }
}
