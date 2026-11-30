import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/checklist_item_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/checklist_sees.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Nazorat ro'yxati" kapsulasining ichi: izoh (ish jarayonida — nima
/// qilish kerak; ko'rib chiqishda yoki yakunlanganda — nega o'zgarmaydi),
/// ixcham son ("3 / 5 bajarildi · Majburiy: 2 / 3") va ingichka ko'k chiziq,
/// bandlar — holat belgisi (bajarildi — ko'k, o'tkazildi va kutilmoqda —
/// kulrang), nom, talablar, izoh va dalil fayllari. Ish jarayonida band
/// bosilsa — tahrir oynasi ([showChecklistItemSheet]): holat, izoh yoki
/// sabab, fayl va rasm dalillari (qoidalar o'zgarmagan).
///
/// Yuklanayotganda — skelet, xato bo'lsa — "Qayta urinish".
///
/// Bandda mijoz nimani ko'rishi: "Mijozga: «…»" va dalil yonida "Faqat siz
/// ko'rasiz".
///
/// Web: `components/marketplace/order/OrderChecklist.tsx`.
class SellerChecklistPanel extends ConsumerWidget {
  const SellerChecklistPanel({super.key, required this.view});

  final SellerOrderView view;

  /// Kapsula ostidagi qisqa qiymat ('' — ro'yxat hali yo'q).
  static String summary(AppLocalizations l, OrderChecklist? c) {
    if (c == null) return '';
    final p = c.progress;
    return [
      l.sellerWorkChecklistProgress(p.done.round(), p.total.round()),
      if (p.requiredTotal > 0) l.sellerWorkChecklistProgressRequired(p.requiredDone.round(), p.requiredTotal.round()),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final orderId = view.order.id;
    final value = ref.watch(orderChecklistProvider(orderId));
    if (value.isLoading && !value.hasValue) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Skeleton(height: 6, radius: 6), SizedBox(height: 16), Skeleton(height: 14), SizedBox(height: 12)],
      );
    }
    if (value.hasError && !value.hasValue) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => ref.invalidate(orderChecklistProvider(orderId)),
          icon: const Icon(AppIcons.refresh, size: 18),
          label: Text(l.commonRetry),
        ),
      );
    }
    final c = value.value;
    if (c == null) return const SizedBox.shrink();
    final editable = view.checklistEditable;
    final note = switch (view.phase) {
      MarketPhase.review => l.sellerWorkChecklistPaused,
      MarketPhase.completed || MarketPhase.rated => l.sellerWorkChecklistLocked,
      _ => editable ? l.sellerWorkChecklistLead : '',
    };
    final percent = (c.progress.percent / 100).clamp(0, 1).toDouble();
    void edit(ChecklistItem item) => showChecklistItemSheet(context, order: view.order, item: item, upload: c.upload);
    List<Widget> rows(List<ChecklistItem> items) => [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
        _ItemRow(item: items[i], editable: editable, onTap: editable ? () => edit(items[i]) : null, orderId: orderId),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note.isNotEmpty) ...[
          Text(note, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4)),
          const SizedBox(height: 10),
        ],
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: percent),
          duration: motionDurationOf(context, const Duration(milliseconds: 700)),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: v,
              minHeight: 6,
              color: cs.primary,
              backgroundColor: cs.onSurface.withValues(alpha: 0.08),
            ),
          ),
        ),
        const SizedBox(height: 4),
        ...rows(c.items),
      ],
    );
  }
}

/// Band qatori: holat belgisi, nom va izoh, talablar, sabab yoki izoh,
/// dalillar; tahrirlash mumkin bo'lsa o'ngda "›".
class _ItemRow extends ConsumerWidget {
  const _ItemRow({required this.item, required this.editable, required this.onTap, required this.orderId});

  final ChecklistItem item;
  final bool editable;
  final VoidCallback? onTap;
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final i = item;
    final (IconData icon, Color color) = switch (i.status) {
      ChecklistStatus.done => (AppIcons.successFill, cs.primary),
      ChecklistStatus.skipped => (AppIcons.fastForward, cs.onSurfaceVariant),
      ChecklistStatus.pending => (AppIcons.radioOff, cs.outline),
    };
    // 2026-11-27 (A4): belgilar — kichik teglar (har bandda qalin "Majburiy" qatori sarlavha bilan raqobatlashardi).
    final marks = [
      if (i.status == ChecklistStatus.skipped) WorkLabels.checklistStatus(l, i.status),
      if (i.required) l.sellerWorkChecklistMarkRequired,
      if (i.commentRequired) l.sellerWorkChecklistMarkComment,
      if (i.fileRequired) l.sellerWorkChecklistMarkFile,
      if (i.imageRequired) l.sellerWorkChecklistMarkImage,
    ];
    final files = [...i.files, ...i.images];
    final vis = i.showToClient;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: TintedGlyph(icon: icon, size: 22, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        serverText(context, i.title),
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35),
                      ),
                      // Mijozga boshqa nom bilan ko'rinadi.
                      if (i.clientName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        ChecklistSees(
                          text: l.sellerOrdersSeesClientTitle(serverText(context, i.clientName)),
                          shown: true,
                        ),
                      ],
                      if (i.description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(serverText(context, i.description), style: muted),
                      ],
                      if (marks.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [for (final m in marks) _MarkTag(m)]),
                      ],
                      if (i.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          i.status == ChecklistStatus.skipped
                              ? '${l.sellerWorkCancelReviewReason}: ${i.comment}'
                              : i.comment,
                          style: muted,
                        ),
                        // Ko'z yozuvi faqat istisnoda — mijozdan yashirilganda.
                        if (vis != null && !vis.comment) ...[const SizedBox(height: 2), ChecklistSees.of(l, false)],
                      ],
                      for (final f in files) ...[
                        const SizedBox(height: 8),
                        SellerFileRow(
                          name: f.name,
                          download: () => ref.read(sellerOrderProvider(orderId).notifier).download(f.url),
                        ),
                      ],
                      // Dalillar mijozdan yashirilgan bo'lsa — "Faqat siz ko'rasiz"
                      // (ko'rinadigani yozilmaydi: har qatorda takrorlanib shovqin bo'lardi).
                      if (vis != null &&
                          ((i.files.isNotEmpty && !vis.files) || (i.images.isNotEmpty && !vis.images))) ...[
                        const SizedBox(height: 4),
                        ChecklistSees.of(l, false),
                      ],
                    ],
                  ),
                ),
                if (editable) ...[
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: cs.onSurfaceVariant,
                      semanticLabel: l.commonEdit,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Band belgisi ("Majburiy", "Fayl kerak") — kichik chegarali teg.
class _MarkTag extends StatelessWidget {
  const _MarkTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        child: Text(
          text,
          style: theme.textTheme.labelSmall!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
