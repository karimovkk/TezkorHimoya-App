import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_thumbs.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_glyph.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';

/// Fayllarim to'ri — iPhone "Fayllar"idek (2026-11-26, egasi rasmi): qatorda 3 ta, har birida
/// tepada ko'rinish (papka — katta papka belgisi; rasm va PDF — haqiqiy kichik nusxa [wsThumbProvider];
/// boshqasi — tur belgisi), ostida nom (to'liq, kerak bo'lsa bir necha qatorda — "…" yo'q), sana
/// ("28/11/26") va hajm (papkada — elementlar soni). Bosish — ochish, bosib turish — tanlash yoki
/// amallar; pastda o'ngda kichik "⋯" — amallar oynasi. Tanlash rejimida — burchakda doira.
class WsGridCell extends ConsumerWidget {
  const WsGridCell({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onMenu,
    this.childCount = 0,
    this.tag = '',
    this.title,
    this.badge,
    this.opening = false,
    this.selecting = false,
    this.selected = false,
    this.onLongPress,
    this.footer,
    this.location = '',
    this.dropHover = false,
  });

  /// Papka ustida sudralayotgan fayl turibdi — rasm qismi ko'k ramka va och fon bilan ajraladi (2026-11-28).
  final bool dropHover;

  /// Qidiruv va filtr natijalarida — qaysi papkada ('' — ko'rsatilmaydi).
  final String location;

  final WsItem item;
  final VoidCallback? onOpen;
  final VoidCallback onMenu;
  final int childCount;

  /// Papka izohi ("Har bir mijozga alohida papka") — ko'rinmaydi, ekran o'quvchiga.
  final String tag;
  final String? title;
  final IconData? badge;
  final bool opening;
  final bool selecting;
  final bool selected;
  final VoidCallback? onLongPress;

  /// Matnga o'girish holati (audio) — nom ostida.
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final f = item.file;
    final name = title ?? item.name;
    final date = _date(item.createdAt);
    final second = f == null ? l.workspaceItems(childCount) : WsLabels.size(l, f.size);
    final muted = theme.textTheme.labelSmall!.copyWith(color: cs.onSurfaceVariant, height: 1.25);
    return Semantics(
      button: true,
      selected: selecting ? selected : null,
      label: [
        name,
        if (tag.isNotEmpty) tag,
        if (location.isNotEmpty) location,
        if (date.isNotEmpty) date,
        second,
      ].join(', '),
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onOpen,
          onLongPress: onLongPress,
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1.2,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedContainer(
                        duration: motionDurationOf(context, const Duration(milliseconds: 160)),
                        decoration: BoxDecoration(
                          color: dropHover ? cs.primary.withValues(alpha: 0.12) : cs.primary.withValues(alpha: 0),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: dropHover ? cs.primary : cs.primary.withValues(alpha: 0), width: 2),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Center(
                        child: AnimatedScale(
                          scale: dropHover ? 1.08 : 1,
                          duration: motionDurationOf(context, const Duration(milliseconds: 160)),
                          child: _Preview(item: item, badge: badge),
                        ),
                      ),
                    ),
                    if (opening)
                      const Positioned.fill(
                        child: Center(
                          child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.2)),
                        ),
                      ),
                    if (selecting && f != null)
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: AnimatedContainer(
                          duration: motionDurationOf(context, const Duration(milliseconds: 160)),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? cs.primary : cs.surface.withValues(alpha: 0.9),
                            border: Border.all(color: selected ? cs.surface : cs.outline, width: 1.6),
                          ),
                          child: selected ? Icon(AppIcons.check, size: 14, color: cs.onPrimary) : null,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Uzun so'z tor katakka sig'masa shrift kichrayadi — so'z o'rtasidan bo'linmaydi, "…" yo'q.
              FitText(
                WorkspaceNames.breakable(name),
                minScale: 0.55,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.2),
              ),
              const SizedBox(height: 2),
              if (location.isNotEmpty)
                FitText(WorkspaceNames.breakable(location), minScale: 0.55, textAlign: TextAlign.center, style: muted),
              if (date.isNotEmpty) FitText(date, minScale: 0.55, textAlign: TextAlign.center, style: muted),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FitText(second, minScale: 0.55, textAlign: TextAlign.center, style: muted),
                  ),
                  if (!selecting)
                    Tooltip(
                      message: l.workspaceActions,
                      child: InkResponse(
                        key: ValueKey('ws-grid-menu-${item.key}'),
                        radius: 18,
                        onTap: onMenu,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Icon(AppIcons.moreHorizontal, size: 16, color: cs.onSurfaceVariant),
                        ),
                      ),
                    ),
                ],
              ),
              // Holat belgisi (matnga o'girish) tor katakda kichrayadi — so'z bo'linmaydi.
              if (footer != null) FittedBox(fit: BoxFit.scaleDown, child: footer),
            ],
          ),
        ),
      ),
    );
  }

  /// "28/11/26" (iPhone "Fayllar"idagidek).
  static String _date(DateTime? d) {
    if (d == null) return '';
    final x = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(x.day)}/${two(x.month)}/${two(x.year % 100)}';
  }
}

/// Ko'rinish: papka belgisi, haqiqiy kichik nusxa (oq hoshiya, yengil soya) yoki tur belgisi.
class _Preview extends ConsumerWidget {
  const _Preview({required this.item, this.badge});

  final WsItem item;
  final IconData? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = item.file;
    if (f == null) {
      return FractionallySizedBox(
        widthFactor: 0.8,
        child: _Fit(child: WsGlyph.folder(badge: badge, size: 80)),
      );
    }
    final glyph = FractionallySizedBox(widthFactor: 0.62, child: _Fit(child: WsGlyph.file(f, size: 64)));
    if (!WsThumbs.eligible(f)) return glyph;
    final thumb = ref.watch(wsThumbProvider(WsThumbs.keyOf(f))).value;
    if (thumb == null) return glyph;
    final cs = Theme.of(context).colorScheme;
    final pdf = f.kind == WorkspaceFileKind.pdf;
    return FractionallySizedBox(
      widthFactor: pdf ? 0.72 : 0.86,
      heightFactor: 0.9,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(thumb, fit: BoxFit.contain, gaplessPlayback: true, filterQuality: FilterQuality.medium),
          ),
        ),
      ),
    );
  }
}

class _Fit extends StatelessWidget {
  const _Fit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.contain, child: child);
}
