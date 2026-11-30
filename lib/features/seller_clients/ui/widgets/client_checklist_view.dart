import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_checklist.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_work_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_check_comment_sheet.dart';

/// Buyurtmaning nazorat ro'yxati mijoz kartasining o'zida (2026-11-24, egasi:
/// "mijoz kartasida o'sha mijozning faol buyurtmasi bo'yicha cheklistlar
/// chiqsin, karta ichidan boshqarsa bo'lsin"):
///
/// - boshida glif, "Nazorat ro'yxati", "3 / 5 bajarildi" va ingichka ko'k
///   chiziq (o'zgarganda silliq to'ladi);
/// - bandlar bitta ro'yxatda (buyurtma sahifasidagi tartibda);
/// - ish jarayonida band bosilsa belgilanadi yoki belgisi olinadi (buyurtma
///   sahifasidagi `PATCH …/checklist/{band}`), darhol ko'rinadi, xato bo'lsa
///   qaytadi; izohi majburiy band — izoh oynasi; fayl yoki rasm kerak, dalil
///   biriktirilgan yoki sabab bilan o'tkazilgan band — buyurtma sahifasi ("›");
/// - ko'rib chiqishda (bekor qilish so'rovi) — o'zgartirib bo'lmaydi, izoh bilan.
///
/// Yuklanayotganda — skelet; xato — "Qayta urinish"; ro'yxat yo'q — hech narsa.
class ClientChecklistView extends ConsumerStatefulWidget {
  const ClientChecklistView({super.key, required this.order, required this.onOpenOrder});

  final ClientWorkOrder order;
  final VoidCallback onOpenOrder;

  /// Belgi doirasi.
  static const tickSize = 26.0;

  @override
  ConsumerState<ClientChecklistView> createState() => _ClientChecklistViewState();
}

class _ClientChecklistViewState extends ConsumerState<ClientChecklistView> {
  /// Saqlanayotgan bandlar.
  final _busy = <String>{};

  ClientChecklistKey get _key => (orderId: widget.order.id, url: widget.order.checklistUrl);

  Future<void> _toggle(ClientCheckItem item) async {
    if (_busy.contains(item.id)) return;
    final next = item.done ? ClientCheckStatus.pending : ClientCheckStatus.done;
    String? comment;
    if (next == ClientCheckStatus.done && item.commentRequired) {
      comment = await showClientCheckCommentSheet(context, item: item);
      if (comment == null || !mounted) return;
    }
    setState(() => _busy.add(item.id));
    try {
      await ref.read(clientChecklistProvider(_key).notifier).setStatus(item, next, comment: comment);
      unawaited(HapticFeedback.selectionClick());
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  /// Band bosilganda: belgilash (yoki izoh oynasi) yoki buyurtma sahifasi
  /// (`opens`); null — bosilmaydi (ish jarayonida emas).
  ({VoidCallback? tap, bool opens}) _actionOf(ClientCheckItem item) {
    if (!widget.order.checklistEditable) return (tap: null, opens: false);
    final commentOnly =
        !item.done &&
        item.commentRequired &&
        !item.needsUpload &&
        !item.hasEvidence &&
        item.status != ClientCheckStatus.skipped;
    if (item.quickToggle || commentOnly) return (tap: () => unawaited(_toggle(item)), opens: false);
    return (tap: widget.onOpenOrder, opens: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final value = ref.watch(clientChecklistProvider(_key));
    if (value.isLoading && !value.hasValue) return const _ChecklistSkeleton();
    if (value.hasError && !value.hasValue) {
      return Row(
        children: [
          Expanded(
            child: Text(
              l.sellerClientsChecklistError,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
            ),
          ),
          const SizedBox(width: 8),
          InlineAction(
            key: ValueKey('client-checklist-retry-${widget.order.id}'),
            label: l.commonRetry,
            icon: AppIcons.refresh,
            chevron: false,
            onPressed: () => ref.invalidate(clientChecklistProvider(_key)),
          ),
        ],
      );
    }
    final c = value.value;
    if (c == null) return const SizedBox.shrink();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return Column(
      key: ValueKey('client-checklist-${widget.order.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Nom va son bir qatorda; sig'masa (tor ekran, katta matn) — son nom ostida.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TintedGlyph(image: 'assets/images/glyphs/checklist.png', size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 2,
                children: [
                  FitText(
                    l.sellerClientsChecklistTitle,
                    minScale: 0.6,
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                  ),
                  FitText(
                    l.sellerClientsChecklistProgress(c.done, c.total),
                    minScale: 0.6,
                    style: muted!.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _ProgressBar(fraction: c.fraction),
        if (widget.order.phase == ClientOrderPhase.review) ...[
          const SizedBox(height: 10),
          Text(l.sellerClientsChecklistPaused, style: muted),
        ],
        const SizedBox(height: 6),
        for (final item in c.items)
          if (_actionOf(item) case (:final tap, :final opens))
            _CheckRow(
              key: ValueKey('client-check-${widget.order.id}-${item.id}'),
              item: item,
              busy: _busy.contains(item.id),
              onTap: tap,
              opensOrder: opens,
            ),
      ],
    );
  }
}

/// Ingichka ko'k chiziq: bajarilish o'zgarganda silliq to'ladi ("Harakatni kamaytirish"da — darhol).
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: fraction.clamp(0.0, 1.0)),
      duration: motionDurationOf(context, const Duration(milliseconds: 420)),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: v,
          minHeight: 6,
          color: cs.primary,
          backgroundColor: cs.onSurface.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}

/// Band qatori: belgi doirasi (bajarildi — ko'k, "✓" chiziladi; kutilmoqda —
/// bo'sh doira; o'tkazilgan — kulrang belgi), nom, talablar, izoh;
/// buyurtma sahifasida bajariladigan bandda — "›". Qator ≥ 52 pt.
class _CheckRow extends StatelessWidget {
  const _CheckRow({super.key, required this.item, required this.busy, required this.onTap, required this.opensOrder});

  final ClientCheckItem item;
  final bool busy;
  final VoidCallback? onTap;

  /// Bosilsa buyurtma sahifasi ochiladi ("›").
  final bool opensOrder;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final i = item;
    final skipped = i.status == ClientCheckStatus.skipped;
    // 2026-11-24 (egasi): "Majburiy", "Izoh kerak", "Fayl kerak" kabi belgilar qo'yilmaydi.
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final hint = onTap == null
        ? null
        : (opensOrder
              ? l.sellerClientsCheckOpenOrder
              : (i.done ? l.sellerClientsCheckUnmark : l.sellerClientsCheckMarkDone));
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        // Katakcha va matn qutining o'rtasida (namunadagidek).
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _Tick(status: i.status, busy: busy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    serverText(context, i.title),
                    minScale: 0.6,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: i.done ? cs.onSurfaceVariant : cs.onSurface,
                      // Bajarilgan vazifa matni o'rtasidan chiziladi.
                      decoration: i.done ? TextDecoration.lineThrough : null,
                      decorationColor: cs.onSurfaceVariant,
                      decorationThickness: 2,
                    ),
                  ),
                  if (i.comment.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FitText(i.comment, minScale: 0.6, style: muted!),
                  ],
                  if (i.needsUpload && !i.done && onTap != null) ...[
                    const SizedBox(height: 2),
                    FitText(l.sellerClientsCheckUploadHint, minScale: 0.6, style: muted!),
                  ],
                ],
              ),
            ),
            if (opensOrder && onTap != null) ...[
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
    return Semantics(
      checked: skipped ? null : i.done,
      button: onTap != null,
      hint: hint,
      // Har band o'z qutisida; bajarilgani — och ko'k fon.
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: i.done ? cs.primary.withValues(alpha: 0.07) : cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: i.done ? cs.primary.withValues(alpha: 0.18) : cs.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: busy ? null : onTap,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2), child: content),
          ),
        ),
      ),
    );
  }
}

/// Belgi doirasi: bajarildi — ko'k doira, "✓" kattalashib chiqadi; kutilmoqda —
/// kulrang chegarali bo'sh doira; o'tkazilgan — kulrang "⏩"; saqlanmoqda — aylana.
class _Tick extends StatelessWidget {
  const _Tick({required this.status, required this.busy});

  final ClientCheckStatus status;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const size = ClientChecklistView.tickSize;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    if (busy) {
      return SizedBox.square(
        dimension: size,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: CircularProgressIndicator(strokeWidth: 2.2, color: cs.primary),
        ),
      );
    }
    if (status == ClientCheckStatus.skipped) {
      return SizedBox.square(
        dimension: size,
        child: Icon(AppIcons.fastForward, size: 20, color: cs.onSurfaceVariant),
      );
    }
    final done = status == ClientCheckStatus.done;
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        // Katakcha (2026-11-24, egasi: "checkbox — bosganda galochka").
        borderRadius: BorderRadius.circular(7),
        color: done ? cs.primary : cs.surface.withValues(alpha: 0),
        border: Border.all(color: done ? cs.primary : cs.outline, width: 2),
      ),
      child: AnimatedScale(
        scale: done ? 1 : 0,
        duration: duration,
        curve: Curves.easeOutBack,
        child: Icon(AppIcons.check, size: 16, color: cs.onPrimary),
      ),
    );
  }
}

class _ChecklistSkeleton extends StatelessWidget {
  const _ChecklistSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Skeleton(width: 160, height: 14),
      SizedBox(height: 12),
      Skeleton(height: 6, radius: 3),
      SizedBox(height: 16),
      Row(
        children: [
          Skeleton(width: 26, height: 26, radius: 13),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 14)),
        ],
      ),
      SizedBox(height: 14),
      Row(
        children: [
          Skeleton(width: 26, height: 26, radius: 13),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 14)),
        ],
      ),
    ],
  );
}
