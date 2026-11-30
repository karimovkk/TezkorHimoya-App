import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Hujjat yuklanayotganda: stol ustida varaq shaklidagi skelet ("kimga"
/// bloki, sarlavha va xatboshilar o'rnida yorug' to'lqinli chiziqlar).
/// Varaq oq bo'lgani uchun chiziqlar har doim yorug' temada.
class DocViewerSkeleton extends StatelessWidget {
  const DocViewerSkeleton({super.key, this.spec = DocPageSpec.a4});

  final DocPageSpec spec;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, c) {
          final sheet = DocPagesView.sheetWidth(c.maxWidth);
          final k = sheet / spec.widthMm;
          final line = (spec.linePt / DocPageSpec.ptPerMm) * k;
          final text = sheet - (spec.marginLeftMm + spec.marginRightMm) * k;
          Widget bar(double width, {double? left}) => Padding(
            padding: EdgeInsets.only(left: left ?? 0, bottom: line * 0.55),
            child: Skeleton(width: width, height: line * 0.45, radius: 2),
          );
          return SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 16, bottom: 24),
            child: Center(
              child: Container(
                width: sheet,
                height: sheet * spec.aspectRatio,
                decoration: BoxDecoration(
                  color: DocPalette.paper,
                  borderRadius: BorderRadius.circular(DocSheet.radius),
                  boxShadow: DocPalette.sheetShadow(),
                ),
                padding: EdgeInsets.fromLTRB(spec.marginLeftMm * k, spec.marginTopMm * k, spec.marginRightMm * k, 0),
                child: Theme(
                  data: AppTheme.light(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final w in const [0.42, 0.5, 0.36]) bar(text * w, left: text * 0.46),
                      SizedBox(height: line),
                      Center(child: bar(text * 0.34)),
                      SizedBox(height: line * 0.4),
                      for (var i = 0; i < 9; i++)
                        i % 4 == 0 ? bar(text - line, left: line) : bar(text * (i % 4 == 3 ? 0.62 : 1)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
