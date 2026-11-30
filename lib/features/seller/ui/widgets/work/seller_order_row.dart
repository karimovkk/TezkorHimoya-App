import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';

/// Buyurtma qatori — oddiy va sodda (2026-11-28, egasi: bosh sahifadagi ish kartalari yoqmadi, Buyurtmalar
/// sahifasi "tak tugi bilan" qaytadan): mijoz avatari, xizmat nomi, ostida "Mijoz · holat" —
/// faol ishda holat "Faol" ro'yxatidagi qator nomi ([sellerCaseLine]; kerakli amal ko'k, muddat o'tgani qizil)
/// va ingichka 4 bo'lakli yo'l chizig'i; yakunlanganda — "Natija topshirildi · sana" (baholangan bo'lsa —
/// yulduz va baho), bekor qilinganda — kulrang. Bosilsa — buyurtma sahifasi (amallar o'sha yerda).
///
/// Guruhda ([first] / [last]) — iOS ro'yxatidagidek bitta oq karta: burchaklar faqat chetlarda, qatorlar orasida
/// ichkaridan ingichka chiziq (ro'yxat dangasa quriladi — har qator o'zini chizadi).
class SellerOrderRow extends StatelessWidget {
  const SellerOrderRow({
    super.key,
    required this.c,
    required this.onTap,
    this.viewer = '',
    this.first = true,
    this.last = true,
  });

  final SellerOrderCase c;
  final VoidCallback onTap;

  /// Ko'ruvchi id (holat matni uchun).
  final String viewer;
  final bool first;
  final bool last;

  static const _radius = 16.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final o = c.order;
    final finished = c.kind == SellerOrderKind.delivered || c.kind == SellerOrderKind.rated;
    final cancelled = c.kind == SellerOrderKind.cancelled;
    final title = o.title.isNotEmpty ? serverText(context, o.title) : l.sellerWorkOrderTitle;

    // Holat: faol — "Faol" qatori nomi; yakunlangan/bekor — nomi va sanasi.
    final String status;
    final Color statusColor;
    if (cancelled || finished) {
      final name = switch (c.kind) {
        SellerOrderKind.rated => l.sellerWorkPhaseRated,
        SellerOrderKind.cancelled => l.sellerWorkPhaseCancelled,
        _ => l.sellerOrdersDeliveredTitle,
      };
      final date = cancelled
          ? (o.createdAt == null ? '' : l.sellerOrdersCreatedAt(formatDate(o.createdAt)))
          : formatDate(o.completedAt);
      status = date.isEmpty ? name : '$name · $date';
      statusColor = cs.onSurfaceVariant;
    } else {
      final line = sellerCaseLine(l, c, viewerId: viewer);
      status = line.title;
      // Ko'k — navbat advokatda (javob, ishni boshlash, ish); boshqani kutish — kulrang; muddat o'tgani — qizil.
      final mine = switch (c.kind) {
        SellerOrderKind.awaiting || SellerOrderKind.start || SellerOrderKind.working => true,
        _ => false,
      };
      statusColor = line.tone == StateBarTone.danger
          ? cs.error
          : (mine && line.tone != StateBarTone.neutral ? cs.primary : cs.onSurfaceVariant);
    }
    final stars = c.kind == SellerOrderKind.rated ? o.ratingValue : 0;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final radius = BorderRadius.vertical(
      top: Radius.circular(first ? _radius : 0),
      bottom: Radius.circular(last ? _radius : 0),
    );

    final body = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
      child: Row(
        children: [
          Opacity(
            opacity: cancelled ? 0.5 : 1,
            child: PersonAvatar(name: o.clientName, size: 40),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LineFitText(
                  title,
                  // Nom 3 qatorgacha o'raladi (shrift hamma qatorda bir xil).
                  maxLines: 3,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cancelled ? cs.onSurfaceVariant : null,
                  ),
                ),
                const SizedBox(height: 2),
                // "Mijoz · holat": uzun so'z (ruscha, katta matn) sig'masa — butun qator biroz kichrayadi.
                LayoutBuilder(
                  builder: (context, box) {
                    final span = TextSpan(
                      style: DefaultTextStyle.of(context).style.merge(muted),
                      children: [
                        if (o.clientName.isNotEmpty) TextSpan(text: '${o.clientName} · '),
                        if (stars > 0) ...[
                          TextSpan(
                            text: '★',
                            style: TextStyle(color: AppColors.rating(cs)),
                          ),
                          TextSpan(text: ' ${stars.toStringAsFixed(stars % 1 == 0 ? 0 : 1)} · '),
                        ],
                        TextSpan(
                          text: status,
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                    final scaler = MediaQuery.textScalerOf(context);
                    final painter = TextPainter(
                      text: span,
                      textDirection: Directionality.of(context),
                      textScaler: scaler,
                    )..layout();
                    final word = painter.minIntrinsicWidth;
                    painter.dispose();
                    final k = word > box.maxWidth && word > 0 ? box.maxWidth / word * 0.98 : 1.0;
                    return Text.rich(span, textScaler: k < 1 ? TextScaler.linear(scaler.scale(1) * k) : null);
                  },
                ),
                if (!finished && !cancelled && c.step > 0) ...[
                  const SizedBox(height: 8),
                  SellerStepLine(step: c.step, color: statusColor == cs.error ? cs.error : cs.primary),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: radius,
        border: dark ? Border.all(color: cs.outlineVariant) : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!first) Divider(height: 1, thickness: 0.6, indent: 68, color: cs.outlineVariant),
            Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: body),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ingichka yo'l chizig'i: 4 bo'lak (Qabul · Boshlash · Bajarish · Topshirish), o'tilganlari rangli.
class SellerStepLine extends StatelessWidget {
  const SellerStepLine({super.key, required this.step, required this.color});

  final int step;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 1; i <= 4; i++) ...[
            if (i > 1) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= step ? color : cs.outlineVariant.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
