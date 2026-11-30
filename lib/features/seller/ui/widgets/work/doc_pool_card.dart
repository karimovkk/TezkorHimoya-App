import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// Navbatdagi (hali hech kim olmagan) hujjat so'rovi — 2026-11-21 (advokat
/// v3 "A") ish kartasi tilida: chapda tepada "Yangi so'rov" va vaqti, o'ngda
/// "Mijoz", ismi va avatar; hujjat nomi, ish turi va so'ralgan hujjat; mijoz
/// ehtiyoji (iqtibos, uzun bo'lsa "Batafsil"); pastda bitta to'liq enli
/// "Ishni olish" va izoh "Birinchi olgan advokat bajaradi". 24 soatdan ko'p
/// kutgan so'rovda bosh ostida ko'k "24 soatdan beri kutmoqda" (2026-11-23,
/// web `LATE_MS`).
///
/// Olish: muvaffaqiyatda — "Siz oldingiz" va hujjat sahifasi ochiladi; boshqa
/// advokat oldi (409) — xabar, karta yashiriladi; ruxsat yo'q (403) — tugma
/// yashiriladi va sababi qisqa xabarda. Mantiq o'zgarmagan.
///
/// Web: `components/portal/DocumentRequestsInbox.tsx` (`PoolCard`).
class DocPoolCard extends ConsumerStatefulWidget {
  const DocPoolCard({super.key, required this.item});

  final DocPoolItem item;

  @override
  ConsumerState<DocPoolCard> createState() => _DocPoolCardState();
}

class _DocPoolCardState extends ConsumerState<DocPoolCard> {
  bool _busy = false;

  Future<void> _claim() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    // Olingan yoki boshqasi olgan kartochka ro'yxatdan darhol olinadi —
    // navigator va xabarlar oldindan olinadi.
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final codes = workErrorCodes(l);
    setState(() => _busy = true);
    try {
      final r = await ref.read(docPoolProvider.notifier).claim(widget.item);
      if (r == null) {
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l.sellerWorkDocClaimedByOther)));
        return;
      }
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.sellerWorkDocClaimedOk)));
      unawaited(router.push(Routes.sellerDocument(r.recordId.isNotEmpty ? r.recordId : widget.item.id)));
    } catch (e) {
      if (mounted) showErrorSnack(context, e, codes: codes);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = widget.item;
    final outcome = ref.watch(docPoolProvider.select((v) => v.value?.outcomes[p.id]));
    final canClaim = p.canClaim && outcome != DocClaimOutcome.denied;
    // Hujjat (shablon) nomi va turi — backend katalogi, ilova yozuvida.
    final title = p.title.isNotEmpty ? serverText(context, p.title) : l.sellerWorkDocTitle;
    final type = serverText(context, p.requestedDocumentType.trim());
    final meta = [
      if (p.flow.isNotEmpty) WorkLabels.flow(l, p.flow),
      if (type.isNotEmpty && type != title) type,
    ].join(workSep);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PoolHead(createdAt: p.createdAt, client: p.clientName),
          if (DocRules.late(p.status, p.createdAt)) ...[const SizedBox(height: 10), const _LateBadge()],
          const SizedBox(height: 12),
          HyphenWrapText(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600)),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 2),
            FitText(meta, style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          ],
          if (p.need.isNotEmpty) ...[
            const SizedBox(height: 12),
            QuoteBlock(p.need, label: l.sellerWorkV3ClientNeed, maxLines: 3),
          ],
          if (canClaim) ...[
            const SizedBox(height: 14),
            WideButton(
              label: l.sellerWorkDocClaim,
              icon: AppIcons.handshake,
              height: 48,
              busy: _busy,
              onPressed: _busy ? null : _claim,
            ),
            const SizedBox(height: 8),
            CaseNote(icon: AppIcons.bolt, text: l.sellerKitDocHint),
          ],
        ],
      ),
    );
  }
}

/// Karta boshi: chapda "Yangi so'rov" va vaqti, o'ngda mijoz (ish kartasi
/// boshidagi "Mijoz" bloki). Joy tor bo'lsa mijoz pastki qatorga tushadi.
class _PoolHead extends StatelessWidget {
  const _PoolHead({required this.createdAt, required this.client});

  final DateTime? createdAt;
  final String client;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final when = formatDateTime(createdAt);
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.sellerWorkV3DocNew, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        if (when.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(when, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ],
    );
    if (client.isEmpty) return Align(alignment: AlignmentDirectional.topStart, child: left);
    final person = CaseSpecialist(name: client, labels: workCaseLabels(l));
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double width(String s, TextStyle? st) {
          final p = TextPainter(
            text: TextSpan(text: s, style: st),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final w = p.width;
          p.dispose();
          return w;
        }

        final leftW = math.max(
          width(l.sellerWorkV3DocNew, theme.textTheme.bodySmall),
          width(when, theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        );
        final personW =
            math.max(
              width(client, theme.textTheme.titleSmall),
              width(l.sellerWorkFactClient, theme.textTheme.bodySmall),
            ) +
            10 +
            CaseSpecialist.avatarSize;
        if (leftW + 12 + personW <= c.maxWidth) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              person,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            left,
            const SizedBox(height: 12),
            CaseSpecialist(name: client, labels: workCaseLabels(l), alignEnd: false),
          ],
        );
      },
    );
  }
}

/// "24 soatdan beri kutmoqda": qum soat va ko'k qalin matn (xato emas —
/// qizil emas).
class _LateBadge extends StatelessWidget {
  const _LateBadge();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(AppIcons.hourglass, size: 16, color: cs.primary),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            AppLocalizations.of(context).aiWorkDocLate,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
