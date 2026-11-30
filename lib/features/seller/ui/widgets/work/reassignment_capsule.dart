import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/reassignment_entry.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';

/// "Qayta biriktirish tarixi" kapsulasi: buyurtmadagi har bir mutaxassis
/// almashtirish — qachon, kim qaror qildi (operator yoki call-markaz),
/// mijoz ko'radigan sabab, avvalgi va yangi mutaxassis, holat (qabul — ko'k,
/// rad/muddati o'tgan/bekor — qizil, kutilmoqda — kulrang) va yangi
/// mutaxassisning javob muddati yoki qabul qilingan vaqt. Eng yangisi
/// birinchi. Tarix bo'lmasa — chizilmaydi (oralig'i [gap] — o'zida).
///
/// Web: `components/marketplace/order/ReassignmentHistory.tsx`.
class ReassignmentSection extends StatelessWidget {
  const ReassignmentSection({super.key, required this.order, this.gap = 10});

  final SellerOrder order;
  final double gap;

  static const _accepted = {'accepted', 'completed'};
  static const _bad = {'declined', 'rejected', 'expired', 'cancelled', 'canceled'};
  static const _waiting = {'waiting_seller_response', 'pending', 'started', 'sent_to_seller'};

  static String statusOf(AppLocalizations l, String s) {
    if (_accepted.contains(s)) return l.sellerOrdersReassignAccepted;
    if (_waiting.contains(s)) return l.sellerOrdersReassignWaiting;
    return switch (s) {
      'declined' || 'rejected' => l.sellerOrdersReassignDeclined,
      'expired' => l.sellerOrdersReassignExpired,
      'cancelled' || 'canceled' => l.sellerOrdersReassignCancelled,
      _ => l.sellerOrdersReassignOther,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = order.reassignments;
    if (rows.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: InfoCapsule(
        icon: AppIcons.people,
        title: l.sellerOrdersReassignTitle,
        summary: l.sellerOrdersReassignCount(rows.length),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
              _Row(entry: rows[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final ReassignmentEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final r = entry;
    final status = ReassignmentSection.statusOf(l, r.status);
    final statusColor = ReassignmentSection._accepted.contains(r.status)
        ? blue
        : (ReassignmentSection._bad.contains(r.status) ? cs.error : cs.onSurfaceVariant);
    final waiting = !ReassignmentSection._accepted.contains(r.status) && !ReassignmentSection._bad.contains(r.status);
    final when = r.acceptedAt != null
        ? l.sellerOrdersReassignAcceptedAt(formatDateTime(r.acceptedAt))
        : (r.deadlineAt != null && waiting ? l.sellerOrdersReassignDeadline(formatDateTime(r.deadlineAt)) : '');
    final who = r.operator.isNotEmpty ? personName(r.operator) : l.sellerOrdersReassignCallCenter;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final people = [
      if (r.previousSeller.isNotEmpty) l.sellerOrdersReassignFrom(personName(r.previousSeller)),
      if (r.newSeller.isNotEmpty) l.sellerOrdersReassignTo(personName(r.newSeller)),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: TintedGlyph(icon: AppIcons.sync, size: 20, color: blue),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.reassignedAt != null) Text(formatDateTime(r.reassignedAt), style: muted),
                FitText(
                  l.sellerOrdersReassignBy(who),
                  style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.35),
                ),
                if (r.reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  // Mijoz ko'radigan sabab — backend matni.
                  FitText(
                    l.sellerOrdersReassignReason(serverText(context, r.reason)),
                    style: theme.textTheme.bodyMedium!,
                  ),
                ],
                for (final p in people) ...[const SizedBox(height: 2), FitText(p, style: muted!)],
                const SizedBox(height: 4),
                FitText(
                  // Qabul qilingan vaqt holatni o'zi aytadi ("Qabul qilindi: …").
                  r.acceptedAt != null ? when : [status, if (when.isNotEmpty) when].join(' · '),
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
