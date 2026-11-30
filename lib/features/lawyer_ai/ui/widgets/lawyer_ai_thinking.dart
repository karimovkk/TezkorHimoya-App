import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_reply_frame.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_typing_dots.dart';

/// Javob kutilmoqda: "yozmoqda" nuqtalari, "Javob tayyorlanmoqda…" va o'tgan
/// vaqt (mm:ss). Soat har soniyada faqat shu qatorni yangilaydi; sahifa
/// yashirin bo'lsa (ustida sahifa, boshqa tab) — yangilamaydi.
class LawyerAiThinking extends StatefulWidget {
  const LawyerAiThinking({super.key, required this.since});

  final DateTime since;

  @override
  State<LawyerAiThinking> createState() => _LawyerAiThinkingState();
}

class _LawyerAiThinkingState extends State<LawyerAiThinking> {
  Timer? _timer;
  ValueListenable<TickerModeData>? _mode;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (_mode?.value.enabled ?? true)) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mode = TickerMode.getValuesNotifier(context);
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
    final cs = theme.colorScheme;
    final sec = math.max(0, DateTime.now().difference(widget.since).inSeconds);
    final clock = '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
    return LawyerAiReplyFrame(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          const LawyerAiTypingDots(),
          const SizedBox(width: 12),
          // Katta matnda uzun so'z bo'linmasin — shrift biroz kichrayadi.
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: FitText(l.lawyerAiThinking, minScale: 0.6, style: theme.textTheme.titleSmall!),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            clock,
            semanticsLabel: '${l.lawyerAiElapsed} $clock',
            style: theme.textTheme.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
