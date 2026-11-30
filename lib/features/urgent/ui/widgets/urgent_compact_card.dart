import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_ticks.dart';

/// Yakunlangan, bekor qilingan yoki muddati o'tgan so'rov — "Mening
/// so'rovlarim"dagi ixcham karta (2026-11-20 qayta dizayni; Buyurtmalardagi
/// tasdiqlangan ixcham karta bilan bir oila):
///
/// - chapda "Natija" doirasi: yakunlangan — to'q, ichida oq "✓" hujjat;
///   bekor qilingan — kulrang "×", muddati o'tgan — kulrang soat (so'rov
///   sahifasi boshidagi belgi bilan bir xil); baholash oynasi ochiq bo'lsa —
///   ko'k doira va kamayuvchi halqa ([UrgentCaseCard.ringAt]);
/// - xizmat nomi ("…" yo'q, chiziqchali uzun so'z chiziqchadan bo'linadi),
///   LGT raqami, holat va sana ("Yakunlandi · 20.11.2026"; baholangan
///   bo'lsa — oltin yulduz va baho);
/// - baholash oynasi ochiq bo'lsa ([canRate] — yozuvning mijozi) — to'liq ko'k
///   "Baholash · 11:23 qoldi" (har soniyada yangilanadi, karta ko'rinmasa —
///   to'xtaydi; muddat noma'lum bo'lsa — "Ishni baholang"). Oyna yopilgach
///   tugma o'zi yo'qoladi.
///
/// Karta bosilsa — [onTap] (so'rov sahifasi); "Baholash" — [onRate], berilmasa
/// [onTap] (baholash kartasi so'rov sahifasida).
class UrgentCompactCard extends StatefulWidget {
  const UrgentCompactCard({super.key, required this.request, this.onTap, this.onRate, this.canRate = true});

  final UrgentRequest request;
  final VoidCallback? onTap;
  final VoidCallback? onRate;

  /// Baholash shu foydalanuvchiga tegishli (yozuvning mijozi): false — tugma yo'q.
  final bool canRate;

  /// Chapdagi holat doirasi (Buyurtmalardagi ixcham karta bilan bir xil).
  static const nodeSize = 38.0;

  /// Holat va sana orasida: nuqta oldingi so'zga bo'linmas bo'shliq bilan
  /// yopishadi — qator nuqta bilan boshlanmaydi ("Yakunlandi ·" / "20.11.2026").
  static const _sep = '\u00A0· ';

  /// "Baholash" tugmasi ko'rinadimi: [canRate] va baholash oynasi ochiq
  /// ([UrgentCaseCard.rateOpenAt]).
  static bool rateOpenAt(UrgentRequest r, DateTime now, {bool canRate = true}) =>
      canRate && UrgentCaseCard.rateOpenAt(r, now);

  /// So'rov yopilgan vaqt: yakunlangan — `completed_at`, bekor qilingan —
  /// `cancelled_at`; bo'lmasa holat tarixidagi shu holatga o'tish, u ham
  /// bo'lmasa — `updated_at` (null — sana ko'rsatilmaydi).
  static DateTime? closedAt(UrgentRequest r) {
    final own = switch (r.status) {
      'completed' => r.completedAt,
      'cancelled' => r.cancelledAt,
      _ => null,
    };
    if (own != null) return own;
    for (final c in r.statusHistory.reversed) {
      if (c.to == r.status && c.at != null) return c.at;
    }
    return r.updatedAt;
  }

  @override
  State<UrgentCompactCard> createState() => _UrgentCompactCardState();
}

class _UrgentCompactCardState extends State<UrgentCompactCard> with UrgentTicks {
  /// Sanoq kerak: oyna ochiq va muddati ma'lum (oyna yopilgach — oxirgi marta
  /// quriladi: tugma yo'qoladi).
  @override
  bool get ticking {
    final r = widget.request;
    return r.rating.deadlineAt != null &&
        UrgentCompactCard.rateOpenAt(r, UrgentCaseCard.now(), canRate: widget.canRate);
  }

  @override
  void didUpdateWidget(UrgentCompactCard old) {
    super.didUpdateWidget(old);
    syncTicks();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = widget.request;
    final now = UrgentCaseCard.now();
    final rate = UrgentCompactCard.rateOpenAt(r, now, canRate: widget.canRate);
    final done = r.status == 'completed';
    final expired = r.status == 'expired';
    final stars = done && r.rating.submitted ? r.rating.value : 0;
    final state = switch (r.status) {
      'completed' => stars > 0 ? l.urgentListRated : l.urgentListDone,
      'expired' => l.urgentListExpired,
      _ => l.urgentListCancelled,
    };
    final date = formatDate(UrgentCompactCard.closedAt(r));
    final stateStyle = theme.textTheme.bodySmall?.copyWith(
      color: done ? cs.onSurface : cs.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final deadline = r.rating.deadlineAt;
    return AppCard(
      onTap: widget.onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CaseStepNode(
                index: CaseStepTrack.steps - 1,
                // Muddati o'tgan — kulrang soat; bekor qilingan — kulrang "×".
                image: expired ? UrgentGlyphs.expired : UrgentGlyphs.stepDone,
                size: UrgentCompactCard.nodeSize,
                closed: !done && !expired,
                state: rate ? CaseNodeState.current : (expired ? CaseNodeState.later : CaseNodeState.passed),
                ring: rate ? UrgentCaseCard.ringAt(r, now) : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HyphenWrapText(
                        UrgentLabels.kind(l, r.serviceKind, r.serviceTitle),
                        style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (r.workId.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        // 21 belgili LGT raqami bo'linmaydi: juda tor joyda biroz kichrayadi.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('#${r.workId}', style: muted, maxLines: 1, softWrap: false),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (stars > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                                const SizedBox(width: 3),
                                Text('$stars', style: stateStyle),
                              ],
                            ),
                          Text(date.isEmpty ? state : '$state${UrgentCompactCard._sep}$date', style: stateStyle),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (rate) ...[
            const SizedBox(height: 12),
            // Navbat mijozda (baholash oynasi) — to'liq ko'k. Chap chet ish kartasidagi
            // tugmalar bilan bir chiziqda (ichki joy 12 pt — doira halqasi uchun).
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4),
              child: WideButton(
                label: deadline == null
                    ? l.urgentRateTitle
                    : l.urgentListRate(formatCountdown(UrgentCaseCard.rateLeftAt(r, now).inSeconds)),
                icon: AppIcons.star,
                height: 46,
                onPressed: widget.onRate ?? widget.onTap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
