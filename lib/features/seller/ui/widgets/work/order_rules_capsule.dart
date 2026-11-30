import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rule_text.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/service_runtime_controller.dart';

/// "Ijrochi qoidalari" kapsulasi: buyurtma davomida advokat ishlaydigan
/// qoidalar (xizmatni yoqishda qabul qilganlari; `audience = executor`,
/// mijoz qoidalari emas) — nom, matn (HTML tozalanadi, backend matni ilova
/// yozuvida), qabul qilingan sana. To'rttadan ko'p bo'lsa — qolgani "Yana
/// N ta qoidani ko'rsatish" bilan ochiladi. Qoida yo'q yoki sozlama
/// o'qilmasa — chizilmaydi (oralig'i [gap] — o'zida).
///
/// Web: `components/marketplace/order/OrderRules.tsx`, `runtime/RuleList.tsx`.
class OrderRulesSection extends ConsumerWidget {
  const OrderRulesSection({super.key, required this.orderId, this.gap = 10});

  final String orderId;
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rules = ref.watch(orderRuntimeProvider(orderId)).value?.executorRules ?? const <RuntimeRule>[];
    if (rules.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: InfoCapsule(
        icon: AppIcons.policy,
        title: l.sellerOrdersRulesTitle,
        summary: l.sellerOrdersRulesCount(rules.length),
        child: OrderRulesList(rules: rules),
      ),
    );
  }
}

/// Qoidalar ro'yxati (kapsula ichida).
class OrderRulesList extends StatefulWidget {
  const OrderRulesList({super.key, required this.rules});

  final List<RuntimeRule> rules;

  /// Birdaniga ko'rinadigan qoidalar soni (web `limit={4}`).
  static const limit = 4;

  @override
  State<OrderRulesList> createState() => _OrderRulesListState();
}

class _OrderRulesListState extends State<OrderRulesList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final rules = widget.rules;
    final extra = rules.length - OrderRulesList.limit;
    final shown = _all || extra <= 0 ? rules : rules.take(OrderRulesList.limit).toList();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.sellerOrdersRulesLead, style: muted),
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shown[i].title.isNotEmpty ? serverText(context, shown[i].title) : l.sellerOrdersRuleUntitled,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35),
                ),
                for (final p in ruleParagraphs(shown[i].body)) ...[
                  const SizedBox(height: 6),
                  Text(serverText(context, p), style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                ],
                if (shown[i].acceptedAt != null) ...[
                  const SizedBox(height: 6),
                  Text(l.sellerOrdersRuleAcceptedAt(formatDateTime(shown[i].acceptedAt)), style: muted),
                ],
              ],
            ),
          ),
        ],
        if (extra > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _all = !_all),
              icon: Icon(_all ? AppIcons.collapse : AppIcons.expand, size: 18),
              label: Text(_all ? l.sellerOrdersRulesLess : l.sellerOrdersRulesMore(extra)),
            ),
          ),
      ],
    );
  }
}
