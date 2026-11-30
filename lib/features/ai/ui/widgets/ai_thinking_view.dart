import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_answer_card.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_typing_dots.dart';

/// Javob kutilayotganda (AI javobi o'rnida): "yozmoqda" nuqtalari, agent
/// qadami, o'tgan vaqt, ingichka chiziq va 60 soniyadan keyin "uzoqroq davom
/// etadi" eslatmasi.
///
/// Backend jarayon hodisalarini yubormaydi va stream qilmaydi, shuning uchun
/// qadamlar haqiqiy jarayon (router → lex.uz qidiruv → o'qish → modda tanlash
/// → javob → tekshiruv) bo'yicha soat bilan almashadi. Soat va nuqtalar faqat
/// shu vidjet ekranda turganda ishlaydi.
class AiThinkingView extends StatefulWidget {
  const AiThinkingView({super.key, required this.since});

  final DateTime since;

  @override
  State<AiThinkingView> createState() => _AiThinkingViewState();
}

class _AiThinkingViewState extends State<AiThinkingView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final cs = theme.colorScheme;
    final reduce = reduceMotionOf(context);
    final sec = max(0, DateTime.now().difference(widget.since).inSeconds);
    final steps = <(int, String)>[
      (0, l.aiStepThinking),
      (3, l.aiStepSearching),
      (9, l.aiStepReading),
      (18, l.aiStepSelecting),
      (30, l.aiStepWriting),
      (46, l.aiStepVerifying),
    ];
    var label = steps.first.$2;
    for (final (at, text) in steps) {
      if (sec >= at) label = text;
    }
    final clock = '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
    final progress = min(0.96, 0.08 + (sec / 75) * 0.88);

    return Semantics(
      liveRegion: true,
      child: AiAnswerCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const AiTypingDots(),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      label,
                      key: ValueKey(label),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  clock,
                  semanticsLabel: '${l.aiElapsed} $clock',
                  style: t.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: reduce ? Duration.zero : const Duration(milliseconds: 500),
              builder: (context, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: v, minHeight: 4),
              ),
            ),
            const SizedBox(height: 8),
            Text(l.aiThinkingSub, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            if (sec >= AiLimits.slowAfterSec) ...[
              const SizedBox(height: 6),
              Text(l.aiSlow, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}
