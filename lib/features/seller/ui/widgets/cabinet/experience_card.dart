import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_position.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/evidence_chip.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/experience_history_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_card_actions.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';

/// Bitta tajriba (versiyalari bilan; 2026-11-24 — web `ExperiencePanel`
/// kartasi bilan teng): chapda portfel (advokatlik) yoki tashkilot (oldingi
/// faoliyat) glifi, ish joyi, soha va yo'nalish, tahrirlar soni; BITTA holat
/// qatori (tekshiruvda → qaytarilgan → tasdiqlangan · N yil), operator izohi,
/// lavozimlar vaqt chizig'i, tavsif, hujjatlar (Bearer bilan ochiladi),
/// "tasdiqlangani amal qiladi" eslatmasi. Pastda ikki amal: "Tarix" va
/// holatga qarab bittasi — "Tuzatib qayta yuborish", "Tekshiruvni bekor
/// qilish" (qizil, tasdiq bilan) yoki "Tahrirlash".
class ExperienceCard extends StatelessWidget {
  const ExperienceCard({
    super.key,
    required this.group,
    required this.head,
    required this.sub,
    required this.onEdit,
    required this.onCancel,
    required this.busy,
  });

  final ExperienceGroup group;

  /// Kategoriya nomi (yoki "Tashkilot").
  final String head;

  /// Subkategoriya nomi ('' — yo'q).
  final String sub;

  /// Yangi versiya (oxirgi yozuv asosida).
  final ValueChanged<ExperienceItem> onEdit;

  /// Tekshiruvdagi versiyani bekor qilish (tasdiqni chaqiruvchi so'raydi).
  final ValueChanged<String> onCancel;
  final bool busy;

  String _period(AppLocalizations l, ExperiencePosition p) {
    DateTime? d(String s) => s.length >= 10 ? DateTime.tryParse(s.substring(0, 10)) : null;
    return [
      if (d(p.startedAt) != null) formatDate(d(p.startedAt)),
      p.isCurrent ? l.sellerCabinetExpNow : (d(p.endedAt) != null ? formatDate(d(p.endedAt)) : ''),
    ].where((s) => s.isNotEmpty).join(' – ');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final shown = group.shown!;
    final pre = shown.kind == ExperienceItem.preAdvocateKind;
    final turned = group.turnedBack;
    final title = shown.workplace.isNotEmpty ? shown.workplace : head;
    final current = group.current;
    final pending = group.pending;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final fix = turned?.status == 'changes_requested';

    // Holat: tekshiruvda → qaytarilgan → tasdiqlangan (birinchisi ko'rinadi).
    final Widget state;
    if (pending != null) {
      state = StateBar(
        icon: AppIcons.hourglass,
        title: l.sellerCabinetExpStatusPending,
        text: l.sellerProfileV3ReviewPendingText,
      );
    } else if (turned != null) {
      state = StateBar(
        icon: fix ? AppIcons.editNote : AppIcons.cancel,
        title: experienceStatusLabel(l, turned.status),
        text: fix ? l.sellerProfileV3ChangesText : l.sellerProfileV3RejectedText,
        tone: reviewBarTone(turned.status),
      );
    } else if (current != null) {
      final years = current.years;
      state = StateBar(
        icon: AppIcons.sealCheckFill,
        title: years != null && !pre
            ? l.sellerCabinetExpApprovedYears(years.toStringAsFixed(years % 1 == 0 ? 0 : 1))
            : l.sellerCabinetExpStatusApproved,
      );
    } else {
      state = StateBar(
        icon: AppIcons.info,
        title: experienceStatusLabel(l, shown.status),
        tone: reviewBarTone(shown.status),
      );
    }

    final MeritCardAction primary;
    if (fix) {
      primary = MeritCardAction(
        label: l.sellerCabinetExpFixAndResend,
        icon: AppIcons.edit,
        tonal: true,
        onPressed: busy ? null : () => onEdit(turned!),
      );
    } else if (pending != null) {
      primary = MeritCardAction(
        label: l.sellerCabinetExpCancelPending,
        icon: AppIcons.close,
        danger: true,
        onPressed: busy ? null : () => onCancel(pending.id),
      );
    } else {
      primary = MeritCardAction(
        label: l.commonEdit,
        icon: AppIcons.edit,
        tonal: true,
        onPressed: busy ? null : () => onEdit(group.latest ?? shown),
      );
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: TintedGlyph(image: pre ? MeritGlyphs.organization : MeritGlyphs.briefcase, size: 40),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    FitText([head, sub].where((s) => s.isNotEmpty).join(' · '), style: muted),
                    if (group.revisionCount > 1) ...[
                      const SizedBox(height: 2),
                      FitText(l.sellerMeritsRevisions(group.revisionCount), style: muted),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          state,
          if (turned != null && turned.rejectionReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            QuoteBlock(turned.rejectionReason, label: l.sellerProfileV3OperatorNote),
          ],
          if (shown.positions.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final (i, p) in shown.positions.indexed)
              _PositionLine(
                title: p.title,
                period: _period(l, p),
                current: p.isCurrent,
                last: i == shown.positions.length - 1,
              ),
          ],
          if (shown.description.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            QuoteBlock(shown.description.trim(), maxLines: 4),
          ],
          if (shown.evidence.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final (i, f) in shown.evidence.indexed) ...[
              if (i > 0) const SizedBox(height: 6),
              EvidenceChip(name: f.fileName, url: f.downloadUrl, fallbackPath: ExperienceItem.evidencePath(f.id)),
            ],
          ],
          if (pending != null && current != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(AppIcons.history, size: 15, color: cs.onSurfaceVariant),
                ),
                const SizedBox(width: 6),
                Expanded(child: FitText(l.sellerMeritsExpPendingKeeps, style: muted)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          MeritCardActions(
            primary: primary,
            secondary: MeritCardAction(
              label: l.sellerCabinetHistoryOpen,
              icon: AppIcons.history,
              onPressed: () => showExperienceHistory(context, id: (group.latest ?? shown).id, title: title),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lavozim qatori: chapda nuqta va ingichka chiziq (keyingi lavozimgacha),
/// nom va davr. Chiziq `Stack` da (`IntrinsicHeight` emas) — nom
/// [FitText] bilan kesilmaydi.
class _PositionLine extends StatelessWidget {
  const _PositionLine({required this.title, required this.period, required this.current, required this.last});

  final String title;
  final String period;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Stack(
      children: [
        if (!last)
          PositionedDirectional(start: 6, top: 15, bottom: 0, child: Container(width: 2, color: cs.outlineVariant)),
        Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, left: 2, right: 2),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: current ? cs.primary : cardColorOf(theme),
                    border: Border.all(color: current ? cs.primary : cs.outline, width: 2),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(title, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
                    if (period.isNotEmpty)
                      FitText(period, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
