import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import '../doc_request.dart';

/// Ikki qadam: "So'raldi" → "Kutilmoqda" / "Yuborildi" ("Jarayondagi ishlar"
/// kuzatuvining ranglari — [CaseStepPalette]): o'tilgan qadam — to'q doira,
/// hozirgisi — ko'k doira (atrofida nur), yopilgan so'rovda 2-qadam — kulrang
/// "×". Kutilayotgan so'rovda 2-qadam nomi "Kutilmoqda" (hali yuborilmagan —
/// "Yuborildi" deb o'qilmasin), yuborilgach — "Yuborildi" va sanasi; u silliq
/// to'q rangga o'tadi ("Harakatni kamaytirish"da darhol). Sanada kun va oy
/// bo'linmaydi (tor ekranda faqat soat keyingi qatorga o'tadi).
class DocRequestTrack extends StatelessWidget {
  const DocRequestTrack({super.key, required this.request});

  final DocRequest request;

  static const nodeSize = 32.0;
  static const requestImage = 'assets/images/statuses/request.png';
  static const sentImage = 'assets/images/glyphs/upload.png';
  static const _lineHeight = 3.0;

  /// "21 noyabr, 05:35": kun va oy orasida bo'linmas bo'shliq — tor ekranda
  /// sana bir qatorda, soat (kerak bo'lsa) keyingisida.
  static String whenOf(DateTime d, String lang) =>
      '${formatDatePattern(d, 'd MMMM', lang).replaceAll(' ', '\u00A0')}, ${formatDatePattern(d, 'HH:mm', lang)}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = CaseStepPalette.of(context);
    final lang = Localizations.localeOf(context).toString();
    final done = request.fulfilled;
    final closed = request.status == DocRequestStatus.other;
    final duration = motionDurationOf(context, const Duration(milliseconds: 420));
    String when(DateTime? d) => d == null ? '' : whenOf(d, lang);
    final secondState = done ? CaseNodeState.passed : (closed ? CaseNodeState.later : CaseNodeState.current);
    final secondLabel = done ? l.docRequestsStepSent : (closed ? l.docRequestsClosed : l.docRequestsStepWaiting);
    final secondTone = done ? p.ink : (closed ? p.laterText : p.active);
    final status = done ? l.docRequestsStepSent : (closed ? l.docRequestsClosed : l.docRequestsStepWaiting);
    final labelStyle = theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.2);
    final dateStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.25);
    final halo = CaseStepNode.haloOf(nodeSize);

    Widget label(String name, String date, Color tone, CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      children: [
        // Tor ekran va katta matnda ham so'z bo'linmaydi (shrift biroz kichrayadi).
        FitText(
          name,
          textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
          style: labelStyle!.copyWith(color: tone),
        ),
        if (date.isNotEmpty) ...[
          const SizedBox(height: 2),
          FitText(
            date,
            textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
            style: dateStyle!,
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      label: l.docRequestsStatusA11y(status),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: nodeSize + halo * 2,
              child: Row(
                children: [
                  const CaseStepNode(index: 0, state: CaseNodeState.passed, size: nodeSize, image: requestImage),
                  Expanded(
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      height: _lineHeight,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_lineHeight),
                        gradient: LinearGradient(colors: [p.ink, done ? p.ink : (closed ? p.rail : p.active)]),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: CaseStepNode(
                      key: ValueKey(secondState),
                      index: 1,
                      state: secondState,
                      size: nodeSize,
                      closed: closed,
                      image: sentImage,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: label(l.docRequestsStepRequested, when(request.createdAt), p.ink, CrossAxisAlignment.start),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: label(secondLabel, done ? when(request.fulfilledAt) : '', secondTone, CrossAxisAlignment.end),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
