import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

/// Tepada turadigan kichik xabar kartasi (2026-11-21): faol qo'ng'iroq
/// paytida yangi buyurtma (ovozsiz — oyna qo'ng'iroqni to'smasin), Tezkor
/// so'rov biriktirilganda va navbatga hujjat so'rovi tushganda.
///
/// Oq karta, fonsiz bir rangli glif, sarlavha (javob muddati bo'lsa —
/// yonida "· mm:ss", sig'masa — ostida; 5 daqiqadan kam qolganda qizil), ostida qisqa matn
/// (xizmat nomi); butun karta bosiladi ([onTap] — oyna yoki sahifa), "×" —
/// yopish. Hech narsa "…" bilan kesilmaydi: tor ekranda va katta matnda
/// qatorlar o'raladi. Ekran o'quvchi bir butun qilib o'qiydi.
class NewOrderBanner extends StatelessWidget {
  const NewOrderBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    required this.onClose,
    this.text = '',
    this.until,
    this.actionLabel = '',
  });

  final IconData icon;
  final String title;

  /// Ikkinchi qator ('' — yo'q).
  final String text;

  /// Javob muddati (sarlavha yonida sanoq); null — sanoqsiz.
  final DateTime? until;

  /// Ekran o'quvchi uchun bosish izohi ("Ko'rish", "Ochish").
  final String actionLabel;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final titleStyle = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface);
    // Sarlavha va sanoq: bir qatorga sig'sa — "Yangi buyurtma · 29:40"; sig'masa
    // sanoq keyingi qatorda, "·" siz — qator "· 29:40" bilan boshlanmaydi va so'z
    // bo'linmaydi (tor ekran, katta matn).
    Widget heading(BuildContext context, Duration? left) {
      if (left == null) return Text(title, style: titleStyle);
      final time = TextSpan(
        text: answerClock(left),
        style: TextStyle(color: CaseCountdown.colorOf(context), fontFeatures: const [FontFeature.tabularFigures()]),
      );
      return LayoutBuilder(
        builder: (context, c) {
          final line = TextSpan(text: '$title · ', style: titleStyle, children: [time]);
          final painter = TextPainter(
            text: line,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout(maxWidth: c.maxWidth);
          final fits = !painter.didExceedMaxLines;
          painter.dispose();
          if (fits) return Text.rich(line);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: titleStyle),
              Text.rich(TextSpan(style: titleStyle, children: [time])),
            ],
          );
        },
      );
    }

    final due = until;
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.15;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: dark ? Border.all(color: cs.outlineVariant) : null,
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withValues(alpha: dark ? 0.4 : 0.14),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  onTapHint: actionLabel.isEmpty ? null : actionLabel,
                  child: InkWell(
                    onTap: onTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
                        child: Row(
                          children: [
                            IconTile(icon: icon, size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (due == null)
                                    heading(context, null)
                                  else
                                    CaseCountdown(
                                      until: due,
                                      warnBelow: CaseCountdown.lawyerWarn,
                                      skipPastExpiry: true,
                                      builder: heading,
                                    ),
                                  if (text.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(text, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                                  ],
                                ],
                              ),
                            ),
                            // Katta matnda "›" yo'q — matnga joy (butun karta baribir bosiladi).
                            if (!large) ...[
                              const SizedBox(width: 4),
                              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Tooltip'siz: banner navigator ustida turadi (Overlay yo'q).
              Semantics(
                button: true,
                label: l.commonClose,
                excludeSemantics: true,
                child: IconButton(
                  onPressed: onClose,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
