import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';

/// TH AI sahifasining pastki qismi ("tungi" sahifa, 2026-11-24 — mijoz AI
/// sahifasidagi shisha maydonning o'zi): suhbat davomida ustida "Tayyor
/// savollar" kapsulasi ([onPrompts]; null — yo'q), shisha savol maydoni
/// (advokat yo'riqnomasi, javob kutilayotganda "to'xtatish", yuborilgach
/// klaviatura ochiq qoladi) va ostida "TH AI javobi yakuniy yuridik qaror emas".
class LawyerAiBottomPanel extends StatelessWidget {
  const LawyerAiBottomPanel({
    super.key,
    required this.controller,
    required this.busy,
    required this.shown,
    required this.onSend,
    required this.onStop,
    this.onPrompts,
  });

  final TextEditingController controller;
  final bool busy;

  /// Maydon ko'rinib turibdimi (nur shunda aylanadi).
  final bool shown;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;
  final VoidCallback? onPrompts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final prompts = onPrompts;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MotionSize(
          alignment: Alignment.bottomCenter,
          child: prompts == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LawyerAiPromptsChip(onTap: prompts),
                  ),
                ),
        ),
        AiPromptBar(
          onSubmit: onSend,
          shown: shown,
          hints: HintFit.variants(l.lawyerAiHints),
          sendTooltip: l.commonSend,
          controller: controller,
          busy: busy,
          onStop: onStop,
          stopTooltip: l.lawyerAiStop,
          unfocusOnSubmit: false,
          maxLength: LawyerAiController.maxLength,
          tapTarget: 48,
          wrapHint: true,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 6),
        Text(
          l.lawyerAiDisclaimer,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

/// "Tayyor savollar" — shisha kapsula (suhbat davomida maydon ustida): bosilsa
/// pastki oynada sahifaga mos savollar. Ko'rinishi 40 pt, bosish joyi 48 pt.
class LawyerAiPromptsChip extends StatelessWidget {
  const LawyerAiPromptsChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final glow = Color.lerp(cs.primary, on, 0.45)!;
    return Semantics(
      button: true,
      label: l.lawyerAiSuggest,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: PressScale(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: on.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: on.withValues(alpha: 0.16)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 12, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.lightbulb, size: 18, color: glow),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l.lawyerAiSuggest,
                          style: theme.textTheme.labelLarge?.copyWith(color: on, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(AppIcons.chevronRight, size: 16, color: on.withValues(alpha: 0.7)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bolasining balandligini o'zgarganda (joylashtirishdan keyin) xabar qiladi —
/// ro'yxat pastki joyi pastdagi qism balandligiga moslansin.
class LawyerAiMeasure extends SingleChildRenderObjectWidget {
  const LawyerAiMeasure({super.key, required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderLawyerAiMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderLawyerAiMeasure renderObject) {
    renderObject.onHeight = onHeight;
  }
}

/// [LawyerAiMeasure] ning o'lchovchisi.
class RenderLawyerAiMeasure extends RenderProxyBox {
  RenderLawyerAiMeasure(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h == _last) return;
    _last = h;
    // Joylashtirish paytida emas — kadrdan keyin.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeight(h);
    });
  }
}
