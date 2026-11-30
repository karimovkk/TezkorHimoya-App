import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_case_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_countdown.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

/// Buyurtmalar ro'yxatidagi karta (2026-11-20, "Tanish karta"):
///
/// - faol buyurtma — bosh sahifadagi tasdiqlangan ish kartasi ([OrderCaseCard])
///   va xizmat nomi; pastda holatga qarab bitta narsa: "Chatni ochish",
///   muddatli holat qatori (qum soat va "24:12") yoki qaror qatori va "Tanlash";
/// - yakunlangan va bekor qilingan — ixcham karta: chapda holat doirasi (to'q,
///   kulrang "×" yoki baholash ochiq bo'lsa ko'k doira va kamayuvchi halqa),
///   nom, raqam, holat va sana (yakunlangan — yakunlangan sana; operator
///   yopgan — yopish yozuvi yangilangan sana; bekor qilingan — "Buyurtma
///   berildi: …" deb aniq yozilgan sana); baholash ochiq bo'lsa — to'liq ko'k
///   "Baholash · 11:00 qoldi".
///
/// Karta bosilsa — ish sahifasi; tanlash va baholash ham shu sahifada
/// bajariladi ([onAction], standart — [onTap]; baholash — [onRate]: sahifa
/// baholash bo'limiga surilgan holda).
class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap, this.onChat, this.onAction, this.onRate});

  final MarketOrder order;
  final VoidCallback onTap;

  /// Chat ochiq bo'lsa (`canStartChat`).
  final VoidCallback? onChat;

  /// Tanlash (null — [onTap]).
  final VoidCallback? onAction;

  /// "Baholash" (null — [onAction], u ham bo'lmasa — [onTap]).
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final c = OrderCase.of(order);
    if (c.finished) return _CompactCard(c: c, onTap: onTap, onRate: onRate ?? onAction ?? onTap);
    // Tugmalar vaqtga bog'liq emas: bir marta quriladi, sanoq har soniyada
    // pastki joyni yangilaganda o'sha nusxa qaytadi (qayta qurilmaydi).
    final l = AppLocalizations.of(context);
    final action = onAction ?? onTap;
    final buttons = (
      chat: onChat != null && c.chat
          ? WideButton(label: l.ordersOpenChat, icon: AppIcons.chat, height: 46, onPressed: onChat)
          : null,
      choose: c.kind == OrderCaseKind.choose
          ? WideButton(label: l.ordersChoose, icon: AppIcons.scales, height: 46, onPressed: action)
          : null,
    );
    return OrderCaseCard(c: c, onTap: onTap, footer: (context, now) => _footer(context, c, now, buttons));
  }

  List<Widget> _footer(BuildContext context, OrderCase c, DateTime now, ({Widget? chat, Widget? choose}) buttons) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final state = orderStateLine(l, c, now);
    final bar = StateBar(
      icon: state.icon,
      title: state.title,
      text: state.text,
      time: orderStateTime(l, c, now),
      tone: state.tone,
    );
    final chat = buttons.chat;
    switch (c.kind) {
      case OrderCaseKind.request:
        // Tasdiqlangan kartadagidek: o'ngda "Tayinlanmoqda" — qo'shimcha qator yo'q.
        return [?chat];
      case OrderCaseKind.choose:
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [bar, const SizedBox(height: 10), ?buttons.choose],
          ),
        ];
      case OrderCaseKind.awaiting || OrderCaseKind.resolving:
        // Holat qatori; chat ochiq bo'lsa (kamdan-kam) — u kartaning yagona amali.
        return [bar, ?chat];
      case OrderCaseKind.starting:
        return [chat ?? bar];
      case OrderCaseKind.working:
        // Odatdagi ishda faqat chat; to'xtatilgan, muddati o'tgan, qayta bajarishdagi yoki natija
        // bosqichidagi (natija tayyor, sifat tekshiruvi, topshirildi) ish — holat qatori.
        final unusual =
            o.paused ||
            o.deadlinePaused ||
            o.complaint.reworkRequired ||
            orderLateWork(o) ||
            (o.expectedCompletedAt != null && !o.expectedCompletedAt!.isAfter(now));
        return [if (unusual) bar, ?chat];
      case OrderCaseKind.review:
        return [bar, ?chat];
      case OrderCaseKind.done || OrderCaseKind.rated || OrderCaseKind.cancelled:
        return const [];
    }
  }
}

/// Yakunlangan / bekor qilingan buyurtma — ixcham karta.
///
/// Baholash oynasi ochiq bo'lsa har soniyada faqat sanoqli tugma va doira
/// halqasi yangilanadi (halqa — kamida bir piksel qisqarganda); nom, raqam
/// va sana karta qurilganda bir marta.
class _CompactCard extends StatefulWidget {
  const _CompactCard({required this.c, required this.onTap, required this.onRate});

  final OrderCase c;
  final VoidCallback onTap;
  final VoidCallback onRate;

  static const node = 38.0;

  @override
  State<_CompactCard> createState() => _CompactCardState();
}

class _CompactCardState extends State<_CompactCard> {
  /// Oxirgi qurilgan doira va uning kaliti (baholash ochiqmi, halqa pog'onasi).
  Widget? _node;
  Object? _nodeKey;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.c;
    // Karta yangidan qurildi (yangi ma'lumot, til, tema): doira ham yangidan.
    _node = null;
    _nodeKey = null;
    final steps = OrderCaseCard.ringSteps(_CompactCard.node, MediaQuery.devicePixelRatioOf(context));
    final info = _info(context, l);
    final now = DateTime.now().toUtc();
    final deadline = c.deadline;
    final open = deadline != null && c.rateOpenAt(now);
    // Navbat mijozda (baholash oynasi) — to'liq ko'k tugma, ichida qolgan vaqt.
    Widget rateButton(DateTime now) => WideButton(
      label: l.ordersRateLeft(orderClock(c.leftAt(now) ?? Duration.zero)),
      icon: AppIcons.star,
      height: 46,
      onPressed: widget.onRate,
    );
    return AppCard(
      onTap: widget.onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baholash oynasi ochiq: soniyada faqat doira halqasi (pog'onasi o'zgarsa) va tugma.
              if (open)
                OrderCountdown(
                  until: deadline,
                  // Oyna yopildi — karta oddiy yakunlangan ko'rinishga qaytadi.
                  onExpired: () {
                    if (mounted) setState(() {});
                  },
                  builder: (context, _) {
                    final at = DateTime.now().toUtc();
                    return _nodeAt(at, c.rateOpenAt(at), steps);
                  },
                )
              else
                _nodeAt(now, false, steps),
              const SizedBox(width: 8),
              info,
            ],
          ),
          if (open)
            OrderCountdown(
              until: deadline,
              builder: (context, _) {
                final at = DateTime.now().toUtc();
                if (!c.rateOpenAt(at)) return const SizedBox.shrink();
                return Padding(padding: const EdgeInsets.only(top: 12), child: rateButton(at));
              },
            ),
        ],
      ),
    );
  }

  /// Holat doirasi [now] da: oldingisi bilan bir xil bo'lsa — o'sha nusxa.
  Widget _nodeAt(DateTime now, bool rate, int steps) {
    final c = widget.c;
    final ring = rate ? c.ringAt(now) : null;
    final key = (rate, ring == null ? null : (ring * steps).round());
    final last = _node;
    if (last != null && key == _nodeKey) return last;
    _nodeKey = key;
    return _node = CaseStepNode(
      index: CaseStepTrack.steps - 1,
      size: _CompactCard.node,
      closed: c.kind == OrderCaseKind.cancelled,
      state: rate ? CaseNodeState.current : CaseNodeState.passed,
      ring: ring,
    );
  }

  /// Nom, raqam, holat va sana — vaqtga bog'liq emas.
  Widget _info(BuildContext context, AppLocalizations l) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final c = widget.c;
    final o = c.order;
    final cancelled = c.kind == OrderCaseKind.cancelled;
    final state = switch (c.kind) {
      OrderCaseKind.rated => l.ordersPhaseRated,
      OrderCaseKind.cancelled => orderPhaseLabel(l, o, MarketPhase.cancelled),
      _ => l.ordersPhaseCompleted,
    };
    // Sana o'z ma'nosida: yakunlangan — yakunlangan kun (bo'lmasa sana yo'q); operator yopgan —
    // yopish yozuvi yangilangan kun; bekor qilingan — "Buyurtma berildi: …" (bekor qilish kuni emas).
    final closedAt = resolutionClosingStatuses.contains(o.status) ? o.resolution?.updatedAt : null;
    final date = switch (c.kind) {
      OrderCaseKind.cancelled when closedAt != null => formatDate(closedAt),
      OrderCaseKind.cancelled => o.createdAt == null ? '' : l.ordersCreatedAt(formatDate(o.createdAt)),
      _ => formatDate(o.completedAt),
    };
    final stateStyle = theme.textTheme.bodySmall?.copyWith(
      color: cancelled ? cs.onSurfaceVariant : cs.onSurface,
      fontWeight: FontWeight.w600,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    final stars = o.rating.value.round();
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LineFitText(
              o.title.isNotEmpty ? serverText(context, o.title) : '—',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            // Raqam bo'linmaydi: juda tor joyda biroz kichrayadi.
            if (o.workId.isNotEmpty) ...[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text('#${o.workId}', style: muted, maxLines: 1, softWrap: false),
              ),
              const SizedBox(height: 4),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (c.kind == OrderCaseKind.rated && stars > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                      const SizedBox(width: 3),
                      Text('$stars', style: stateStyle),
                    ],
                  ),
                Text(date.isEmpty ? state : '$state$orderSep$date', style: stateStyle),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
