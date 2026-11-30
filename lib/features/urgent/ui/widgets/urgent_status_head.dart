import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_searching_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_ticks.dart';

/// So'rov holati qatori (2026-11-21, v3 — egasi tasdiqlagan Buyurtma sahifasi
/// uslubi): ish kartasining ichida, qadamlar ostida BITTA qator — chapda
/// fonsiz glif, nomi va bitta jumla, o'ngda vaqt ([StateBar]). Sahifa boshidagi
/// alohida katta holat (2026-11-20, "Bitta sahifa") olib tashlangan — holat
/// sahifada bir marta: shu qator va qadamlar. Nomi o'sha davrdan qolgan.
///
/// - express qo'ng'iroq ulanmay navbatga qaytgan (2026-11-23) — o'sha lupa,
///   sarlavha "Advokat javob bermadi" (mijoz o'zi yopgan bo'lsa — "Qo'ng'iroq
///   bekor qilindi"), jumla — so'rov navbatga qaytdi, vaqt — qaytgandan beri;
/// - advokat qidirilmoqda — egasi tasdiqlagan qidirayotgan jonli lupa
///   ([UrgentSearchingBar]: `AppIcons.duoSearch`, `StateMotion.search`) va
///   so'rov yuborilganidan beri kutish vaqti ("03:00", [sentAt]); darhol
///   xizmatda — advokat o'zi qo'ng'iroq qilishi, boshqasida — navbat
///   ([brief] da izoh yo'q);
/// - uchrashuvga kirish mumkin — qo'ng'iroq holati ("Qo'ng'iroq davom etmoqda")
///   va uchrashuv boshlanganidan beri o'tgan vaqt; belgi — kanal (audio —
///   telefon, video — kamera; [UrgentGlyphs.channelOf]);
/// - qabul qilindi — qo'l siqish; belgilandi — taqvim, uchrashuv vaqti va unga
///   qolgan vaqt ("22 soat"); jarayonda — portfel (chat konsultatsiyasida —
///   chat); uchrashuvda qo'ng'iroq tugagan — kulrang "Qo'ng'iroq tugadi";
/// - bekor qilingan — kulrang "×", muddati o'tgan — kulrang soat; jumla —
///   sabab ("Sabab: …");
/// - yakunlangan — qator yo'q ([viewOf] null): natija va baholash sahifada.
///
/// Holat almashganda qator yumshoq almashadi ("Harakatni kamaytirish"da
/// darhol). Vaqt faqat ko'rinib turganda yuradi ([UrgentClock]). Hech narsa
/// "…" bilan kesilmaydi; vaqt sig'masa — matn ostiga tushadi.
class UrgentStatusHead extends StatelessWidget {
  const UrgentStatusHead({super.key, required this.request, this.brief = false});

  final UrgentRequest request;

  /// Ixcham (Tezkor advokat bosh sahifasidagi faol so'rov va "Mening
  /// so'rovlarim" kartasi — `UrgentActiveFooter`): qidirilayotgan qator izohsiz
  /// — faqat nom va kutish vaqti; boshqa holatlar o'sha.
  final bool brief;

  static const _switch = Duration(milliseconds: 260);

  /// Holatga mos qator (sof — sahifa, testlar va ko'rinish uchun); null —
  /// qator yo'q (yakunlangan so'rov). [brief] — ixcham karta.
  static UrgentHeadView? viewOf(AppLocalizations l, UrgentRequest r, {bool brief = false}) {
    final channel = UrgentGlyphs.channelOf(r);
    final call = r.callChannel.isNotEmpty ? r.callChannel : channel;
    final reason = r.cancelReason;
    if (r.canJoinMeeting) {
      return UrgentHeadView(
        icon: _channelIcon(call),
        title: r.callStatus.isNotEmpty ? UrgentLabels.callState(l, r.callStatus) : l.urgentHeadMeeting,
        text: l.urgentHintMeeting,
        since: changedAt(r, const {'meeting_active'}) ?? changedAt(r, const {'in_progress'}) ?? r.createdAt,
      );
    }
    final back = r.expressUnanswered ? r.poolReturn : null;
    return switch (r.status) {
      // Express qo'ng'iroq ulanmadi, so'rov navbatga qaytdi (2026-11-23): yana
      // qidirilmoqda, lekin sarlavha nima bo'lganini aytadi.
      'open_pool' when back != null => UrgentHeadView(
        icon: AppIcons.duoSearch,
        searching: true,
        title: r.poolReturnByClient ? l.urgentHeadCallCancelled : l.urgentHeadUnanswered,
        text: brief ? '' : l.urgentHintBackToPool,
        since: back.at ?? sentAt(r),
      ),
      'open_pool' => UrgentHeadView(
        icon: AppIcons.duoSearch,
        searching: true,
        title: l.urgentHeadOpenPool,
        // Darhol xizmat navbatda: advokat bo'shashi bilan o'zi qo'ng'iroq qiladi.
        text: brief ? '' : (r.immediateCall ? l.urgentReqV3SearchingCall : l.urgentReqV3SearchingQueue),
        since: sentAt(r),
      ),
      'claimed' => UrgentHeadView(icon: AppIcons.handshake, title: l.urgentHeadClaimed, text: l.urgentHintClaimed),
      'scheduled' => UrgentHeadView(
        icon: AppIcons.calendar,
        title: l.urgentHeadScheduled,
        text: r.scheduledAt != null ? formatDateTime(r.scheduledAt) : l.urgentHintClaimed,
        until: r.scheduledAt,
      ),
      'in_progress' => UrgentHeadView(
        icon: channel == UrgentChannels.chat ? AppIcons.chat : AppIcons.experience,
        title: l.urgentHeadInProgress,
        text: l.urgentHintInProgress,
      ),
      // Uchrashuv holati, lekin qo'ng'iroqqa kirib bo'lmaydi (tugagan yoki hali yo'q).
      'meeting_active' =>
        r.callStatus == UrgentRequest.callEnded
            ? UrgentHeadView(
                icon: _channelIcon(call),
                title: l.urgentCallEnded,
                text: l.urgentHintInProgress,
                tone: StateBarTone.neutral,
              )
            : UrgentHeadView(icon: _channelIcon(call), title: l.urgentHeadMeeting, text: l.urgentHintInProgress),
      'completed' => null,
      'cancelled' => UrgentHeadView(
        icon: AppIcons.cancel,
        tone: StateBarTone.neutral,
        title: l.urgentHeadCancelled,
        text: reason.isNotEmpty ? l.urgentCancelReasonLine(reason) : l.urgentHintCancelled,
      ),
      'expired' => UrgentHeadView(
        icon: AppIcons.schedule,
        tone: StateBarTone.neutral,
        title: l.urgentHeadExpired,
        text: reason.isNotEmpty ? l.urgentCancelReasonLine(reason) : l.urgentHintExpired,
      ),
      _ => UrgentHeadView(icon: AppIcons.experience, title: UrgentLabels.headline(l, r.status)),
    };
  }

  /// Qator qo'ng'iroq holatini ko'rsatadimi (jonli yoki tugagan qo'ng'iroq):
  /// "So'rov tafsilotlari" uni takrorlamaydi.
  static bool showsCall(UrgentRequest r) =>
      r.canJoinMeeting || (r.status == 'meeting_active' && r.callStatus == UrgentRequest.callEnded);

  static IconData _channelIcon(String channel) => switch (channel) {
    UrgentChannels.audio => AppIcons.smartphone,
    UrgentChannels.chat => AppIcons.chat,
    _ => AppIcons.video,
  };

  /// So'rov yuborilgan vaqt (null — noma'lum).
  static DateTime? sentAt(UrgentRequest r) => r.createdAt ?? changedAt(r, const {'open_pool'});

  /// Holat tarixida [statuses] dan biriga birinchi o'tilgan vaqt (null — yo'q).
  static DateTime? changedAt(UrgentRequest r, Set<String> statuses) {
    for (final c in r.statusHistory) {
      if (statuses.contains(c.to) && c.at != null) return c.at;
    }
    return null;
  }

  /// O'tgan vaqt: "03:00", soatdan oshsa "1:05:09", kundan oshsa — "2 kun"
  /// (soniyalar sanab o'tirilmaydi).
  static String elapsed(AppLocalizations l, Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    if (s >= Duration.secondsPerDay) return l.ordersDueDays(s ~/ Duration.secondsPerDay);
    String two(int n) => n.toString().padLeft(2, '0');
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    return h > 0 ? '$h:${two(m)}:${two(s % 60)}' : '${two(m)}:${two(s % 60)}';
  }

  /// Uchrashuvgacha qolgan vaqt: "2 kun", "22 soat", "40 daqiqa" (oxirgi
  /// daqiqada ham "1 daqiqa"); vaqt o'tgan bo'lsa — '' (vaqt ko'rsatilmaydi).
  static String remaining(AppLocalizations l, Duration d) {
    if (d <= Duration.zero) return '';
    if (d.inDays >= 1) return l.ordersDueDays(d.inDays);
    if (d.inHours >= 1) return l.ordersDueHours(d.inHours);
    return l.ordersDueMinutes(math.max(1, d.inMinutes));
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final view = viewOf(AppLocalizations.of(context), r, brief: brief);
    final duration = motionDurationOf(context, _switch);
    return MotionSize(
      duration: duration,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
        child: view == null
            ? const SizedBox(key: ValueKey('none'), width: double.infinity)
            : KeyedSubtree(
                key: ValueKey('${r.status}|${r.canJoinMeeting}|${r.callStatus}|${r.expressUnanswered}'),
                child: _Line(view: view),
              ),
      ),
    );
  }
}

/// Holat qatori mazmuni: belgi (yoki jonli lupa), nomi, jumlasi, ohangi va
/// vaqti — [since] dan beri o'tgan yoki [until] gacha qolgan.
class UrgentHeadView {
  const UrgentHeadView({
    required this.icon,
    required this.title,
    this.text = '',
    this.searching = false,
    this.tone = StateBarTone.info,
    this.since,
    this.until,
  });

  /// Fonsiz glif (`StateBar` belgisi; [searching] da — jonli lupa).
  final IconData icon;

  /// Advokat qidirilmoqda: chapda qidirayotgan jonli lupa.
  final bool searching;
  final String title;

  /// Bitta jumla ('' — yo'q).
  final String text;
  final StateBarTone tone;

  /// O'tgan vaqt sanog'i boshi (kutish, qo'ng'iroq).
  final DateTime? since;

  /// Qolgan vaqt sanog'i oxiri (belgilangan uchrashuv).
  final DateTime? until;

  bool get timed => since != null || until != null;

  /// [now] dagi vaqt yozuvi ('' — vaqt yo'q).
  String timeAt(AppLocalizations l, DateTime now) {
    final from = since;
    if (from != null) return UrgentStatusHead.elapsed(l, now.difference(from));
    final to = until;
    return to == null ? '' : UrgentStatusHead.remaining(l, to.difference(now));
  }
}

/// Qator: vaqtli bo'lsa — har soniyada yangilanadi ([UrgentClock]; qolgan vaqt
/// o'sha payt o'tgach to'xtaydi).
class _Line extends StatelessWidget {
  const _Line({required this.view});

  final UrgentHeadView view;

  Widget _bar(String time) {
    final v = view;
    return v.searching
        ? UrgentSearchingBar(title: v.title, text: v.text, time: time)
        : StateBar(icon: v.icon, title: v.title, text: v.text, tone: v.tone, time: time);
  }

  @override
  Widget build(BuildContext context) {
    final v = view;
    if (!v.timed) return _bar('');
    final l = AppLocalizations.of(context);
    return UrgentClock(until: v.until, builder: (context, now) => _bar(v.timeAt(l, now)));
  }
}

/// Har soniyada qayta chiziladigan bo'lak (o'tgan va qolgan vaqt). [until]
/// berilsa — o'sha payt o'tgach oxirgi marta chizib, to'xtaydi. Ko'rinmay
/// qolsa (ustida qo'ng'iroq oynasi va h.k.) soat to'xtaydi, qaytganda darhol
/// yangilanadi ([UrgentTicks]). "Hozir" — [UrgentCaseCard.now] (testlarda soat
/// almashtiriladi).
class UrgentClock extends StatefulWidget {
  const UrgentClock({super.key, required this.builder, this.until});

  final Widget Function(BuildContext context, DateTime now) builder;
  final DateTime? until;

  @override
  State<UrgentClock> createState() => _UrgentClockState();
}

class _UrgentClockState extends State<UrgentClock> with UrgentTicks {
  @override
  bool get ticking {
    final until = widget.until;
    return until == null || until.isAfter(UrgentCaseCard.now());
  }

  @override
  void didUpdateWidget(UrgentClock old) {
    super.didUpdateWidget(old);
    syncTicks();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, UrgentCaseCard.now());
}
