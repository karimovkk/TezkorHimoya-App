import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Jarayon qadami holati.
enum OrderTimelineState { done, current, next }

/// Jarayon qadami: kulrang nom ("Qabul qilindi"), ostida qiymat ("Mutaxassis"), o'ngda vaqt ("14:05") va ostida izoh
/// ("18.11.2026", "taxminiy").
class OrderTimelineStep {
  const OrderTimelineStep({
    required this.label,
    required this.value,
    required this.state,
    this.time = '',
    this.note = '',
  });

  final String label;
  final String value;
  final String time;
  final String note;
  final OrderTimelineState state;
}

/// "Jarayon" (2026-11-28, egasi namunasi — "Trip Info"): chapda tik yo'l — o'tilgan va joriy qadam ko'k doira (joriysi
/// atrofida nur), keyingilari kulrang halqa; ko'k chiziq joriy qadamgacha tushadi. Har qadamda nom, qiymat, o'ngda vaqt
/// va izoh. Ekran o'quvchiga har qadam bitta gap.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.title, required this.steps});

  final String title;
  final List<OrderTimelineStep> steps;

  static const _dot = 18.0;
  static const _rail = 30.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        for (final (i, s) in steps.indexed)
          MergeSemantics(
            // Chap yo'l matn balandligiga cho'ziladi: o'lchamni matn beradi, yo'l — Positioned.
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: _rail,
                  child: _Rail(
                    state: s.state,
                    first: i == 0,
                    last: i == steps.length - 1,
                    // Pastga chiziq: keyingi qadam ham o'tilgan yoki joriy bo'lsa — ko'k.
                    downActive: i + 1 < steps.length && steps[i + 1].state != OrderTimelineState.next,
                    upActive: s.state != OrderTimelineState.next,
                    color: cs.primary,
                    idle: cs.outlineVariant,
                    dot: _dot,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(left: _rail + 10, bottom: i == steps.length - 1 ? 0 : 18),
                  child: _StepBody(step: s),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Qadam matni: chapda nom va qiymat, o'ngda vaqt va izoh; tor joy yoki katta matnda — hammasi ustma-ust.
class _StepBody extends StatelessWidget {
  const _StepBody({required this.step});

  final OrderTimelineStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = step;
    final muted = s.state == OrderTimelineState.next;
    return LayoutBuilder(
      builder: (context, c) {
        final label = FitText(
          s.label,
          minScale: 0.7,
          style: theme.textTheme.bodySmall!.copyWith(
            color: muted ? cs.onSurfaceVariant.withValues(alpha: 0.8) : cs.onSurfaceVariant,
          ),
        );
        final value = FitText(
          s.value,
          minScale: 0.7,
          style: theme.textTheme.bodyLarge!.copyWith(
            fontWeight: FontWeight.w600,
            color: muted ? cs.onSurfaceVariant : cs.onSurface,
          ),
        );
        final time = s.time.isEmpty
            ? null
            : FitText(s.time, minScale: 0.7, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700));
        final note = s.note.isEmpty
            ? null
            : FitText(s.note, minScale: 0.7, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant));
        // Tor joy yoki katta matn: vaqt va izoh qiymat ostida (so'z bo'linmaydi, hech narsa toshmaydi).
        final stacked = c.maxWidth < 240 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
        if ((time == null && note == null) || stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: 2),
              value,
              if (time != null) ...[const SizedBox(height: 2), time],
              ?note,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [label, const SizedBox(height: 2), value],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: c.maxWidth * 0.45),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [?time, ?note]),
            ),
          ],
        );
      },
    );
  }
}

/// Qadamning chap yo'li: doira va yuqori/pastki chiziq bo'laklari.
class _Rail extends StatelessWidget {
  const _Rail({
    required this.state,
    required this.first,
    required this.last,
    required this.downActive,
    required this.upActive,
    required this.color,
    required this.idle,
    required this.dot,
  });

  final OrderTimelineState state;
  final bool first;
  final bool last;
  final bool downActive;
  final bool upActive;
  final Color color;
  final Color idle;
  final double dot;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final current = state == OrderTimelineState.current;
    final done = state == OrderTimelineState.done;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        if (!last)
          Positioned(
            top: dot / 2 + 2,
            bottom: -2,
            child: Container(width: 3, color: downActive ? color : idle),
          ),
        if (!first) Positioned(top: 0, height: 3, child: Container(width: 3, color: upActive ? color : idle)),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? color : surface,
              border: Border.all(color: done || current ? color : idle, width: current ? 5 : 2.5),
              boxShadow: current ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10)] : null,
            ),
          ),
        ),
      ],
    );
  }
}
