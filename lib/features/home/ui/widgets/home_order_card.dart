import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_labels.dart';

/// Jarayondagi ish kartasi (foydalanuvchi namunasi, 2026-11-16 — buyurtma
/// kuzatuvi kartasi; foydalanuvchi: "ish ID chap tomon tepada, mutaxassis
/// ma'lumotlari o'ng tomonda, eng pastida tugmalar"; keyin "Ishni ochish"
/// tugmasi va ID ostidagi matn olib tashlandi — toza karta):
///
/// - tepada chapda "ISH #MP-4821" (raqam ko'k; ish raqami bo'lmasa — xizmat
///   nomi) — o'ngdagi "Mutaxassis" yozuvi bilan bir qatorda; o'ngda mutaxassis —
///   "Mutaxassis", ismi va bosh harfli avatar (tayinlanmagan bo'lsa —
///   "Tayinlanmoqda");
/// - o'rtada 4 qadamli kuzatuv ([CaseStepTrack]) — karta chetidan chetigacha
///   (backendning mijozga matni ko'rsatilmaydi);
/// - eng pastda "Chatni ochish" (chat ochiq bo'lsa). Karta bosilsa — ish sahifasi.
///
/// 2026-11-20 dan karta umumiy `core` bo'laklaridan quriladi (Buyurtmalar ham
/// shu karta) va qadam Buyurtmalar bilan bitta jadvaldan ([HomeOrder.step]):
/// mutaxassis javobi kutilayotgan ish — «Qabul».
class HomeOrderCard extends StatelessWidget {
  const HomeOrderCard({super.key, required this.order});

  final HomeOrder order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = order;
    final who = o.lawyerName.isNotEmpty ? personName(o.lawyerName) : '';
    final chat = o.canStartChat && o.roomId.isNotEmpty;
    final step = o.step;
    return CaseCard(
      onTap: () => context.push(Routes.order(o.id)),
      header: CaseHeader(
        split: false,
        workId: o.workId,
        fallbackTitle: o.title,
        seller: who,
        labels: CaseLabels(
          caseLabel: l.homeWorksCase,
          specialist: l.homeWorksSpecialist,
          assigning: l.homeWorksAssigning,
        ),
      ),
      // Backendning mijozga matni (masalan, "Call-center murojaatingizni ko'rib
      // chiqmoqda") kartada ko'rsatilmaydi — foydalanuvchi talabi; holatni kuzatuv beradi.
      track: step == 0
          ? null
          : CaseStepTrack(
              step: step,
              labels: [l.homeTrackRequest, l.homeTrackAccept, l.homeTrackWork, l.homeTrackDone],
              semanticsLabel: '${l.homeWorksStep(step)} · ${homeStageText(l, o)}',
            ),
      footer: [
        if (chat)
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => context.push(Routes.clientChat(o.roomId)),
            icon: const Icon(AppIcons.chat, size: 18),
            label: Text(l.homeWorksChat, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}
