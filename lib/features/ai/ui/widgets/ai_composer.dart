import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Savol yozish maydoni: oq "kapsula" ichida matn va dumaloq "Yuborish"
/// tugmasi (matn bo'lganda kattalashib faollashadi), ostida eslatma.
/// Javob kutilayotganda tugma o'chiq (bitta savol — bitta javob).
class AiComposer extends StatelessWidget {
  const AiComposer({super.key, required this.controller, required this.sending, required this.onSend});

  final TextEditingController controller;
  final bool sending;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    const none = OutlineInputBorder(borderSide: BorderSide.none);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerLow : cs.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: dark ? cs.outlineVariant : cs.outlineVariant.withValues(alpha: 0.6)),
            boxShadow: dark
                ? null
                : [BoxShadow(color: cs.shadow.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 4))],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 5, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15.5),
                    decoration: InputDecoration(
                      hintText: l.aiInputHint,
                      filled: false,
                      isDense: true,
                      border: none,
                      enabledBorder: none,
                      focusedBorder: none,
                      disabledBorder: none,
                      contentPadding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, value, _) {
                    final enabled = !sending && value.text.trim().isNotEmpty;
                    return _SendButton(
                      tooltip: l.aiSend,
                      onPressed: enabled ? () => onSend(controller.text) : null,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l.aiDisclaimer,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

/// Dumaloq yuborish tugmasi: faol bo'lganda yumshoq "sakrab" kattalashadi.
class _SendButton extends StatelessWidget {
  const _SendButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final on = onPressed != null;
    return AnimatedScale(
      scale: on ? 1 : 0.88,
      duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 220),
      curve: on ? Curves.easeOutBack : Curves.easeOut,
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          // Tema hamma IconButton belgisini `onSurface` qiladi — to'ldirilganida oq.
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          fixedSize: const Size(40, 40),
          minimumSize: const Size(40, 40),
          disabledBackgroundColor: cs.surfaceContainerHighest,
          disabledForegroundColor: cs.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        icon: const Icon(AppIcons.sendFill, size: 19),
      ),
    );
  }
}
