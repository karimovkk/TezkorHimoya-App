import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rules_gate_controller.dart';

/// "Xizmatlarim" tepasidagi bitta qator (web `RulesBanner`): qabul
/// qilinmagan qoidalar bo'lsa — "N ta qoida qabul qilinmagan · Qabul
/// qilmaguningizcha xizmatni yoqib bo'lmaydi" va "Ko'rib chiqish" ([onReview]
/// — qoidalar oynasi). Darvoza holatini yuklab bo'lmasa — ixcham izoh va
/// "Qayta urinish". Qoidalar yo'q, hammasi qabul qilingan, yuklanmoqda yoki
/// hisob uchun yopiq (401/403) — hech narsa chizilmaydi.
///
/// Rang — bitta ko'k (holat qatori), sariq yo'q. Paydo bo'lish/yo'qolish —
/// silliq ("Harakatni kamaytirish"da darhol).
class RulesGateRow extends ConsumerWidget {
  const RulesGateRow({super.key, required this.onReview, this.padding = EdgeInsets.zero});

  final VoidCallback onReview;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final gate = ref.watch(rulesGateProvider);
    final error = gate.error;
    final denied = error is ApiError && (error.isUnauthorized || error.isForbidden);
    Widget? card;
    if (gate.hasValue && gate.value!.closed) {
      final n = gate.value!.pending.length;
      // 2026-11-27 (B5): bitta tekis karta — belgi, sarlavha, izoh va ko'k "Ko'rib chiqish ›" (avval oq karta
      // ichida och quti va yana och tugma — uch qavat).
      final theme = Theme.of(context);
      final cs = theme.colorScheme;
      final blue = theme.brightness == Brightness.dark ? cs.onPrimaryContainer : cs.primary;
      // 2026-11-28 (egasi: "oddiy, kichik"): bitta qator — belgi, "N ta qoida qabul qilinmagan" va ostida kichik
      // izoh, o'ngda ko'k "Ko'rib chiqish ›" (butun qator bosiladi).
      final link = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                l.sellerServicesCfgGateAction,
                style: theme.textTheme.labelLarge!.copyWith(color: blue, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(AppIcons.chevronRight, size: 16, color: blue),
          ],
        ),
      );
      final texts = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.sellerServicesCfgGateTitle(n),
            style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 1),
          Text(
            l.sellerServicesCfgGateText,
            style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
          ),
        ],
      );
      card = AppCard(
        key: const ValueKey('rules-gate'),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
        onTap: onReview,
        // 2026-11-28 (egasi: "oddiy, kichik"): bitta qator — belgi, sarlavha va kichik izoh, o'ngda ko'k
        // "Ko'rib chiqish ›"; joy kam bo'lsa (tor ekran, katta matn) havola matn ostida.
        child: LayoutBuilder(
          builder: (context, c) {
            final painter = TextPainter(
              text: TextSpan(
                text: l.sellerServicesCfgGateAction,
                style: DefaultTextStyle.of(context).style.merge(theme.textTheme.labelLarge),
              ),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final linkWidth = painter.width + 20;
            // Matnlarning eng uzun so'zi ham yonma-yon joyga sig'sin (so'z bo'linmasin).
            var word = 0.0;
            for (final (text, style) in [
              (l.sellerServicesCfgGateTitle(n), theme.textTheme.titleSmall),
              (l.sellerServicesCfgGateText, theme.textTheme.bodySmall),
            ]) {
              painter
                ..text = TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style))
                ..layout();
              if (painter.minIntrinsicWidth > word) word = painter.minIntrinsicWidth;
            }
            painter.dispose();
            final room = c.maxWidth - 36 - 8 - linkWidth;
            final side = room >= 170 && room >= word + 2;
            return Row(
              crossAxisAlignment: side ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: side ? 0 : 2),
                  child: TintedGlyph(icon: AppIcons.policy, size: 24, color: blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: side ? texts : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [texts, link]),
                ),
                if (side) ...[const SizedBox(width: 8), link],
              ],
            );
          },
        ),
      );
    } else if (!gate.hasValue && error != null && !denied && !gate.isLoading) {
      card = AppCard(
        key: const ValueKey('rules-gate-error'),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StateBar(icon: AppIcons.policy, title: '', text: l.sellerServicesCfgGateError, tone: StateBarTone.neutral),
            const SizedBox(height: 10),
            InlineAction(
              label: l.commonRetry,
              icon: AppIcons.refresh,
              chevron: false,
              expand: true,
              onPressed: () => ref.read(rulesGateProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }
    return MotionSize(
      duration: const Duration(milliseconds: 240),
      child: card == null ? const SizedBox(width: double.infinity) : Padding(padding: padding, child: card),
    );
  }
}
