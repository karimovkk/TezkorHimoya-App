import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Ko'k paneldagi oq asosiy tugma (yozuvi qora-kulrang): kamida 56 pt,
/// burchagi 18; yozuv ikki qatorga o'tadi, "…" bilan kesilmaydi. [busy] —
/// aylanuvchi belgi.
class PanelPrimaryButton extends StatelessWidget {
  const PanelPrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700);
    return FilledButton(
      onPressed: busy ? () {} : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: cs.onPrimary,
        foregroundColor: AppColors.brandInk,
        disabledBackgroundColor: cs.onPrimary.withValues(alpha: 0.5),
        disabledForegroundColor: AppColors.brandInk.withValues(alpha: 0.6),
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: text,
      ),
      child: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.brandInk),
            )
          : Text(label, textAlign: TextAlign.center, softWrap: true),
    );
  }
}

/// Ko'k paneldagi ikkinchi darajali tugma (oq 86 %, kamida 48 pt).
class PanelTextButton extends StatelessWidget {
  const PanelTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.singleLine = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  /// Bir qatorda (joy kam bo'lsa shrift kichrayadi, "…" yo'q) — 48 pt pastki qism uchun.
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = cs.onPrimary.withValues(alpha: 0.86);
    return TextButton(
      onPressed: busy ? () {} : onPressed,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      child: busy
          ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
          : singleLine
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(keepHyphenated(label), maxLines: 1, softWrap: false, textAlign: TextAlign.center),
            )
          : Text(keepHyphenated(label), textAlign: TextAlign.center),
    );
  }
}

/// Paneldagi ichki ko'rinish (klaviatura o'rnida): ixtiyoriy holat belgisi,
/// sarlavha, izoh — tepada (belgi ostidan), tugmalar — pastda (bosh barmoq
/// yetadigan joyda, klaviatura o'rnida). Navbat bilan paydo bo'ladi (M15:
/// sarlavha +80, matn +140, tugmalar +200 ms). Tasdiq ("unutdingizmi"), xato,
/// majburiy chiqish va "Tayyor" uchun umumiy. Matn ko'p bo'lsa (katta shrift)
/// yuqori qismi suriladi, tugmalar joyida qoladi.
class LockNoticeView extends StatelessWidget {
  const LockNoticeView({
    super.key,
    this.icon,
    this.iconSize = 84,
    required this.title,
    this.text,
    this.extra,
    this.primaryLabel,
    this.onPrimary,
    this.primaryBusy = false,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryBusy = false,
    this.doneStyle = false,
  });

  /// Holat belgisi (`IconBadge`: `duoCheckCircle`, `duoLock`, `duoWarning`).
  final IconData? icon;
  final double iconSize;
  final String title;
  final String? text;

  /// Matn ostidagi qo'shimcha qator (masalan, biometrikani taklif qilish).
  final String? extra;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final bool primaryBusy;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool secondaryBusy;

  /// "Tayyor" sarlavhasi kattaroq (`headlineSmall`).
  final bool doneStyle;

  /// Holat belgisi bormi (bor bo'lsa panel belgisi so'nadi — `PinPanel.viewHidesMark`).
  bool get hasIcon => icon != null;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final titleStyle = doneStyle
        ? (theme.textTheme.headlineSmall ?? const TextStyle()).copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onPrimary,
          )
        : PinPanelText.title(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          IconBadge(icon: icon!, size: iconSize, color: cs.onPrimary),
          SizedBox(height: IconBadge.gapBelow(iconSize, 18)),
        ],
        FadeSlideIn(
          delay: const Duration(milliseconds: 80),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Semantics(header: true, child: BalancedText(keepHyphenated(title), style: titleStyle)),
          ),
        ),
        if (text != null) ...[
          const SizedBox(height: 10),
          FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: BalancedText(keepHyphenated(text!), style: PinPanelText.body(context)),
            ),
          ),
        ],
        if (extra != null) ...[
          const SizedBox(height: 14),
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: BalancedText(keepHyphenated(extra!), style: PinPanelText.messageStrong(context)),
            ),
          ),
        ],
      ],
    );
    final hasButtons = primaryLabel != null || secondaryLabel != null;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(width: double.infinity, child: content),
          ),
        ),
        if (hasButtons)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (primaryLabel != null)
                      PanelPrimaryButton(label: primaryLabel!, onPressed: onPrimary, busy: primaryBusy),
                    if (secondaryLabel != null) ...[
                      const SizedBox(height: 8),
                      PanelTextButton(label: secondaryLabel!, onPressed: onSecondary, busy: secondaryBusy),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
