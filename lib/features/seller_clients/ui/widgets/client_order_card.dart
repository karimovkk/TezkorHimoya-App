import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_checklist_view.dart';

/// Mijozning faol buyurtmasi (mijoz kartasida): ish raqami (nusxalanadi),
/// xizmat nomi, holat qatori va — ish boshlangan bo'lsa — nazorat
/// ro'yxati shu kartaning o'zida ([ClientChecklistView]); pastda kvadrat
/// chat tugmasi (chat ochiq bo'lsa) va keng "Buyurtmani ochish".
/// Hech narsa "…" bilan kesilmaydi.
class ClientOrderCard extends StatelessWidget {
  const ClientOrderCard({super.key, required this.order, required this.onOpenOrder, this.onOpenChat});

  final ClientWorkOrder order;
  final VoidCallback onOpenOrder;

  /// null — chat tugmasi yo'q.
  final VoidCallback? onOpenChat;

  /// Holat qatori: belgi va matn.
  static (IconData, String) stateOf(AppLocalizations l, ClientWorkOrder o) => switch (o.phase) {
    ClientOrderPhase.pending when o.awaitingSeller => (AppIcons.hourglass, l.sellerClientsStateAnswer),
    ClientOrderPhase.pending => (AppIcons.hourglass, l.sellerClientsStatePreparing),
    ClientOrderPhase.ready => (AppIcons.rocket, l.sellerClientsStateStart),
    ClientOrderPhase.inProgress when o.workPaused => (AppIcons.pauseCircle, l.sellerClientsStatePaused),
    ClientOrderPhase.inProgress => (AppIcons.experience, l.sellerClientsStateWork),
    ClientOrderPhase.review => (AppIcons.pauseCircle, l.sellerClientsStateReview),
    _ => (AppIcons.completed, l.sellerClientsStateWork),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = order;
    final (icon, state) = stateOf(l, o);
    final title = o.serviceTitle.isEmpty ? l.sellerClientsEventOrder : serverText(context, o.serviceTitle);
    final chat = onOpenChat;
    final actions = _OrderActions(
      orderId: o.id,
      openLabel: l.sellerClientsOrderOpen,
      chatLabel: l.sellerClientsOrderChat,
      onOpen: onOpenOrder,
      onChat: chat,
    );
    final workId = o.workId.startsWith('#') ? o.workId : '#${o.workId}';
    final labelStyle = theme.textTheme.labelMedium!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    final idStyle = theme.textTheme.labelLarge!.copyWith(color: cs.primary, fontWeight: FontWeight.w700);
    // 2026-11-24 (egasi namunasi `image copy 66.png`): bosh — "ISH ⧉ [#raqam]", nom,
    // holat; nazorat ro'yxati — alohida kartada, har band o'z qutisida; pastda chat va "Buyurtmani ochish".
    final head = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (o.workId.isNotEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                Clipboard.setData(ClipboardData(text: o.workId));
                showSnack(context, l.commonCopied);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                // Raqam yonida sig'masa (tor ekran, katta matn) — "ISH ⧉" ostida; so'z bo'linmaydi.
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.sellerClientsCaseLabel, style: labelStyle),
                        const SizedBox(width: 4),
                        Icon(AppIcons.copy, size: 15, color: cs.onSurfaceVariant),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(workId, style: idStyle, maxLines: 1, softWrap: false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 12),
          StateBar(
            icon: icon,
            title: state,
            text: o.createdAt == null ? '' : l.sellerClientsOrderedOn(formatDate(o.createdAt)),
          ),
          if (!o.hasChecklist) ...[const SizedBox(height: 16), actions],
        ],
      ),
    );
    if (!o.hasChecklist) return head;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClientChecklistView(order: o, onOpenOrder: onOpenOrder),
              const SizedBox(height: 16),
              actions,
            ],
          ),
        ),
      ],
    );
  }
}

/// Kartaning pastki amallari: kvadrat chat tugmasi va keng "Buyurtmani
/// ochish". Nom kvadrat yonida so'z bo'linmay sig'masa (tor ekran, katta
/// matn) — ikkalasi to'liq enli, ustma-ust (chat — nomi bilan): yolg'iz
/// kvadrat qolmaydi, nom "…" bilan kesilmaydi.
class _OrderActions extends StatelessWidget {
  const _OrderActions({
    required this.orderId,
    required this.openLabel,
    required this.chatLabel,
    required this.onOpen,
    required this.onChat,
  });

  final String orderId;
  final String openLabel;
  final String chatLabel;
  final VoidCallback onOpen;
  final VoidCallback? onChat;

  static const _gap = 10.0;

  /// [WideButton] ichki chetlari (20 + 20) va zaxira.
  static const _pad = 44.0;

  @override
  Widget build(BuildContext context) {
    final open = WideButton(
      key: ValueKey('client-order-open-$orderId'),
      label: openLabel,
      icon: AppIcons.ordersNav,
      kind: WideButtonKind.primary,
      onPressed: onOpen,
    );
    final chat = onChat;
    if (chat == null) return open;
    final theme = Theme.of(context);
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
        theme.textTheme.labelLarge ??
        const TextStyle(fontSize: 16);
    return LayoutBuilder(
      builder: (context, c) {
        final painter = TextPainter(
          text: TextSpan(text: openLabel, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final word = painter.minIntrinsicWidth;
        painter.dispose();
        final beside = c.maxWidth - _SquareAction.size - _gap - _pad;
        if (word <= beside) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SquareAction(
                key: ValueKey('client-order-chat-$orderId'),
                icon: AppIcons.chat,
                label: chatLabel,
                onPressed: chat,
              ),
              const SizedBox(width: _gap),
              Expanded(child: open),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            open,
            const SizedBox(height: 8),
            WideButton(
              key: ValueKey('client-order-chat-$orderId'),
              label: chatLabel,
              icon: AppIcons.chat,
              kind: WideButtonKind.secondary,
              onPressed: chat,
            ),
          ],
        );
      },
    );
  }
}

/// Kvadrat ikkinchi darajali amal (52 × 52, chegarali; hujjat ko'ruvchisi
/// pastki panelidagidek): belgi, ekran o'quvchiga va bosib turganda — nomi.
class _SquareAction extends StatelessWidget {
  const _SquareAction({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  static const size = 52.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: Ink(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Icon(icon, size: 22, color: cs.primary),
            ),
          ),
        ),
      ),
    );
  }
}
