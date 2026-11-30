import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_page_painter.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';

/// Oq varaq (soyali) — [width] ekrandagi eni, balandligi varaq nisbatida.
/// Varaq temadan qat'i nazar oq. Ekran o'quvchiga varaq matni beriladi.
class DocSheet extends StatelessWidget {
  const DocSheet({
    super.key,
    required this.page,
    required this.spec,
    required this.width,
    this.shadow = 1,
    this.semanticsLabel,
    this.paint = true,
  });

  final DocPage page;
  final DocPageSpec spec;
  final double width;

  /// Soya kuchi (0 — soyasiz; orqadagi varaqlar uchun yengilroq).
  final double shadow;

  /// Ekran o'quvchi matni; null — varaq matni.
  final String? semanticsLabel;

  /// Matn chiziladimi: false — bo'sh oq varaq (ekrandan uzoqdagi varaq; uzun
  /// hujjat tez ochilsin). Ekran o'quvchi matni baribir beriladi.
  final bool paint;

  /// Varaq burchagi (qog'oz — deyarli to'g'ri burchak).
  static const radius = 1.5;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticsLabel ?? page.text,
      child: Container(
        width: width,
        height: width * spec.aspectRatio,
        decoration: BoxDecoration(
          color: DocPalette.paper,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: DocPalette.sheetShadow(shadow),
        ),
        child: paint ? RepaintBoundary(child: CustomPaint(painter: DocPagePainter(page, spec), isComplex: true)) : null,
      ),
    );
  }
}
