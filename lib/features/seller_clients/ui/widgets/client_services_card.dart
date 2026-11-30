import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// Mijozning shu advokatdagi hamma xizmati (yakunlanganlari ham): xizmat
/// nomi, ostida raqam · holat · sana; bosilsa — buyurtma sahifasi.
/// Bitta oq karta, qatorlar orasida ichkaridan chiziq; qator ≥ 56 pt.
class ClientServicesCard extends StatelessWidget {
  const ClientServicesCard({super.key, required this.orders, required this.onOpen});

  final List<ClientWorkOrder> orders;
  final ValueChanged<ClientWorkOrder> onOpen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, o) in orders.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 0.6, indent: 56, color: cs.outlineVariant),
            _ServiceRow(key: ValueKey('client-service-${o.id}'), order: o, onTap: () => onOpen(o)),
          ],
        ],
      ),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({super.key, required this.order, required this.onTap});

  final ClientWorkOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = order;
    final closed = !o.active;
    final line = ClientLabels.join([
      if (o.workId.isNotEmpty) '#${o.workId}',
      ClientLabels.orderStatus(l, o.status),
      formatDate(o.createdAt),
    ]);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
        child: Row(
          children: [
            TintedGlyph(
              icon: closed ? AppIcons.documentDone : AppIcons.ordersNav,
              size: 26,
              color: closed ? cs.onSurfaceVariant : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    o.serviceTitle.isEmpty ? l.sellerClientsEventOrder : serverText(context, o.serviceTitle),
                    minScale: 0.6,
                    style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  if (line.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FitText(
                      line,
                      minScale: 0.6,
                      style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
