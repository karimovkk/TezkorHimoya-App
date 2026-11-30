import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/evidence_chip.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';

/// Bitta yutuq (versiyalari bilan; 2026-11-24, web `AchievementsPanel` kartasi
/// bilan to'liq teng): chapda ish bosqichi glifi (tergovgacha — hujjat,
/// surishtiruv — lupa, tergov — ro'yxat, sud — bolg'a), bosqich va natija,
/// kategoriya, sana va versiya; BITTA holat qatori (ko'k / kulrang / qizil);
/// qaytarilgan bo'lsa — operator izohi; dastur tahlili o'tmagani va
/// "tasdiqlangani ko'rinib turadi" eslatmasi. Bosh qism bosilsa (o'ngda
/// strelka) — "Batafsil" shu kartaning o'zida silliq ochiladi: sizning
/// izohingiz, mijozlar ko'radigan matn (operator tasdiqlagan), yuklangan
/// hujjatlar (Bearer bilan ochiladi), yuborilgan va qaror sanalari, tekshiruv
/// bosqichlari. Pastda bitta amal — tuzatib qayta yuborish yoki yangi versiya.
class AchievementCard extends StatefulWidget {
  const AchievementCard({
    super.key,
    required this.group,
    required this.config,
    required this.categories,
    required this.onRevise,
  });

  final AchievementGroup group;
  final AchievementConfig? config;
  final List<ServiceCategory> categories;

  /// Yangi versiya (null — mumkin emas).
  final VoidCallback? onRevise;

  /// Holat → tekshiruv bosqichi (web `STEP_AT`).
  static const _at = {
    'ai_analysis_pending': 'ai_advisory_analysis',
    'pending_review': 'operator_review',
    'changes_requested': 'operator_review',
    'rejected': 'operator_review',
    'approved': 'public_profile',
  };

  static const _images = {
    'evidence_upload': MeritGlyphs.upload,
    'submission': MeritGlyphs.send,
    'ai_advisory_analysis': MeritGlyphs.ai,
    'operator_review': MeritGlyphs.person,
    'public_profile': MeritGlyphs.visibility,
  };

  static String? _stepLabel(AppLocalizations l, String step) => switch (step) {
    'evidence_upload' => l.sellerCabinetFlowEvidence,
    'submission' => l.sellerCabinetFlowSubmission,
    'ai_advisory_analysis' => l.sellerCabinetFlowAi,
    'operator_review' => l.sellerCabinetFlowOperator,
    'public_profile' => l.sellerCabinetFlowPublic,
    _ => null,
  };

  @override
  State<AchievementCard> createState() => _AchievementCardState();
}

class _AchievementCardState extends State<AchievementCard> {
  /// "Batafsil" ochiq.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final group = widget.group;
    final onRevise = widget.onRevise;
    final a = group.shown!;
    final cfg = widget.config;
    // Backend yorlig'i ilova tili va yozuvida (kirillda backend `uz_cyrl` bersa — u).
    String text(Labelled x) => serverI18n(context, x.i18n, x.label);
    final own = a.stageLabel;
    final ownResult = a.resultLabel;
    final stage = cfg?.labelWith(a.stage, cfg.stages, own, text) ?? (own == null ? '' : text(own));
    final result = cfg?.labelWith(a.result, cfg.results, ownResult, text) ?? (ownResult == null ? '' : text(ownResult));
    final known = widget.categories.where((c) => c.id == a.categoryId).firstOrNull;
    final category = known != null
        ? categoryLabel(l, lang, slug: known.slug, title: known.title)
        : (a.categoryTitle.isNotEmpty ? categoryLabel(l, lang, title: a.categoryTitle) : l.sellerCabinetAchNoCategory);
    // Nomi bo'lmagan qiymat kod bo'lib chiqmaydi (web: yorliqsiz qiymat ko'rsatilmaydi).
    final title = stage.isNotEmpty ? stage : result;
    final sub = stage.isNotEmpty ? result : '';
    final date = a.achievedAt.isNotEmpty ? formatDate(DateTime.tryParse(a.achievedAt)) : '';
    final version = a.version;
    final meta = [
      category,
      if (date.isNotEmpty) date,
      // "2-versiya" qator oxirida bo'linmaydi (defisdan keyin so'z ulagichi).
      if (version != null && version > 1) l.sellerCabinetVersionN('${version.round()}').replaceAll('-', '-\u2060'),
    ].join(' · ');
    final look = achievementStatusLook(l, a.status);
    final fix = a.status == 'changes_requested';

    // Tekshiruv bosqichlari (config `workflow`): o'tilgani — "✓", hozirgisi — ko'k,
    // rad etilganda — kulrang "×".
    final steps = [
      for (final s in cfg?.workflow ?? const <String>[])
        if (AchievementCard._stepLabel(l, s) != null) s,
    ];
    final finished = a.status == 'approved' || a.status == 'superseded';
    final at = steps.indexOf(AchievementCard._at[a.status] ?? '');
    final current = finished ? steps.length : (at < 0 ? 0 : at);
    final sent = a.submittedOn;
    final decided = a.reviewedOn;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);

    // "Batafsil" ichi.
    final details = <Widget>[
      if (a.description.trim().isNotEmpty) ...[
        const SizedBox(height: 8),
        QuoteBlock(a.description.trim(), label: l.sellerMeritsYourText, maxLines: 4),
      ],
      if (a.status == 'approved' && a.publicDescription.isNotEmpty) ...[
        const SizedBox(height: 10),
        QuoteBlock(a.publicDescription, label: l.sellerMeritsPublicText, maxLines: 4),
      ],
      if (a.evidence.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(l.sellerMeritsFilesTitle, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 8),
        for (final (i, f) in a.evidence.indexed) ...[
          if (i > 0) const SizedBox(height: 6),
          EvidenceChip(name: f.fileName, url: f.downloadUrl, fallbackPath: Achievement.evidencePath(f.id)),
        ],
      ],
      if (sent != null || decided != null) ...[
        const SizedBox(height: 12),
        if (sent != null) _Note(icon: AppIcons.send, text: l.sellerMeritsSentOn(formatDate(sent))),
        if (sent != null && decided != null) const SizedBox(height: 4),
        if (decided != null) _Note(icon: AppIcons.calendar, text: l.sellerMeritsDecidedOn(formatDate(decided))),
      ],
      if (steps.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(l.sellerProfileV3ReviewSteps, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 10),
        VerticalSteps(
          current: current,
          checkPassed: true,
          steps: [
            for (final (i, s) in steps.indexed)
              VerticalStep(
                title: AchievementCard._stepLabel(l, s)!,
                image: AchievementCard._images[s],
                closed: a.status == 'rejected' && i == current,
              ),
          ],
        ),
      ],
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bosh qism bosilsa — "Batafsil" shu kartaning o'zida ochiladi (o'ngda strelka).
          MergeSemantics(
            child: Semantics(
              button: details.isNotEmpty,
              expanded: details.isNotEmpty ? _open : null,
              hint: details.isNotEmpty ? l.commonDetails : null,
              child: InkWell(
                onTap: details.isEmpty ? null : () => setState(() => _open = !_open),
                borderRadius: BorderRadius.circular(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: TintedGlyph(image: MeritGlyphs.stage(a.stage), size: 40),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title.isNotEmpty)
                            FitText(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                          if (sub.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            FitText(sub, style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                          ],
                          const SizedBox(height: 6),
                          FitText(meta, style: muted),
                        ],
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                          child: Icon(AppIcons.expand, size: 20, color: cs.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StateBar(icon: look.icon, title: look.title, text: look.note, tone: look.tone),
          if (a.turnedBack && a.reason.isNotEmpty) ...[
            const SizedBox(height: 10),
            QuoteBlock(a.reason, label: l.sellerProfileV3OperatorNote),
          ],
          // Dastur tekshiruvi o'tkazilmagani — kartada (web kabi), boshqa
          // holatlarni bosqichlar ko'rsatadi.
          if (a.ai == 'manual') ...[
            const SizedBox(height: 10),
            _Note(icon: AppIcons.person, text: l.sellerCabinetAchAiManual),
          ],
          if (group.pending != null && group.current != null) ...[
            const SizedBox(height: 10),
            _Note(icon: AppIcons.history, text: l.sellerCabinetAchPendingKeeps),
          ],
          if (details.isNotEmpty)
            MotionSize(
              duration: const Duration(milliseconds: 240),
              child: _open
                  ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: details)
                  : const SizedBox(width: double.infinity),
            ),
          if (fix || onRevise != null) ...[
            const SizedBox(height: 10),
            InlineAction(
              label: fix ? l.sellerCabinetExpFixAndResend : l.sellerCabinetAchRevise,
              icon: AppIcons.edit,
              expand: true,
              onPressed: onRevise,
            ),
          ],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: FitText(text, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
        ),
      ],
    );
  }
}
