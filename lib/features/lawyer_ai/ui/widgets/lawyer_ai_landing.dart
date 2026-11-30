import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_header_scrim.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_orb_stage.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_suggestion_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_prompts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_recent_drafts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_tool_card.dart';

/// TH AI'ning bo'sh suhbati — mijoz AI sahifasining o'zi (2026-11-24, egasi:
/// "advokat rolidagi AI'ni xuddi mijozdagi AI dizaynini ko'chirib qo'y,
/// moslab"): "tungi" fonda qum halqasi va ichida "TH AI / Bugun nimadan
/// boshlaymiz?", ish bilan ochilgan bo'lsa — halqa ostida kontekst kartasi
/// ([contextBar]), "Tayyor savollar" (sahifa va ishga mos — mijozning tayyor
/// savollari uslubida, gorizontal qatorda; bosilsa darhol yuboriladi),
/// "Matn bo'yicha tahlil" kartasi va "So'nggi qoralamalar".
///
/// Halqa yig'ilgach ([ready]) qolgan qismlar pastdan sekin chiqadi (mijoz
/// sahifasidagidek). Halqa ro'yxat ustidagi qatlamda va u bilan birga
/// suriladi; "tortib yangilash" qoralamalarni qayta o'qiydi.
class LawyerAiLanding extends StatelessWidget {
  const LawyerAiLanding({
    super.key,
    required this.orbKey,
    required this.geometry,
    required this.scroll,
    required this.presence,
    required this.ready,
    required this.appear,
    required this.onAssembled,
    required this.contextBar,
    required this.prompts,
    required this.onAsk,
    required this.onTextTools,
    required this.drafts,
    required this.onDraftsRetry,
    required this.onOpenDrafts,
    required this.listBottom,
    required this.onRefresh,
  });

  final GlobalKey<AiParticleOrbState> orbKey;
  final AiOrbGeometry geometry;
  final ScrollController scroll;
  final ValueNotifier<double> presence;
  final bool ready;
  final Duration appear;
  final VoidCallback onAssembled;

  /// Ish konteksti kartasi (null — bosh sahifa, kontekstsiz).
  final Widget? contextBar;
  final List<LawyerAiPrompt> prompts;
  final ValueChanged<String> onAsk;
  final VoidCallback onTextTools;
  final AsyncValue<List<LawyerAiArtifact>> drafts;
  final VoidCallback onDraftsRetry;
  final VoidCallback onOpenDrafts;

  /// Ro'yxat pastidagi joy (savol maydoni ostida qolmasin).
  final double listBottom;
  final RefreshCallback onRefresh;

  /// Tayyor savol kartasining eni: matn kattalashsa — kengroq (so'z sig'sin).
  static double promptWidth(BuildContext context) => 196 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final top = geometry.top;
    Widget later(Widget child) => AnimatedOpacity(
      opacity: ready ? 1 : 0,
      duration: appear,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: ready ? Offset.zero : const Offset(0, 0.06),
        duration: appear,
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
    const side = EdgeInsets.symmetric(horizontal: 16);
    final bar = contextBar;

    return Stack(
      children: [
        // Qum halqasi ro'yxat ustidagi qatlamda (sochilganda zarralar
        // kartalar ustidan ham uchadi; savol maydoni va sarlavha ostida
        // qoladi), ro'yxat bilan birga suriladi. Ikkalasi "tortib
        // yangilash" ichida — uning belgisi qum ustida chiziladi.
        Positioned.fill(
          child: RefreshIndicator.adaptive(
            onRefresh: onRefresh,
            edgeOffset: top,
            child: Stack(
              children: [
                ListView(
                  controller: scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(top: top, bottom: listBottom),
                  children: [
                    AiOrbSlot(
                      geometry: geometry,
                      presence: presence,
                      ready: ready,
                      appear: appear,
                      title: l.lawyerAiTitle,
                      text: l.lawyerAiIntroTitle,
                      maxTextScale: 1.3,
                    ),
                    if (bar != null) ...[later(Padding(padding: side, child: bar)), const SizedBox(height: 20)],
                    if (prompts.isNotEmpty) ...[
                      later(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: side,
                              child: SectionHeader(title: l.lawyerAiSuggest, balanced: true),
                            ),
                            AiSuggestionRow(
                              items: [
                                for (final p in prompts) (LawyerAiLabels.promptIcon(p), LawyerAiLabels.prompt(l, p)),
                              ],
                              onAsk: onAsk,
                              cardWidth: promptWidth(context),
                              maxLines: null,
                              fitWords: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    later(
                      Padding(
                        padding: side,
                        child: LawyerAiToolCard(
                          icon: AppIcons.fileDoc,
                          title: l.lawyerAiTextTitle,
                          text: l.lawyerAiTextCard,
                          onTap: onTextTools,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    later(
                      Padding(
                        padding: side,
                        child: LawyerAiRecentDrafts(value: drafts, onRetry: onDraftsRetry, onOpen: onOpenDrafts),
                      ),
                    ),
                  ],
                ),
                // Bosish faqat halqa maydonida va ro'yxatga ham yetadi —
                // surish buzilmaydi.
                Positioned.fill(
                  child: AiParticleOrb(
                    key: orbKey,
                    center: geometry.center + Offset(0, top),
                    radius: geometry.radius,
                    onAssembled: onAssembled,
                    presence: presence,
                    scroll: scroll,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Surilganda sarlavha ostiga kirgan kontent (halqa, kartalar) yopiladi.
        Positioned.fill(
          child: AiHeaderScrim(scroll: scroll, height: top, colors: AppColors.aiNight(cs)),
        ),
      ],
    );
  }
}
