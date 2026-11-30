import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/ai/pro_ai_error.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

import '../../logic/chat_ai_suggestions.dart';

/// Yozish maydoni ustida TH AI javob variantlari (MD 2026-11-26 §4): sarlavha va ×, so'ng
/// - kutish — aylana va "TH AI javob variantlarini tayyorlamoqda…" (javob ~20 s);
/// - xato — sababi, kerak bo'lsa "Qayta urinish";
/// - 2–3 variant — oq kartochkalar (to'liq matn, "…" yo'q); bosilgani yozish maydoniga tushadi.
/// Hech narsa o'zi yuborilmaydi.
class ChatAiSuggestionsStrip extends StatelessWidget {
  const ChatAiSuggestionsStrip({
    super.key,
    required this.state,
    required this.onPick,
    required this.onRetry,
    required this.onClose,
  });

  final ChatAiSuggestions state;
  final ValueChanged<String> onPick;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? cs.onPrimaryContainer : cs.primary;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final error = state.error;
    return Padding(
      key: const ValueKey('chat-ai-suggestions'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.sparkle, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FitText(
                      l.chatAiSuggest,
                      minScale: 0.7,
                      style: theme.textTheme.labelLarge!.copyWith(color: accent, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('chat-ai-suggestions-close'),
                    tooltip: l.chatAiSuggestClose,
                    onPressed: onClose,
                    icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: switch ((state.loading, error)) {
                  (true, _) => Row(
                    children: [
                      SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: accent)),
                      const SizedBox(width: 10),
                      Expanded(child: FitText(l.chatAiSuggestLoading, minScale: 0.7, style: muted)),
                    ],
                  ),
                  (false, final ProAiError e) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(e.text(l), minScale: 0.7, style: muted),
                      if (e.retryable)
                        TextButton.icon(
                          key: const ValueKey('chat-ai-suggestions-retry'),
                          onPressed: onRetry,
                          icon: const Icon(AppIcons.refresh, size: 18),
                          label: Text(l.commonRetry),
                        ),
                    ],
                  ),
                  _ => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FitText(l.chatAiSuggestHint, minScale: 0.7, style: muted),
                      for (final (i, text) in state.items.indexed) ...[
                        const SizedBox(height: 8),
                        _Draft(key: ValueKey('chat-ai-suggestion-$i'), text: text, onTap: () => onPick(text)),
                      ],
                    ],
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Draft extends StatelessWidget {
  const _Draft({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return PressScale(
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.35)),
            ),
          ),
        ),
      ),
    );
  }
}
