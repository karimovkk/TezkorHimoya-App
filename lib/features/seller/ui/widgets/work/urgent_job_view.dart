import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// Advokatga biriktirilgan Tezkor so'rovning ko'rinishi (2026-11-21, v3 "A"):
/// ish kartasining 4 qadami (advokat yo'li — So'rov (biriktirildi) →
/// Uchrashuv (vaqti belgilandi) → Jarayonda (konsultatsiya) → Natija), qadam
/// belgilari, kanal va sanalar. Faqat ko'rinish qoidalari — biznes qoidalari
/// [UrgentRules] da.
abstract final class UrgentJobView {
  static const _glyphs = 'assets/images/glyphs';
  static const _statuses = 'assets/images/statuses';

  /// Kanal belgilari (bir rangli glif).
  static const glyphVideo = '$_glyphs/video.png';
  static const glyphChat = '$_glyphs/chat.png';
  static const glyphAudio = '$_glyphs/smartphone.png';

  /// Qadam belgilari: biriktirildi (qo'l berish), vaqt (kalendar), natija.
  static const glyphAssigned = '$_glyphs/handshake.png';
  static const glyphScheduled = '$_glyphs/calendar.png';
  static const glyphDone = '$_statuses/done.png';

  /// Muddati o'tgan so'rov (kulrang soat) — ixcham karta.
  static const glyphExpired = '$_glyphs/clock.png';

  /// Xizmat turi nomi.
  static String kind(AppLocalizations l, AssignedUrgent r) =>
      WorkLabels.urgentKind(l, r.serviceKind, fallback: r.serviceTitle);

  /// Ish kartasidagi bosqich: 1 — so'rov biriktirildi (navbatda ham), 2 —
  /// uchrashuv vaqti belgilandi, 3 — jarayonda (uchrashuv ketyapti yoki
  /// konsultatsiya davom etmoqda), 4 — natija (yakunlandi); bekor qilingan va
  /// muddati o'tgan — 0 (qadamlar yo'q).
  static int step(String status) => switch (status) {
    'scheduled' => 2,
    'in_progress' || 'meeting_active' => 3,
    'completed' => 4,
    'cancelled' || 'expired' => 0,
    _ => 1,
  };

  /// Yopilgan so'rov (ro'yxatda ixcham karta): yakunlangan, bekor qilingan
  /// yoki muddati o'tgan.
  static bool closed(AssignedUrgent r) => UrgentRules.stage(r) != 'active';

  /// Guruhdagi boshqa advokatlar (o'zidan tashqari) — web `UrgentAssignedPanel`: ular kimligini faqat
  /// `group_lawyers` dan bilishadi.
  static List<String> peersOf(AssignedUrgent r, String me) => [
    for (final g in r.groupLawyers)
      if (g.name.trim().isNotEmpty && (me.isEmpty || g.id != me)) g.name.trim(),
  ];

  /// Uchrashuv hozir ketyapti va unga kirish mumkin.
  static bool live(AssignedUrgent r) => r.status == 'meeting_active' && UrgentRules.joinable(r);

  /// Konsultatsiya kanali: `audio` (qo'ng'iroq audio — ekspress va YTH),
  /// `chat` (chat konsultatsiyasi) yoki `video`.
  static String channelOf(AssignedUrgent r) {
    if (r.callChannel == 'audio') return 'audio';
    if (r.channel == 'chat' || r.serviceKind == 'chat_consultation') return 'chat';
    return 'video';
  }

  /// Kanal nomi: "Chat", "Audio qo'ng'iroq", "Video qo'ng'iroq".
  static String channelLabel(AppLocalizations l, AssignedUrgent r) => WorkLabels.channel(l, channelOf(r));

  /// Kanal belgisi (holat qatori).
  static IconData channelIcon(AssignedUrgent r) => switch (channelOf(r)) {
    'chat' => AppIcons.chat,
    'audio' => AppIcons.smartphone,
    _ => AppIcons.video,
  };

  /// Kanal glifi (qadam doirasi).
  static String channelGlyph(AssignedUrgent r) => switch (channelOf(r)) {
    'chat' => glyphChat,
    'audio' => glyphAudio,
    _ => glyphVideo,
  };

  /// Qadam belgilari (4 ta): biriktirildi, vaqt, konsultatsiya kanali, natija.
  static List<String> glyphs(AssignedUrgent r) => [glyphAssigned, glyphScheduled, channelGlyph(r), glyphDone];

  /// Qadam nomlari (4 ta, qisqa — tor ekranda katta matnda ham so'z
  /// bo'linmaydi): So'rov · Uchrashuv · Jarayonda · Natija.
  static List<String> labels(AppLocalizations l) => [
    l.sellerWorkV3UrgentStepRequest,
    l.sellerWorkV3UrgentStepMeeting,
    l.sellerWorkV3UrgentStepWork,
    l.sellerWorkV3UrgentStepResult,
  ];

  /// Yo'nalishlar ("Fuqarolik ishlari, Ma'muriy ishlar").
  static String directionsOf(AppLocalizations l, AssignedUrgent r) => r.directions
      .map((d) {
        final area = UrgentRules.areaOf(d);
        return area != null ? WorkLabels.area(l, area) : WorkLabels.humanize(d);
      })
      .where((s) => s.isNotEmpty)
      .join(', ');

  /// Uchrashuv boshlangan payt: holat tarixidagi oxirgi `meeting_active` ga
  /// o'tish (null — noma'lum).
  static DateTime? meetingStartOf(AssignedUrgent r) {
    DateTime? start;
    for (final h in r.history) {
      final at = h.at;
      if (h.to == 'meeting_active' && at != null && (start == null || at.isAfter(start))) start = at;
    }
    return start;
  }

  /// Holat tarixida [statuses] dan biriga birinchi o'tish vaqti (null — yo'q).
  static DateTime? firstAt(AssignedUrgent r, Set<String> statuses) {
    DateTime? first;
    for (final h in r.history) {
      final at = h.at;
      if (statuses.contains(h.to) && at != null && (first == null || at.isBefore(first))) first = at;
    }
    return first;
  }

  /// So'rov yopilgan vaqt: yakunlangan — `completed_at`; bo'lmasa holat
  /// tarixidagi shu holatga o'tish, u ham bo'lmasa — `updated_at`.
  static DateTime? closedAt(AssignedUrgent r) {
    if (r.status == 'completed' && r.completedAt != null) return r.completedAt;
    return firstAt(r, {r.status}) ?? r.updatedAt;
  }

  /// Yopilgan so'rov holati: "Yakunlandi", "Bekor qilindi", "Muddati o'tdi".
  static String closedState(AppLocalizations l, AssignedUrgent r) => switch (r.status) {
    'completed' => l.sellerWorkUrgentStepDone,
    'expired' => l.sellerWorkStatusExpired,
    _ => l.sellerWorkStatusCancelled,
  };
}
