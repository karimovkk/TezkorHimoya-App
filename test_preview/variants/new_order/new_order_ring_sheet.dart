// Yangi buyurtma oynasi — B variant (faqat ko'rinish uchun, ilovada yo'q):
// markazda katta sanoq halqasi. Tavsiya etilgani — A (`NewOrderSheet`,
// tasdiqlangan v3 kartasi oynada); egasi B ni tanlasa — shu kod asos bo'ladi.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/client_question.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';

/// B: halqa (qolgan vaqt ulushi, 5 daqiqadan kam — qizil) va ichida mm:ss,
/// ostida sarlavha, xizmat nomi, mijoz, savol, [Rad etish]
/// [Qabul qilish] va "Keyinroq" — hammasi o'rtada.
class NewOrderRingSheet extends StatelessWidget {
  const NewOrderRingSheet({super.key, required this.item, this.window = const Duration(minutes: 30)});

  final AnswerItem item;
  final Duration window;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final due = item.deadlineAt!;
    final meta = [if (item.clientName.isNotEmpty) item.clientName].join(' · ');
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CaseCountdown(
                until: due,
                warnBelow: CaseCountdown.lawyerWarn,
                builder: (context, left) => _Ring(
                  fraction: (left.inMilliseconds / window.inMilliseconds).clamp(0.0, 1.0).toDouble(),
                  color: CaseCountdown.colorOf(context),
                  time: answerClock(left),
                  label: l.sellerWorkLiveLeft,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l.newOrderArrivedTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              serverText(context, item.title),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: cs.primary),
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                meta,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
            if (item.question.isNotEmpty) ...[
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
                child: Padding(padding: const EdgeInsets.all(14), child: ClientQuestion(item.question)),
              ),
            ],
            const SizedBox(height: 16),
            SellerAnswerButtons(orderId: item.id, deadline: due, height: 52, onAnswered: (_) {}),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(120, 48)),
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(l.newOrderLater),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.fraction, required this.color, required this.time, required this.label});

  final double fraction;
  final Color color;
  final String time;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return SizedBox.square(
      dimension: 132,
      child: CustomPaint(
        painter: _RingPainter(fraction: fraction, color: color, track: cs.outlineVariant.withValues(alpha: 0.6)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.timer, size: 20, color: color),
              Text(
                time,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(label, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fraction, required this.color, required this.track});

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color || old.track != track;
}
