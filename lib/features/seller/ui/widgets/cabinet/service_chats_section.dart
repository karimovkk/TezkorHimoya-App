import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart' show sellerChatsLock;

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

/// Xizmat oynasidagi "Shu xizmat bo'yicha chatlar" (2026-11-26, egasi: "xizmat detail ichida chatga o'tish
/// chiqmayapti"): shu xizmatning chat xonasi bor eng yangi 3 ta buyurtmasi — mijoz ismi, ISH raqami va "Chat".
/// Bosilsa oyna yopiladi va chat ochiladi. Xabarlar hisobga yopiq bo'lsa yoki buyurtma yo'q bo'lsa — chizilmaydi.
/// Ma'lumot — "Buyurtmalar" bilan bitta ro'yxat ([sellerOrdersProvider]; yangi so'rov yo'q).
class ServiceChatsSection extends ConsumerWidget {
  const ServiceChatsSection({super.key, required this.serviceId});

  final String serviceId;

  static const shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    if (serviceId.isEmpty || sellerChatsLock(ref.watch(sessionProvider)) != null) return const SizedBox.shrink();
    final items = ref.watch(sellerOrdersProvider).value?.items ?? const <SellerOrder>[];
    final rows = [
      for (final o in items)
        if (o.serviceId == serviceId && o.roomId.isNotEmpty) o,
    ]..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('svc-sheet-chats'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        Text(l.sellerServicesV3Chats, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final o in rows.take(shown))
          InkWell(
            key: ValueKey('svc-sheet-chat-${o.id}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).pop();
              final ctx = rootNavigatorKey.currentContext;
              if (ctx != null && ctx.mounted) openRoute(ctx, Routes.sellerChat(o.roomId));
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(AppIcons.chatText, size: 22, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FitText(
                            o.clientName.isNotEmpty ? o.clientName : l.sellerServicesV3ChatClient,
                            minScale: 0.7,
                            style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (o.workId.isNotEmpty)
                            Text(o.workId, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
