import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ticker.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart' show answerClock;
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_view.dart';

/// Tezkor so'rovning ish kartasi (2026-11-21, advokat v3 "A") — mijozning
/// tasdiqlangan "Jarayondagi ishlar" kartasining o'zi ([CaseCard]):
///
/// - tepada "ISH" va LGT raqami (sahifada bosilsa nusxalanadi); mijoz ismi va
///   avatar (ism berilmagan bo'lsa — blok yo'q);
/// - xizmat nomi (ro'yxatda; sahifada — sarlavhada), "…" yo'q;
/// - advokat yo'li 4 qadamda ([UrgentJobView.step]): So'rov → Uchrashuv →
///   Jarayonda (belgisi kanalga qarab — video, telefon, chat) → Natija;
///   bekor qilingan va muddati o'tganda qadamlar yo'q;
/// - [footer] — holat qatori ([UrgentJobStateBar]) va bitta amal (sahifa
///   beradi).
class UrgentJobCard extends StatelessWidget {
  const UrgentJobCard({super.key, required this.request, this.detail = false, this.footer = const [], this.onTap});

  final AssignedUrgent request;

  /// So'rov sahifasining boshi: nom sarlavhada, raqam nusxalanadi.
  final bool detail;
  final List<Widget> footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    final step = UrgentJobView.step(r.status);
    final labels = UrgentJobView.labels(l);
    return CaseCard(
      onTap: onTap,
      header: workCaseHeader(
        context,
        number: r.workId,
        client: r.clientName,
        copy: detail,
        title: detail
            ? null
            : HyphenWrapText(
                UrgentJobView.kind(l, r),
                style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
              ),
      ),
      track: step == 0
          ? null
          : CaseStepTrack(
              step: step,
              labels: labels,
              images: UrgentJobView.glyphs(r),
              semanticsLabel: '${l.ordersStepCount(step)} · ${labels[step - 1]}',
              allPassed: r.status == 'completed',
            ),
      footer: footer,
      footerGap: 14,
    );
  }
}

/// Tezkor so'rov holati — karta ichidagi bitta qator ([StateBar]):
///
/// - uchrashuv ketyapti (kirish mumkin): kanal belgisi, "Uchrashuv
///   ketyapti", "Mijoz xonada sizni kutmoqda" va o'tgan vaqt (har soniyada;
///   boshlangan payt noma'lum bo'lsa — vaqtsiz);
/// - vaqti belgilangan: kalendar, "Uchrashuv belgilandi", sana va qolgan vaqt
///   (1 soatdan kam qolganda daqiqalab yangilanadi);
/// - konsultatsiya jarayonida / biriktirilgan: chatda — "Mijoz chatda
///   javobingizni kutmoqda", videoda — "Operator uchrashuvni boshlashi bilan
///   u shu yerda ochiladi";
/// - yakunlangan, bekor qilingan (sababi bilan), muddati o'tgan — kulrang.
///
/// Ranglar: ko'k (jarayonda) va kulrang (yopilgan); qizil yo'q — bu holatlar
/// advokatning xatosi emas.
class UrgentJobStateBar extends StatelessWidget {
  const UrgentJobStateBar({super.key, required this.request});

  final AssignedUrgent request;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = request;
    final chat = UrgentJobView.channelOf(r) == 'chat';
    final waitText = chat ? l.sellerWorkV3UrgentChatText : l.sellerWorkUrgentJoinPending;
    if (UrgentJobView.live(r)) {
      final start = UrgentJobView.meetingStartOf(r);
      StateBar bar(String time) => StateBar(
        icon: UrgentJobView.channelIcon(r),
        title: l.sellerKitLiveTitle,
        text: l.sellerKitLiveLead,
        time: time,
      );
      if (start == null) return bar('');
      return CaseTicker(builder: (context, now) => bar(answerClock(now.difference(start))));
    }
    switch (r.status) {
      case 'completed':
        final at = UrgentJobView.closedAt(r);
        return StateBar(
          icon: AppIcons.documentDone,
          title: l.sellerWorkV3UrgentDone,
          text: at == null ? '' : formatDateTime(at),
          tone: StateBarTone.neutral,
        );
      case 'cancelled' || 'expired':
        return StateBar(
          icon: r.status == 'expired' ? AppIcons.schedule : AppIcons.cancel,
          title: UrgentJobView.closedState(l, r),
          text: r.cancelReason,
          tone: StateBarTone.neutral,
        );
      case 'scheduled':
        final at = r.scheduledAt;
        if (at == null) {
          return StateBar(icon: AppIcons.calendar, title: l.sellerWorkV3UrgentScheduled, text: waitText);
        }
        return _ScheduledBar(at: at);
      case 'in_progress' || 'meeting_active':
        return StateBar(icon: UrgentJobView.channelIcon(r), title: l.sellerWorkV3UrgentActive, text: waitText);
      case 'open_pool':
        return StateBar(icon: AppIcons.hourglass, title: l.sellerWorkStatusOpenPool, text: waitText);
      default:
        return StateBar(icon: AppIcons.hourglass, title: l.sellerWorkV3UrgentAssigned, text: waitText);
    }
  }
}

/// "Uchrashuv belgilandi", sana va qolgan vaqt. Uzoq (1 soatdan ko'p) bo'lsa
/// qayta chizilmaydi (sahifa yangilanganda yangilanadi); yaqin bo'lsa —
/// sanoq bilan (ko'rinmasa to'xtaydi).
class _ScheduledBar extends StatelessWidget {
  const _ScheduledBar({required this.at});

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    StateBar bar(Duration left) => StateBar(
      icon: AppIcons.calendar,
      title: l.sellerWorkV3UrgentScheduled,
      text: formatDateTime(at),
      time: left > Duration.zero ? workLeft(l, left) : '',
    );
    final left = at.difference(DateTime.now().toUtc());
    if (left > const Duration(hours: 1)) return bar(left);
    return CaseCountdown(until: at, builder: (context, left) => bar(left));
  }
}
