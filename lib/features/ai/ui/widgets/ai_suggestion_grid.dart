import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_suggestion_card.dart';

/// Tayyor savollar (belgi va savol).
List<(IconData, String)> _suggestions(AppLocalizations l) => [
  (AppIcons.gavel, l.aiSuggestion1),
  (AppIcons.signature, l.aiSuggestion2),
  (AppIcons.work, l.aiSuggestion3),
  (AppIcons.store, l.aiSuggestion4),
];

/// Tayyor savollar 2 × 2 kartalarda (yangi chatning bo'sh holati). Bosilsa
/// savol darhol yuboriladi. [onAsk] null — savol berib bo'lmaydi (mehmon
/// limiti tugagan): kartalar xira va bosilmaydi.
class AiSuggestionGrid extends StatelessWidget {
  const AiSuggestionGrid({super.key, required this.onAsk});

  final ValueChanged<String>? onAsk;

  @override
  Widget build(BuildContext context) {
    final items = _suggestions(AppLocalizations.of(context));
    final ask = onAsk;
    Widget cell((IconData, String) item) => Expanded(
      child: AiSuggestionCard(icon: item.$1, text: item.$2, onTap: ask == null ? null : () => ask(item.$2)),
    );
    return _Dimmed(
      dimmed: onAsk == null,
      child: Column(
        children: [
          for (var row = 0; row < items.length; row += 2) ...[
            if (row > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(items[row]),
                  const SizedBox(width: 10),
                  if (row + 1 < items.length) cell(items[row + 1]) else const Spacer(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tayyor savollar gorizontal qatorda (AI bo'limi boshi): ekran chetigacha
/// boradi, ichida 16 dan boshlanadi. Kartalar balandligi teng.
class AiSuggestionStrip extends StatelessWidget {
  const AiSuggestionStrip({super.key, required this.onAsk});

  final ValueChanged<String>? onAsk;

  @override
  Widget build(BuildContext context) => _Dimmed(
    dimmed: onAsk == null,
    child: AiSuggestionRow(items: _suggestions(AppLocalizations.of(context)), onAsk: onAsk),
  );
}

/// Savol berib bo'lmaganda — xira.
class _Dimmed extends StatelessWidget {
  const _Dimmed({required this.dimmed, required this.child});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: dimmed ? 0.5 : 1,
    duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 200),
    child: child,
  );
}
