import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_capsule_summary.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

/// "Jarayon tarixi" kapsulasining ichi: ish kartasidagi o'sha 4 qadam (o'z
/// belgilari bilan — so'rov, advokat, konsultatsiya kanali, natija) tik
/// joylashgan: chapda doira (o'tilgan — to'q, hozirgisi — ko'k, keyingisi —
/// kulrang) va pastga chiziq, o'ngda nomi va sanasi ("Advokat · Dilshod
/// Rahimov · 20.11.2026, 11:53"; sig'masa — ism va sana ustma-ust, "·" siz; sana
/// va soat bo'linmaydi). Sanalar holat tarixidan; baholash oynasi ochiq bo'lsa
/// "Natija" atrofida kamayuvchi halqa (kartadagidek).
///
/// Bekor qilingan so'rov: yetilgan qadamlar va oxirida kulrang "×" ("Bekor
/// qilindi · sana"); muddati o'tgani — kulrang soat (kartadagi holat qatori va
/// ro'yxat bilan bir xil belgi).
class UrgentHistorySteps extends StatelessWidget {
  const UrgentHistorySteps({super.key, required this.request, this.rateClosed = false});

  final UrgentRequest request;

  /// Baholash oynasi shu ekranda yopilgan ([UrgentCaseCard.rateClosed]).
  final bool rateClosed;

  static const _node = 34.0;
  static const _gap = 8.0;
  static const _sep = ' · ';

  /// Kapsula ostidagi qisqa qiymat — oxirgi voqea (Buyurtmalardagi kabi):
  /// "Yakunlandi: …", "Bekor qilindi: …", "Muddati o'tdi: …", "Ish boshlandi:
  /// …", advokat olgan / uchrashuv belgilangan — "Qabul qilindi: …" (sahifa
  /// boshidagi "Yuborildi: …" takrorlanmaydi), qolganida — "Yuborildi: …".
  /// Sana noma'lum bo'lsa — yuborilgan vaqt. Sana va soat bo'linmaydi (tor
  /// ekranda "Qabul qilindi:" / "19.11.2026, 22:00" — vaqt yolg'iz qolmaydi).
  static String summary(AppLocalizations l, UrgentRequest r) {
    String at(String label, DateTime? when) => when == null ? '' : '$label: ${urgentKeep(formatDateTime(when))}';
    final latest = switch (r.status) {
      'completed' => at(l.urgentListDone, r.completedAt ?? UrgentStatusHead.changedAt(r, const {'completed'})),
      'cancelled' => at(l.urgentListCancelled, r.cancelledAt ?? UrgentStatusHead.changedAt(r, const {'cancelled'})),
      'expired' => at(l.urgentListExpired, UrgentStatusHead.changedAt(r, const {'expired'})),
      'in_progress' || 'meeting_active' => at(
        l.ordersHistoryStarted,
        UrgentStatusHead.changedAt(r, const {'in_progress', 'meeting_active'}),
      ),
      'claimed' ||
      'scheduled' => at(l.urgentStepAccepted, UrgentStatusHead.changedAt(r, const {'claimed', 'scheduled'})),
      _ => '',
    };
    if (latest.isNotEmpty) return latest;
    final sent = UrgentStatusHead.sentAt(r);
    return sent == null ? '' : l.urgentReqSentAt(urgentKeep(formatDateTime(sent)));
  }

  /// Tik qadamlar (tartibda) — sof, testlar uchun ham. [rateClosed] — baholash
  /// oynasi shu ekranda yopilgan.
  static List<UrgentHistoryRow> rowsOf(AppLocalizations l, UrgentRequest r, DateTime now, {bool rateClosed = false}) {
    final images = UrgentGlyphs.stepsOf(r);
    final titles = UrgentLabels.trackLabels(l);
    final sent = UrgentStatusHead.sentAt(r);
    final taken = UrgentStatusHead.changedAt(r, const {'claimed', 'scheduled'});
    final started = UrgentStatusHead.changedAt(r, const {'in_progress', 'meeting_active'});
    final lawyer = UrgentLabels.cardLawyer(r);
    String join(List<String> parts) => parts.where((s) => s.isNotEmpty).join(_sep);

    // Sana va soat bo'linmaydi ("20.11.2026, 11:53" bir qatorda).
    String when(DateTime? at) => urgentKeep(formatDateTime(at));

    final step = UrgentLabels.step(r.status);
    if (step == 0) {
      // Qayergacha yetgani (tarixdan): advokat oldimi, konsultatsiya boshlandimi.
      final reached = started != null ? 3 : (taken != null ? 2 : 1);
      final texts = [
        when(sent),
        join([lawyer, when(taken)]),
        when(started),
      ];
      final closedAt = r.cancelledAt ?? UrgentStatusHead.changedAt(r, const {'cancelled', 'expired'});
      final expired = r.status == 'expired';
      return [
        for (var i = 0; i < reached; i++)
          UrgentHistoryRow(
            image: images[i],
            state: CaseNodeState.passed,
            title: titles[i],
            text: texts[i],
            line: true,
            // O'tilgan qadamlar orasi — to'q; oxirgisidan "×" gacha — kulrangga o'tadi.
            lineInk: i + 1 < reached,
          ),
        UrgentHistoryRow(
          // Muddati o'tgan — kulrang soat; bekor qilingan — kulrang "×".
          image: expired ? UrgentGlyphs.expired : images[reached.clamp(0, 3)],
          closed: !expired,
          state: CaseNodeState.later,
          title: UrgentLabels.status(l, r.status),
          text: when(closedAt),
        ),
      ];
    }

    final allPassed = rateClosed ? r.status == 'completed' : UrgentCaseCard.allPassedAt(r, now);
    final current = allPassed ? 4 : step - 1;
    final done = r.status == 'completed' ? (r.completedAt ?? UrgentStatusHead.changedAt(r, const {'completed'})) : null;
    final texts = [
      when(sent),
      current >= 1 ? join([lawyer, when(taken)]) : '',
      started != null
          ? when(started)
          : (r.scheduledAt != null && current <= 2 ? l.urgentHintScheduled(when(r.scheduledAt)) : ''),
      done != null ? when(done) : l.ordersHistoryResultLater,
    ];
    return [
      for (var i = 0; i < 4; i++)
        UrgentHistoryRow(
          image: images[i],
          state: i < current ? CaseNodeState.passed : (i == current ? CaseNodeState.current : CaseNodeState.later),
          ring: i == current && !rateClosed ? UrgentCaseCard.ringAt(r, now) : null,
          title: titles[i],
          text: texts[i],
          line: i < 3,
          lineInk: i + 1 < current,
          lineInto: i == current - 1,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = rowsOf(AppLocalizations.of(context), request, UrgentCaseCard.now(), rateClosed: rateClosed);
    // Matn eni oldindan o'lchanadi: qatorlar `IntrinsicHeight` ichida (chiziq
    // matn bo'yicha cho'ziladi) — u yerda `FitText` ishlamaydi.
    return LayoutBuilder(
      builder: (context, c) {
        final textWidth = c.maxWidth - _box - _gap;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final row in rows) _Row(row: row, textWidth: textWidth)],
        );
      },
    );
  }

  static double get _box => _node + CaseStepNode.haloOf(_node) * 2;
}

/// Tik qadam: belgi, holat, nomi va izohi; pastga chiziq.
class UrgentHistoryRow {
  const UrgentHistoryRow({
    required this.image,
    required this.state,
    required this.title,
    required this.text,
    this.ring,
    this.closed = false,
    this.line = false,
    this.lineInk = false,
    this.lineInto = false,
  });

  final String image;
  final CaseNodeState state;
  final String title;
  final String text;
  final double? ring;

  /// Bekor qilingan / muddati o'tgan: kulrang "×".
  final bool closed;

  /// Pastga chiziq bormi (oxirgi qadamda — yo'q).
  final bool line;

  /// Chiziq to'q (keyingi qadam ham o'tilgan).
  final bool lineInk;

  /// Chiziq hozirgi qadamga kiradi: to'qdan ko'kka o'tadi.
  final bool lineInto;
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.textWidth});

  final UrgentHistoryRow row;
  final double textWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = CaseStepPalette.of(context);
    final r = row;
    const node = UrgentHistorySteps._node;
    final now = r.state == CaseNodeState.current && !r.closed;
    final passed = r.state == CaseNodeState.passed;
    final top = passed ? p.ink : p.rail;
    final bottom = r.lineInto ? p.active : (r.lineInk ? p.ink : p.rail);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // Eng uzun so'z ham sig'adi (tor ekran, katta matn — shrift biroz kichrayadi).
    TextStyle fit(String s, TextStyle style) {
      if (s.isEmpty || !textWidth.isFinite || textWidth <= 0) return style;
      final k = FitText.fit(s, style, scaler: scaler, direction: direction, maxWidth: textWidth).scale;
      return FitText.scaled(style, k);
    }

    final titleStyle = theme.textTheme.titleSmall!.copyWith(
      fontWeight: FontWeight.w700,
      color: now ? cs.primary : (passed ? cs.onSurface : cs.onSurfaceVariant),
    );
    final textStyle = theme.textTheme.bodyMedium!.copyWith(
      color: now ? cs.onSurface : cs.onSurfaceVariant,
      fontWeight: now ? FontWeight.w600 : FontWeight.w400,
    );
    // "Dilshod Rahimov · 20.11.2026, 11:53" bir qatorga sig'masa — ism va sana ustma-ust, "·" siz
    // (qator oxirida yoki boshida yolg'iz "·" qolmaydi).
    String stacked(String s, TextStyle style) {
      if (!s.contains(UrgentHistorySteps._sep) || !textWidth.isFinite || textWidth <= 0) return s;
      final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final fits = painter.width <= textWidth;
      painter.dispose();
      return fits ? s : s.replaceAll(UrgentHistorySteps._sep, '\n');
    }

    final textFit = fit(r.text, textStyle);
    final text = stacked(r.text, textFit);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: UrgentHistorySteps._box,
            child: Column(
              children: [
                CaseStepNode(index: 0, state: r.state, size: node, ring: r.ring, closed: r.closed, image: r.image),
                if (r.line)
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
          const SizedBox(width: UrgentHistorySteps._gap),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 8, bottom: r.line ? 14 : 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title, style: fit(r.title, titleStyle)),
                  if (text.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(text, semanticsLabel: r.text, style: textFit),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
