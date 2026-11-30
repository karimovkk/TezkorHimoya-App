import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Tushuntirish qatori (forma kartasi ichida, bosilmaydi): chapda fonsiz
/// glif, o'ngda matn ([title] bo'lsa — qalin sarlavha va ostida izoh).
/// `FormSection` qatorlari bilan bir xil chekinish — orasidagi chiziq
/// matn chizig'idan boshlanadi.
class MeritInfoRow extends StatelessWidget {
  const MeritInfoRow({
    super.key,
    required this.text,
    this.image,
    this.icon,
    this.title = '',
    this.danger = false,
    this.dense = false,
  });

  final String text;
  final String? image;
  final IconData? icon;
  final String title;

  /// Ogohlantirish (qizil glif) — soxta hujjat haqida.
  final bool danger;

  /// Ixcham: kichikroq matn (forma boshidagi tushuntirish kartasi).
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 14, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: TintedGlyph(
              image: image,
              icon: image == null ? icon : null,
              size: 24,
              color: danger ? cs.error : null,
            ),
          ),
          const SizedBox(width: FormRowLabel.glyphGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty) ...[
                  FitText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                ],
                // Uzun so'z (ruscha, katta matn) bo'linmaydi — shrift kichrayadi.
                FitText(
                  text,
                  style: (title.isEmpty && !dense ? theme.textTheme.bodyMedium! : theme.textTheme.bodySmall!).copyWith(
                    color: title.isEmpty ? cs.onSurface : cs.onSurfaceVariant,
                    height: 1.4,
                    fontSize: dense && title.isEmpty ? 13.5 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
