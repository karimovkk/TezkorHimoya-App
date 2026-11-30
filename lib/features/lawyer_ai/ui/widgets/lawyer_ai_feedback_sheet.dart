import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';

/// Javobni baholash oynasi (2026-11-23, web `CopilotAnswer.tsx` — `Feedback`):
/// 5 yulduz (oltin), "Foydali", ixtiyoriy izoh (500 belgigacha, shaxsiy
/// ma'lumotsiz) va "Yuborish" (yulduz tanlanmaguncha nofaol). Avvalgi baho
/// bo'lsa ([initial]) — o'zgartirish uchun o'sha qiymatlar bilan ochiladi.
///
/// Yuborilayotganda oyna yopilmaydi; xato oynaning o'zida. Matn maydoni bor —
/// sudrab yopilmaydi (yozilgan izoh tasodifan yo'qolmasin). true — yuborildi.
Future<bool> showLawyerAiFeedbackSheet(
  BuildContext context, {
  required Future<void> Function(LawyerAiFeedback feedback) submit,
  LawyerAiFeedback? initial,
}) async {
  final sent = await showActionSheet<bool>(
    context,
    enableDrag: false,
    builder: (_) => _FeedbackSheet(initial: initial, submit: submit),
  );
  return sent ?? false;
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet({required this.initial, required this.submit});

  final LawyerAiFeedback? initial;
  final Future<void> Function(LawyerAiFeedback feedback) submit;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  late int _rating = widget.initial?.rating ?? 0;
  late bool? _useful = widget.initial?.useful;
  late final _comment = TextEditingController(text: widget.initial?.comment ?? '');
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rating == 0 || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.submit(LawyerAiFeedback(rating: _rating, useful: _useful, comment: _comment.text.trim()));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final text = errorText(context, e);
      setState(() {
        _busy = false;
        _error = text.isNotEmpty ? '${l.lawyerAiFeedbackError} $text' : l.lawyerAiFeedbackError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return ActionSheet(
      icon: AppIcons.duoStar,
      title: l.lawyerAiFeedbackTitle,
      lead: l.lawyerAiFeedbackLead,
      canPop: !_busy,
      error: _error,
      busy: _busy,
      confirmLabel: l.lawyerAiFeedbackSend,
      onConfirm: _rating == 0 ? null : _send,
      cancelLabel: l.commonCancel,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        Semantics(
          label: _rating == 0 ? l.lawyerAiFeedbackPick : l.lawyerAiFeedbackStar(_rating),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var n = 1; n <= 5; n++)
                IconButton(
                  tooltip: l.lawyerAiFeedbackStar(n),
                  isSelected: n <= _rating,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: _busy
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() => _rating = n);
                        },
                  icon: Icon(
                    n <= _rating ? AppIcons.starFill : AppIcons.star,
                    size: 30,
                    color: n <= _rating ? AppColors.rating(cs) : cs.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: _UsefulPill(
            selected: _useful == true,
            onTap: _busy ? null : () => setState(() => _useful = _useful == true ? null : true),
          ),
        ),
        const SizedBox(height: 14),
        // Izoh nomi maydon ustida — uzun nom maydon ichida kesilmasin.
        Text(l.lawyerAiFeedbackComment, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 6),
        Semantics(
          label: l.lawyerAiFeedbackComment,
          child: AppTextField(
            controller: _comment,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: lawyerAiFeedbackMax,
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
      ],
    );
  }
}

/// "Foydali" — yoqiladigan kapsula (tanlangani to'liq ko'k, oq yozuv).
class _UsefulPill extends StatelessWidget {
  const _UsefulPill({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = dark ? AppColors.brandBlue : cs.primary;
    final fg = selected ? cs.onPrimary : cs.onSurface;
    return Semantics(
      button: true,
      toggled: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: AnimatedContainer(
              duration: motionDurationOf(context, const Duration(milliseconds: 200)),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? fill : (dark ? cs.surfaceContainerLow : cs.surface),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: selected ? fill : cs.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.thumbUp, size: 18, color: fg),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l.lawyerAiFeedbackUseful,
                      style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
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
