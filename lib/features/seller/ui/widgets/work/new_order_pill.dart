import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

/// Qo'ng'iroq paytidagi yangi buyurtma bannerining yig'ilgan ko'rinishi
/// (2026-11-21): banner [NewOrderPill.collapseAfter] dan keyin chap yuqoridagi
/// kichik kapsulaga aylanadi — qo'ng'iroq sarlavhasini, "yozib olinmoqda"
/// belgisini va boshqaruvni yopmaydi, lekin buyurtma esdan chiqmaydi.
///
/// Oq kapsula: fonsiz bir rangli belgi va javob muddati ("29:40" — ko'k,
/// 5 daqiqadan kam qolganda qizil; muddatsiz yoki katta matnda — faqat
/// belgi, sanoq ekran o'quvchida). Bosilsa —
/// [onTap] (oyna). Bosish maydoni ≥ 48 pt; ekran o'quvchiga "Yangi buyurtma ·
/// 29:40" va [actionLabel].
class NewOrderPill extends StatelessWidget {
  const NewOrderPill({super.key, required this.label, required this.onTap, this.until, this.actionLabel = ''});

  /// Banner shuncha ko'rinib turgach yig'iladi.
  static const collapseAfter = Duration(seconds: 8);

  /// Kapsula tepasi — xavfsiz hudud (va «Qo'ng'iroqqa qaytish» kapsulasi)
  /// ostidan shuncha pastda: sahifa sarlavhasi (AppBar, 56) va video
  /// qo'ng'iroqning tepa qatori ("Kichraytirish" — 6 + 48) ostida. Kapsula
  /// butun qo'ng'iroq davomida turishi mumkin — "orqaga", yon menyu va
  /// "Kichraytirish" tugmalarini yopmasin (audio qo'ng'iroqda bu joy bo'sh).
  static const topOffset = 62.0;

  /// Kapsuladagi sanoq shundan katta bo'lmaydi (tizim matni ×2 bo'lsa ham).
  static const maxTextScale = 1.3;

  /// Ekran o'quvchi uchun nom ("Yangi buyurtma").
  final String label;

  /// Javob muddati; null — sanoqsiz.
  final DateTime? until;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final due = until;
    final shape = StadiumBorder(side: dark ? BorderSide(color: cs.outlineVariant) : BorderSide.none);
    // Katta matnda faqat belgi (sanoq ekran o'quvchida va oynada) — qo'ng'iroq
    // sarlavhasi kattalashganda ham uning ustiga chiqmasin.
    final iconOnly = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.15;
    Widget body(String time, Color tone) => Semantics(
      container: true,
      button: true,
      label: time.isEmpty ? label : '$label · $time',
      onTapHint: actionLabel.isEmpty ? null : actionLabel,
      excludeSemantics: true,
      // Bosish maydoni ≥ 48 pt (kapsula atrofidagi joy ham bosiladi).
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: shape,
                shadows: [
                  BoxShadow(
                    color: cs.shadow.withValues(alpha: dark ? 0.4 : 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: dark ? cs.surfaceContainerHigh : cs.surface,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 8, time.isEmpty || iconOnly ? 10 : 12, 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.inbox, size: 20, color: cs.primary),
                        if (time.isNotEmpty && !iconOnly) ...[
                          const SizedBox(width: 6),
                          Text(
                            time,
                            maxLines: 1,
                            softWrap: false,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tone,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Kapsula ixcham qoladi: katta matnda ham ×1,3 dan oshmaydi (qo'ng'iroq
    // sarlavhasini yopmasin); to'liq matn — ekran o'quvchida va oynada.
    final pill = due == null
        ? body('', cs.primary)
        : CaseCountdown(
            until: due,
            warnBelow: CaseCountdown.lawyerWarn,
            skipPastExpiry: true,
            builder: (context, left) => body(answerClock(left), CaseCountdown.colorOf(context)),
          );
    return MediaQuery.withClampedTextScaling(maxScaleFactor: maxTextScale, child: pill);
  }
}
