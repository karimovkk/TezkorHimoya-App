import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart' show DocScanState;
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_glyph.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_name_text.dart';

/// Ro'yxatdagi papka yoki fayl: chapda fonsiz belgi, nom (o'raladi, "…"
/// yo'q), ostida qisqa ma'lumot — papkada elementlar soni, faylda tur, hajm
/// va sana (yulduzchali bo'lsa — ko'k yulduz); qidiruv va filtrda joylashuvi
/// ham; [footer] — matn holati (MOBILE STT). O'ngda 48 pt "⋮". Karta bosilsa —
/// papka ochiladi yoki fayl ko'rinadi; bosib turilsa — [onLongPress].
///
/// Tanlash rejimi ([selecting]): belgi o'rnida doira ("✓" — tanlangan), "⋮"
/// yo'q, karta bosilsa — tanlanadi; tanlab bo'lmaydigani ([onOpen] null) xira.
///
/// Mijoz papkalari (2026-11-24): «Mijozlar» va ichidagi `<Ism> · <ID>`
/// papkalari — o'z glifi ([icon]: guruh / odam) va izohi ([tag]).
class WsItemTile extends StatelessWidget {
  const WsItemTile({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onMenu,
    this.childCount = 0,
    this.location = '',
    this.opening = false,
    this.onLongPress,
    this.selecting = false,
    this.selected = false,
    this.footer,
    this.icon,
    this.tag = '',
    this.title,
  });

  final WsItem item;

  /// Belgi (null — turi bo'yicha: papka, PDF, rasm …).
  final IconData? icon;

  /// Ma'lumot qatori boshidagi izoh ("Mijoz papkasi"); '' — yo'q.
  final String tag;

  /// Ko'rsatiladigan nom (null — elementning o'z nomi).
  final String? title;

  /// null — bosilmaydi (tanlash rejimida tanlab bo'lmaydigan element — xira).
  final VoidCallback? onOpen;
  final VoidCallback onMenu;

  /// Papka ichidagi elementlar soni.
  final int childCount;

  /// Joylashuv ('' — ko'rsatilmaydi).
  final String location;

  /// Fayl yuklanmoqda (belgi o'rnida aylana, bosish e'tiborsiz).
  final bool opening;

  /// Bosib turish (tanlashni boshlash yoki amallar).
  final VoidCallback? onLongPress;
  final bool selecting;
  final bool selected;

  /// Ma'lumot ostidagi qator (matn holati; null — yo'q).
  final Widget? footer;

  static const glyphSize = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;
    final dark = theme.brightness == Brightness.dark;
    final muted = text.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final file = item.file;
    final blocked = file?.scan == DocScanState.blocked;
    final dimmed = selecting && onOpen == null;
    final parts = file == null
        ? [if (tag.isNotEmpty) tag, l.workspaceItems(childCount)]
        : [
            if (blocked) l.workspaceScanBlocked else if (file.scan == DocScanState.pending) l.workspaceScanPending,
            file.typeLabel,
            WsLabels.size(l, file.size),
            formatDate(file.createdAt),
          ];
    final extra = footer;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WsNameText(title ?? item.name, style: text.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.starred) ...[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.starFill, size: 14, color: cs.primary, semanticLabel: l.workspaceFilterStarred),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: RecMetaText(
                parts,
                style: (blocked ? muted.copyWith(color: cs.error) : muted).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        if (location.isNotEmpty) ...[const SizedBox(height: 2), Text(WorkspaceNames.breakable(location), style: muted)],
        if (extra != null) ...[const SizedBox(height: 8), extra],
      ],
    );
    final Widget glyph = SizedBox.square(
      dimension: glyphSize,
      child: selecting
          ? (dimmed ? IconTile(icon: icon ?? WsLabels.icon(item), size: glyphSize) : _SelectMark(on: selected))
          : opening
          ? Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, semanticsLabel: l.workspaceOpening),
              ),
            )
          : blocked
          ? IconTile(icon: AppIcons.warning, size: glyphSize, color: cs.error)
          // iPhone "Fayllar"dagidek: papka — ko'k papka (mijoz papkasida odam belgisi), fayl — turi yozilgan varaq.
          : file == null
          ? WsGlyph.folder(badge: icon, size: glyphSize)
          : WsGlyph.file(file, size: glyphSize),
    );
    // Tanlash rejimida "⋮" o'rnida bo'sh joy (matn eni o'zgarmaydi — karta sakramaydi).
    final Widget menu = selecting
        ? const SizedBox(width: 48, height: 48)
        : IconButton(
            tooltip: l.workspaceActions,
            onPressed: onMenu,
            icon: Icon(AppIcons.moreVertical, color: cs.onSurfaceVariant),
          );
    final body = LayoutBuilder(
      builder: (context, c) {
        // Tor joyda (katta matn): matn butun enida, "⋮" belgi qatorida o'ngda.
        final textWidth = c.maxWidth - glyphSize - 12 - 48;
        final compact = textWidth < 11 * MediaQuery.textScalerOf(context).scale(14);
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [glyph, const Spacer(), menu]),
              const SizedBox(height: 6),
              Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: details),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            glyph,
            const SizedBox(width: 12),
            Expanded(
              child: Padding(padding: const EdgeInsets.only(top: 2), child: details),
            ),
            menu,
          ],
        );
      },
    );
    final tap = opening ? null : onOpen;
    final radius = BorderRadius.circular(20);
    Widget card = AppCard(
      padding: EdgeInsets.zero,
      color: selected
          ? Color.alphaBlend(
              cs.primary.withValues(alpha: dark ? 0.16 : 0.06),
              dark ? cs.surfaceContainerLow : cs.surface,
            )
          : null,
      child: InkWell(
        onTap: tap,
        onLongPress: dimmed ? null : onLongPress,
        child: Padding(padding: const EdgeInsets.fromLTRB(12, 10, 4, 10), child: body),
      ),
    );
    // Tuzilma holatdan qat'i nazar bir xil: bosib turilganda (tanlash boshlanadi)
    // [PressScale] qayta yaratilmasin — barmoq ko'tarilganda o'sha holat qoladi.
    card = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: selected ? Border.all(color: cs.primary, width: 1.5) : null,
      ),
      child: card,
    );
    card = PressScale(enabled: tap != null, child: card);
    card = Semantics(selected: selecting ? selected : null, enabled: selecting ? !dimmed : null, child: card);
    return Opacity(opacity: dimmed ? 0.45 : 1, child: card);
  }
}

/// Tanlash doirasi: bo'sh — kulrang chegara, tanlangan — ko'k doira va oq "✓".
class _SelectMark extends StatelessWidget {
  const _SelectMark({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: AnimatedContainer(
        duration: motionDurationOf(context, const Duration(milliseconds: 160)),
        curve: Curves.easeOut,
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? cs.primary : cs.surface.withValues(alpha: 0),
          border: Border.all(color: on ? cs.primary : cs.outline, width: 2),
        ),
        child: on ? Icon(AppIcons.check, size: 16, color: cs.onPrimary) : null,
      ),
    );
  }
}
