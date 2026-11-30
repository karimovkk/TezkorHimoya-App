import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Pastki panel (2026-11-28, egasi namunasi): chapda dumaloq qo'ng'iroq tugmasi ([leading], bo'lmasa — yo'q), o'ngda
/// asosiy amal. Panel oq/sahifa rangida, tepada ingichka chiziq, iPhone pastki chetidan yuqorida.
class OrderBottomBar extends StatelessWidget {
  const OrderBottomBar({super.key, required this.main, this.leading, this.note = ''});

  final Widget main;
  final Widget? leading;

  /// Tugma ustidagi qisqa izoh ('' — yo'q).
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lead = leading;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (note.isNotEmpty) ...[
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  if (lead != null) ...[lead, const SizedBox(width: 12)],
                  Expanded(child: main),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dumaloq qo'ng'iroq tugmasi (56 pt, och kulrang doira, telefon belgisi): kutishda — aylana.
class RoundCallButton extends StatelessWidget {
  const RoundCallButton({super.key, required this.tooltip, this.onPressed, this.busy = false});

  final String tooltip;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null && !busy,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: cs.surfaceContainerHighest,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: busy ? null : onPressed,
            child: SizedBox.square(
              dimension: 56,
              child: Center(
                child: busy
                    ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.2))
                    : Icon(AppIcons.call, size: 24, color: cs.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
