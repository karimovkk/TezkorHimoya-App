import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';

/// "Jarayon tarixi" kapsulasining ichi (mijozdagi tik qadamlar naqshi):
/// advokat yo'lining o'sha 4 qadami — chapda qadam doirasi (o'tilgan — to'q,
/// hozirgisi — ko'k, keyingisi — kulrang) va pastga chiziq, o'ngda nomi va
/// sanasi yoki holati ("Buyurtma berildi · …", "Ish boshlandi · …",
/// "Topshirish: …", "Yakunlandi · …"). Bekor qilingan buyurtma — buyurtma
/// sanasi va kulrang "×".
class SellerOrderHistory extends StatelessWidget {
  const SellerOrderHistory({super.key, required this.c});

  final SellerOrderCase c;

  static const _node = 34.0;

  /// Kapsula ostidagi qisqa qiymat: oxirgi voqea.
  static String summary(AppLocalizations l, SellerOrderCase c) {
    final o = c.order;
    final done = c.kind == SellerOrderKind.delivered || c.kind == SellerOrderKind.rated;
    if (done && o.completedAt != null) return '${l.sellerWorkPhaseCompleted}: ${formatDateTime(o.completedAt)}';
    if (o.startedAt != null) return '${l.sellerOrdersHistoryStarted}: ${formatDateTime(o.startedAt)}';
    if (o.createdAt != null) return '${l.sellerOrdersHistoryCreated}: ${formatDateTime(o.createdAt)}';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final now = DateTime.now().toUtc();
    final labels = SellerOrderCase.trackLabels(l);
    final images = SellerOrderCase.trackImages;
    String at(String label, DateTime? d) => d == null ? label : '$label · ${formatDateTime(d)}';
    final created = at(l.sellerOrdersHistoryCreated, o.createdAt);
    if (c.step == 0) {
      return VerticalSteps(
        nodeSize: _node,
        announce: false,
        current: 1,
        steps: [
          VerticalStep(title: labels[0], text: created, image: images[0]),
          VerticalStep(title: l.sellerWorkPhaseCancelled, image: images[0], closed: true),
        ],
      );
    }
    final current = c.kind == SellerOrderKind.rated ? 4 : c.step - 1;
    final start = o.startedAt != null
        ? at(l.sellerOrdersHistoryStarted, o.startedAt)
        : (o.cleared ? l.sellerWorkOrderReady : (current >= 1 ? '' : l.sellerWorkPhasePending));
    final due = o.expectedCompletedAt;
    final work = due != null && current <= 2 ? l.sellerWorkDueOn(formatDateTime(due)) : '';
    final deliver = o.completedAt != null && current >= 3
        ? at(l.sellerWorkPhaseCompleted, o.completedAt)
        : l.sellerOrdersHistoryLater;
    final rows = [created, start, work, deliver];
    return VerticalSteps(
      nodeSize: _node,
      announce: false,
      current: current,
      steps: [
        for (var i = 0; i < 4; i++)
          VerticalStep(title: labels[i], text: rows[i], image: images[i], ring: i == current ? c.ringAt(now) : null),
      ],
    );
  }
}
