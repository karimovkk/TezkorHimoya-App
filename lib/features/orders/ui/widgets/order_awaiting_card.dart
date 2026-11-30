import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

/// Mutaxassis javobi kutilmoqda (ish kartasining pastki joyi, 2026-11-20):
/// holat qatori — qum soat, "Mutaxassis javobi kutilmoqda", "Qabul qilgach,
/// chat ochiladi" va o'ngda qolgan vaqt (`24:12`, har soniyada; muddat
/// `acceptance_deadline_at` dan — backend). Muddat tugasa — "operator davom
/// ettiradi" (buyurtma qayta o'qiladi — ish kartasi sanog'i).
///
/// Buyurtma boshqa mutaxassisga topshirilgan bo'lsa — mijoz uchun uch qisqa
/// qator (buyurtma o'zgarmaydi, avvalgi chat ko'rsatilmaydi, yangi chat).
class OrderAwaitingCard extends StatelessWidget {
  const OrderAwaitingCard({super.key, required this.c, required this.now});

  final OrderCase c;

  /// Joriy vaqt (UTC) — ish kartasi sanog'idan.
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final state = orderStateLine(l, c, now);
    final replacing = orderReplacing(o);
    final server = serverText(context, o.clientMessage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StateBar(icon: state.icon, title: state.title, text: state.text, time: orderStateTime(l, c, now)),
        if (replacing) ...[
          const SizedBox(height: 6),
          if (server.isNotEmpty) _Line(icon: AppIcons.support, text: server),
          _Line(icon: AppIcons.shieldCheck, text: l.ordersReplacementKept),
          _Line(icon: AppIcons.lock, text: l.ordersReplacementPrivacy),
          _Line(icon: AppIcons.chat, text: l.ordersReplacementChatLater),
        ],
      ],
    );
  }
}

/// Belgi va matn qatori (fonsiz bir rangli belgi).
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: icon, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
