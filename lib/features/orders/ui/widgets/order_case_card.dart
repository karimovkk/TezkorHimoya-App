import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_countdown.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';

/// Buyurtma kartasi — bosh sahifadagi tasdiqlangan "Jarayondagi ishlar"
/// kartasining o'zi (`CaseCard`, 2026-11-20 "Tanish karta"): chapda tepada
/// "ISH" va ko'k raqam; o'ngda mutaxassis; xizmat nomi (ro'yxatda);
/// 4 qadamli kuzatuv va pastda holatga qarab bitta joy ([footer]).
///
/// Muddatli holatda (mutaxassis javobi, tanlov, baholash) hozirgi qadam
/// doirasi atrofida nur o'rnida kamayuvchi halqa; muddat tugaganda
/// [onExpired] bir marta chaqiriladi.
///
/// Sanoq har soniyada faqat o'zgaradigan joyni yangilaydi (2026-11-21,
/// issiqlik tekshiruvi — avval butun karta qayta qurilardi): boshi va nomi
/// karta qurilganda bir marta; pastki joy ([footer], sanoq matni shu yerda)
/// — har soniyada; kuzatuv — halqa ekranda kamida bir piksel qisqarganda
/// yoki holat almashganda ([ringSteps]). Ko'rinishi o'zgarmagan.
///
/// [detail] — ish sahifasining boshi: xizmat nomi sahifa sarlavhasida
/// (kartada yo'q), raqam bosilsa nusxalanadi.
class OrderCaseCard extends StatefulWidget {
  const OrderCaseCard({
    super.key,
    required this.c,
    this.detail = false,
    this.onTap,
    this.footer,
    this.onExpired,
    this.headless = false,
  });

  /// Boshsiz (2026-11-28, buyurtma sahifasi — egasi namunasi): ish raqami, mutaxassis va qadamlar sahifa boshidagi
  /// odam kartasi va "Jarayon"da — bu kartada faqat holatga xos pastki joy (sanoq bilan). Pastki joy bo'sh bo'lsa —
  /// ko'rinmas sanoq (muddat tugaganda [onExpired]).
  final bool headless;

  final OrderCase c;
  final bool detail;
  final VoidCallback? onTap;

  /// Pastki joy ([now] — sanoq uchun joriy vaqt, UTC). Muddatli holatda har
  /// soniyada qayta chaqiriladi — o'zgarmaydigan tugmalarni bir marta qurib,
  /// o'sha nusxani qaytarish mumkin (qayta qurilmaydi).
  final List<Widget> Function(BuildContext context, DateTime now)? footer;
  final VoidCallback? onExpired;

  /// Mutaxassis bloki kerakmi. Yo'q: mutaxassissiz yopilgan buyurtma va
  /// mutaxassis rad etgandan keyingi qaror (mijoz tanlaydi yoki operator hal
  /// qiladi) — u yerda "Tayinlanmoqda" noto'g'ri (tizim allaqachon
  /// tayinlayotgandek o'qiladi, holbuki qaror kutilmoqda).
  static bool showSellerOf(OrderCase c) => switch (c.kind) {
    OrderCaseKind.choose || OrderCaseKind.resolving => false,
    OrderCaseKind.cancelled => c.seller.isNotEmpty,
    _ => true,
  };

  /// Halqaning ekrandagi bo'linishi: [ring] ulushi shuncha pog'onaga
  /// yaxlitlanadi — halqa yoyi bir qurilma pikseliga qisqarganda bitta
  /// pog'ona ([nodeSize] — doira o'lchami, [CaseStepTrack.nodeSize] yoki
  /// ixcham kartadagisi). Shundan mayda o'zgarish ko'zga ko'rinmaydi, lekin
  /// butun kuzatuvni qayta qurardi.
  static int ringSteps(double nodeSize, double devicePixelRatio) {
    final halo = CaseStepNode.haloOf(nodeSize);
    final stroke = nodeSize * 3 / CaseStepTrack.nodeSize;
    final radius = nodeSize / 2 + halo - stroke / 2;
    return math.max(1, (2 * math.pi * radius * devicePixelRatio).ceil());
  }

  @override
  State<OrderCaseCard> createState() => _OrderCaseCardState();
}

class _OrderCaseCardState extends State<OrderCaseCard> {
  /// Oxirgi qurilgan kuzatuv va uning kaliti (holat, halqa pog'onasi):
  /// kalit o'zgarmasa o'sha nusxa qaytadi — kuzatuv qayta qurilmaydi.
  Widget? _track;
  Object? _trackKey;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = widget.c;
    final o = c.order;
    // Karta yangidan qurildi (yangi ma'lumot, til, tema): kuzatuv ham yangidan.
    _track = null;
    _trackKey = null;
    if (widget.headless) return _headless(context);
    final steps = OrderCaseCard.ringSteps(CaseStepTrack.nodeSize, MediaQuery.devicePixelRatioOf(context));
    final header = CaseHeader(
      workId: o.workId,
      seller: c.seller,
      labels: orderCaseLabels(l),
      onCopy: widget.detail && o.workId.isNotEmpty ? () => _copy(context, o.workId) : null,
      showSeller: OrderCaseCard.showSellerOf(c),
    );
    final title = widget.detail
        ? null
        : LineFitText(
            o.title.isNotEmpty ? serverText(context, o.title) : '—',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          );
    final now = DateTime.now().toUtc();
    final footer = widget.footer?.call(context, now) ?? const <Widget>[];
    final deadline = c.deadline;
    if (deadline == null) {
      return CaseCard(
        onTap: widget.onTap,
        header: header,
        title: title,
        track: _trackAt(l, now, steps),
        footer: footer,
        footerGap: _footerGap,
      );
    }
    if (c.step == 0 && footer.isEmpty) {
      // Kuzatuv ham, pastki joy ham yo'q: muddat tugashini kutadigan sanoq — karta ustida.
      return OrderCountdown(
        until: deadline,
        onExpired: widget.onExpired,
        builder: (context, _) => CaseCard(onTap: widget.onTap, header: header, title: title, footerGap: _footerGap),
      );
    }
    // Muddatli holat: karta (bosh, nom, `AppCard`) bir marta; soniyada faqat
    // kuzatuv (halqa pog'onasi o'zgarsa) va pastki joy — ikkalasi umumiy
    // soatning bitta tikida, bitta kadrda. Muddat tugashini kuzatuv bildiradi
    // (u bo'lmasa — pastki joy).
    final track = c.step == 0
        ? null
        : OrderCountdown(
            until: deadline,
            onExpired: widget.onExpired,
            builder: (context, _) => _trackAt(l, DateTime.now().toUtc(), steps)!,
          );
    return CaseCard(
      onTap: widget.onTap,
      header: header,
      title: title,
      track: track,
      footer: [
        if (footer.isNotEmpty)
          OrderCountdown(
            until: deadline,
            onExpired: track == null ? widget.onExpired : null,
            builder: (context, _) => _FooterColumn(
              gap: _footerGap,
              children: widget.footer?.call(context, DateTime.now().toUtc()) ?? const [],
            ),
          ),
      ],
      footerGap: _footerGap,
    );
  }

  static const _footerGap = 14.0;

  /// [OrderCaseCard.headless]: faqat pastki joy (muddatli holatda — har soniyada).
  Widget _headless(BuildContext context) {
    final deadline = widget.c.deadline;
    List<Widget> items(BuildContext context) => widget.footer?.call(context, DateTime.now().toUtc()) ?? const [];
    final first = items(context);
    if (first.isEmpty) {
      return deadline == null
          ? const SizedBox.shrink()
          : OrderCountdown(until: deadline, onExpired: widget.onExpired, builder: (_, _) => const SizedBox.shrink());
    }
    return AppCard(
      child: deadline == null
          ? _FooterColumn(gap: _footerGap, children: first)
          : OrderCountdown(
              until: deadline,
              onExpired: widget.onExpired,
              builder: (context, _) => _FooterColumn(gap: _footerGap, children: items(context)),
            ),
    );
  }

  /// Kuzatuv [now] holatida: oldingisi bilan bir xil bo'lsa — o'sha nusxa.
  Widget? _trackAt(AppLocalizations l, DateTime now, int steps) {
    final c = widget.c;
    if (c.step == 0) return null;
    final state = orderStateLine(l, c, now);
    final finished = c.kind == OrderCaseKind.rated || (c.kind == OrderCaseKind.done && !c.rateOpenAt(now));
    final ring = c.ringAt(now);
    final key = (state.title, finished, ring == null ? null : (ring * steps).round());
    final last = _track;
    if (last != null && key == _trackKey) return last;
    _trackKey = key;
    return _track = CaseStepTrack(
      step: c.step,
      labels: orderStepLabels(l),
      semanticsLabel: '${l.ordersStepCount(c.step)} · ${state.title}',
      ring: ring,
      allPassed: finished,
    );
  }

  static Future<void> _copy(BuildContext context, String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (context.mounted) showSnack(context, l.commonCopied);
  }
}

/// Pastki joy bitta ustunda — [CaseCard] dagidek oraliqlar bilan (birinchisidan
/// oldingi oraliqni karta o'zi qo'yadi).
class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.gap, required this.children});

  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, f) in children.indexed) ...[if (i > 0) SizedBox(height: gap), f],
    ],
  );
}

/// Ish kartasi yozuvlari (Buyurtmalar tarjimasidan).
CaseLabels orderCaseLabels(AppLocalizations l) => CaseLabels(
  caseLabel: l.ordersCase,
  specialist: l.ordersRowSpecialist,
  assigning: l.ordersCaseAssigning,
  copy: l.commonCopy,
);
