import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Mijoz kartasidagi bitta bo'lim plitkasi: glif, nom va qisqa izoh.
class ClientHubTile {
  const ClientHubTile({required this.key, required this.glyph, required this.title, this.lead = '', this.onTap});

  final Key key;

  /// Bir rangli glif PNG (brend gradienti bilan bo'yaladi).
  final String glyph;
  final String title;
  final String lead;

  /// null — yopiq (xira, bosilmaydi).
  final VoidCallback? onTap;
}

/// 4 ta kichik karta 2 × 2 (2026-11-24, egasi namunasi `design/references/image copy 63.png`): Ishlari,
/// Fayllar, Nazorat ro'yxati, Tarix — har biri o'z sahifasini ochadi. Kartalar bir xil
/// o'lchamda; nom va izoh bitta qatorda (sig'masa biroz kichrayadi, "…" yo'q).
/// Mijoz kartasidagi bo'limlar — oddiy o'lchamdagi guruh ro'yxati (2026-11-26, egasi: "dizayn standart,
/// oddiy razmerda"): oq yumaloq karta ichida qatorlar — chapda glif, nom va qisqa izoh, o'ngda "›".
/// Avvalgi katta 2 × 2 katakchalar o'rniga. Bosilmaydigan bo'lim xira.
class ClientHubGrid extends StatelessWidget {
  const ClientHubGrid({super.key, required this.tiles});

  final List<ClientHubTile> tiles;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [for (final (i, t) in tiles.indexed) _Row(tile: t, divider: i < tiles.length - 1)],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.tile, required this.divider});

  final ClientHubTile tile;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final off = tile.onTap == null;
    final color = off ? cs.onSurfaceVariant : cs.primary;
    return Opacity(
      opacity: off ? 0.55 : 1,
      child: Semantics(
        button: !off,
        label: [tile.title, if (tile.lead.isNotEmpty) tile.lead].join('. '),
        excludeSemantics: true,
        child: InkWell(
          key: tile.key,
          onTap: tile.onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: Row(
              children: [
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(color, Colors.white, 0.18)!,
                      color,
                      Color.lerp(color, AppColors.brandInk, 0.25)!,
                    ],
                  ).createShader(r),
                  child: Image.asset(tile.glyph, width: 28, height: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 60),
                    padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 12, 10),
                    decoration: BoxDecoration(
                      border: divider
                          ? Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FitText(
                                tile.title,
                                minScale: 0.7,
                                style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                              ),
                              if (tile.lead.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                FitText(
                                  tile.lead,
                                  minScale: 0.7,
                                  style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!off) Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                      ],
                    ),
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
