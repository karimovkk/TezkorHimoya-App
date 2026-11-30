import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_error_note.dart';

/// Yozish qatori: yumaloq matn maydoni va dumaloq "Yuborish" tugmasi
/// (matn bo'lganda kattalashib faollashadi, yuborilayotganda aylana).
/// Ustida — oxirgi yuborish xatosi.
class SupportComposer extends StatelessWidget {
  const SupportComposer({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
    this.error,
    this.onCloseError,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  /// Ko'rsatiladigan xato matni (null — yo'q).
  final String? error;
  final VoidCallback? onCloseError;

  Widget _errorNote() => error == null
      ? const SizedBox(width: double.infinity)
      : Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: SupportErrorNote(text: error!, onClose: onCloseError),
        );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final motion = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220);
    final pill = OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // "Harakatni kamaytirish"da AnimatedSize yo'q (nol davomiylikda u o'z joylashuvi ichida qayta chiziladi).
            if (motion == Duration.zero)
              _errorNote()
            else
              AnimatedSize(
                duration: motion,
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: _errorNote(),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      readOnly: sending,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: supportMessageMax,
                      maxLengthEnforcement: MaxLengthEnforcement.enforced,
                      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15.5),
                      decoration: InputDecoration(
                        hintText: l.supportComposerHint,
                        hintMaxLines: 1,
                        isDense: true,
                        filled: true,
                        fillColor: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
                        border: pill,
                        enabledBorder: pill,
                        focusedBorder: pill,
                        disabledBorder: pill,
                        contentPadding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      final on = value.text.trim().isNotEmpty && !sending;
                      return AnimatedScale(
                        scale: on || sending ? 1 : 0.88,
                        duration: motion,
                        curve: on ? Curves.easeOutBack : Curves.easeOut,
                        child: IconButton.filled(
                          tooltip: l.commonSend,
                          onPressed: on ? onSend : null,
                          style: IconButton.styleFrom(
                            // Tema hamma IconButton belgisini `onSurface` qiladi — to'ldirilganida oq.
                            backgroundColor: cs.primary,
                            foregroundColor: cs.onPrimary,
                            disabledBackgroundColor: dark ? cs.surfaceContainerHighest : cs.surfaceContainerHigh,
                            disabledForegroundColor: cs.onSurfaceVariant.withValues(alpha: 0.7),
                            fixedSize: const Size(44, 44),
                            minimumSize: const Size(44, 44),
                          ),
                          icon: sending
                              ? SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: cs.onSurfaceVariant),
                                )
                              : const Icon(AppIcons.sendFill, size: 20),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
