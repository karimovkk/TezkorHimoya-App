import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Tik qadamlardagi bitta qadam ([VerticalSteps]).
class VerticalStep {
  const VerticalStep({
    required this.title,
    this.text = '',
    this.image,
    this.statusIndex,
    this.ring,
    this.closed = false,
    this.action,
  });

  final String title;

  /// Ostidagi izoh (sana, holat, "Ixtiyoriy").
  final String text;

  /// Doira ichidagi belgi (bir rangli PNG — `assets/images/glyphs/…`).
  /// null — holat belgisi [statusIndex] bo'yicha (so'rov, qabul, ish,
  /// natija — [CaseStepTrack.keys]), u ham bo'lmasa — qadam tartibi bo'yicha.
  final String? image;
  final int? statusIndex;

  /// Hozirgi qadam doirasi atrofida kamayuvchi halqa (muddatdan qolgan ulush).
  final double? ring;

  /// Bekor qilingan: kulrang doira, ichida "×"; oldingi chiziq kulrang.
  final bool closed;

  /// Shu qadam tagidagi bitta amal (odatda hozirgi qadamda: "Hujjat yuklash").
  final Widget? action;
}

/// Tik qadamlar (2026-11-20; Buyurtmalardagi "Jarayon tarixi" naqshi —
/// endi umumiy: tasdiq yo'li, tayyorgarlik qadamlari): chapda qadam doirasi
/// va pastga chiziq, o'ngda nomi, izohi va (bo'lsa) bitta amal.
///
/// - [current] dan oldingilar — bajarilgan: to'q doira (ichida karta rangidagi
///   belgi; [checkPassed] — belgi o'rnida "✓"), nomi to'q;
/// - [current] — hozirgisi: ko'k doira (yengil nur yoki [VerticalStep.ring]
///   halqasi), nomi ko'k, izohi qalinroq;
/// - keyingilar — kulrang doira va matn. [current] = qadamlar soni — hammasi
///   bajarilgan.
/// - Chiziq bajarilgan qadamlar orasida to'q, hozirgisiga kirishda to'qdan
///   ko'kka o'tadi, qolgani kulrang.
///
/// Hech narsa kesilmaydi: matn o'raladi, eng uzun so'z sig'magudek bo'lsa
/// (tor ekran, katta matn) shrift kichrayadi. [announce] — ekran o'quvchi
/// har qadamni holati bilan o'qiydi ("Hujjatlar, hozirgi qadam").
class VerticalSteps extends StatelessWidget {
  const VerticalSteps({
    super.key,
    required this.steps,
    required this.current,
    this.nodeSize = 34,
    this.checkPassed = false,
    this.announce = true,
    this.quietText = false,
  });

  final List<VerticalStep> steps;
  final int current;

  /// Doira o'lchami (nur yoki halqa — uning tashqarisida).
  final double nodeSize;
  final bool checkPassed;
  final bool announce;

  /// Hozirgi qadam izohi oddiy vaznda va kulrang (2026-11-27, advokat bosh
  /// sahifasi: qalin qora izoh ko'k nomdan kuchliroq ko'rinardi). false — avvalgidek.
  final bool quietText;

  /// Bajarilgan qadamdagi "✓" belgisi.
  static const checkImage = 'assets/images/glyphs/done_badge.png';

  CaseNodeState _stateOf(int i) =>
      i < current ? CaseNodeState.passed : (i == current ? CaseNodeState.current : CaseNodeState.later);

  @override
  Widget build(BuildContext context) {
    final l = announce ? AppLocalizations.of(context) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(
            index: i,
            step: steps[i],
            state: _stateOf(i),
            nodeSize: nodeSize,
            image: checkPassed && i < current && !steps[i].closed ? checkImage : steps[i].image,
            line: i < steps.length - 1 ? _lineOf(i) : null,
            quietText: quietText,
            stateLabel: l == null
                ? ''
                : (i < current ? l.coreKitStepDone : (i == current && !steps[i].closed ? l.coreKitStepCurrent : '')),
          ),
      ],
    );
  }

  /// Qadamdan keyingi chiziq: bajarilgan qadamdan bajarilganiga — to'q;
  /// hozirgisiga — to'qdan ko'kka; qolgani (bekor qilinganiga ham) — kulrang.
  _Line _lineOf(int i) {
    final next = steps[i + 1];
    if (i >= current || next.closed) return _Line.rail;
    return i + 1 < current ? _Line.ink : _Line.into;
  }
}

enum _Line { rail, ink, into }

/// Bitta tik qadam: chapda doira va pastga chiziq, o'ngda nomi va izohi.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.step,
    required this.state,
    required this.nodeSize,
    required this.image,
    required this.line,
    required this.stateLabel,
    this.quietText = false,
  });

  final bool quietText;
  final int index;
  final VerticalStep step;
  final CaseNodeState state;
  final double nodeSize;
  final String? image;

  /// Pastga chiziq (oxirgi qadamda — yo'q).
  final _Line? line;

  /// Ekran o'quvchi uchun holat ("bajarildi"); bo'sh — qo'shilmaydi.
  final String stateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = CaseStepPalette.of(context);
    final box = nodeSize + CaseStepNode.haloOf(nodeSize) * 2;
    final closed = step.closed;
    final now = state == CaseNodeState.current && !closed;
    final kind = line;
    final top = kind == _Line.ink || kind == _Line.into ? p.ink : p.rail;
    final bottom = kind == _Line.into ? p.active : (kind == _Line.ink ? p.ink : p.rail);
    final action = step.action;
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitText(
          step.title,
          style: theme.textTheme.titleSmall!.copyWith(
            fontWeight: FontWeight.w700,
            color: now ? cs.primary : (state == CaseNodeState.passed ? cs.onSurface : cs.onSurfaceVariant),
          ),
        ),
        if (step.text.isNotEmpty) ...[
          const SizedBox(height: 2),
          FitText(
            step.text,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: now && !quietText ? cs.onSurface : cs.onSurfaceVariant,
              fontWeight: now && !quietText ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ],
    );
    // Doira va chiziq chap ustunda (qator balandligi — matndan, kamida doira);
    // o'ng tomonda istalgan vidjet bo'lishi mumkin (amal tugmasi ham).
    return Stack(
      children: [
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: box,
          child: Column(
            children: [
              CaseStepNode(
                index: step.statusIndex ?? index,
                state: state,
                size: nodeSize,
                ring: state == CaseNodeState.current ? step.ring : null,
                closed: closed,
                image: image,
              ),
              if (kind != null)
                Expanded(
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [top, bottom],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: box + 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box),
            child: Padding(
              padding: EdgeInsets.only(top: 8, bottom: kind != null ? 14 : 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stateLabel.isEmpty)
                    texts
                  else
                    MergeSemantics(
                      child: Semantics(value: stateLabel, child: texts),
                    ),
                  if (action != null) ...[const SizedBox(height: 10), action],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
