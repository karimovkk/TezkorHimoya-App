import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Skanerlash turi: glif, nom va qisqa izoh (bosh sahifa to'ri va rejim oynasi uchun bitta jadval).
class ScanTool {
  const ScanTool(this.mode, this.glyph);

  final ScanMode mode;
  final String glyph;

  /// Bosh sahifadagi tartib (CamScanner'dagi "Aqlli skaner", "ID karta", kitob, matn).
  static const all = [
    ScanTool(ScanMode.document, 'assets/images/glyphs/scanner.png'),
    ScanTool(ScanMode.idCard, 'assets/images/glyphs/card.png'),
    ScanTool(ScanMode.book, 'assets/images/glyphs/layers.png'),
    ScanTool(ScanMode.text, 'assets/images/glyphs/document.png'),
  ];

  String title(AppLocalizations l) => switch (mode) {
    ScanMode.document => l.scannerHubDocument,
    ScanMode.idCard => l.scannerHubIdCard,
    ScanMode.book => l.scannerHubBook,
    ScanMode.text => l.scannerHubText,
    ScanMode.idPhoto => l.scannerHubDocument,
  };

  String lead(AppLocalizations l) => switch (mode) {
    ScanMode.document => l.scannerHubDocumentLead,
    ScanMode.idCard => l.scannerHubIdCardLead,
    ScanMode.book => l.scannerHubBookLead,
    ScanMode.text => l.scannerHubTextLead,
    ScanMode.idPhoto => l.scannerHubDocumentLead,
  };
}

/// Asboblar to'ri (2026-11-24, egasi: "CamScanner'dagidek"): 4 ta oq karta bitta qatorda (tor ekran yoki
/// katta matnda 2 × 2 — to'r doim to'la), har birida brend gradientli glif va nom.
class ScanToolsGrid extends StatelessWidget {
  const ScanToolsGrid({super.key, required this.tools, required this.onTap});

  final List<ScanTool> tools;
  final ValueChanged<ScanTool> onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, c) {
        final four = tools.length == 4 && c.maxWidth >= 330 && scale <= 1.15;
        final perRow = four ? 4 : 2;
        final rows = <Widget>[];
        for (var i = 0; i < tools.length; i += perRow) {
          if (i > 0) rows.add(const SizedBox(height: 10));
          final slice = tools.skip(i).take(perRow).toList();
          rows.add(
            SizedBox(
              // Kartalar bir xil balandlikda (nom 2 qatorgacha sig'adi).
              height: 100 + (scale.clamp(1.0, 2.0) - 1) * 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < perRow; j++) ...[
                    if (j > 0) const SizedBox(width: 10),
                    Expanded(
                      child: j < slice.length
                          ? _Tile(
                              key: ValueKey('scan-tool-${slice[j].mode.name}'),
                              tool: slice[j],
                              title: slice[j].title(l),
                              compact: four,
                              onTap: () => onTap(slice[j]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.tool, required this.title, required this.compact, required this.onTap});

  final ScanTool tool;
  final String title;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(18);
    return PressScale(
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.expand(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 12, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(cs.primary, Colors.white, 0.2)!,
                        cs.primary,
                        Color.lerp(cs.primary, AppColors.brandInk, 0.25)!,
                      ],
                    ).createShader(r),
                    child: Image.asset(tool.glyph, width: 34, height: 34),
                  ),
                  const SizedBox(height: 8),
                  FitText(
                    title,
                    minScale: 0.7,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
