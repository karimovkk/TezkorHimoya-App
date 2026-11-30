import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Tezkor advokat so'rovlari uchun qoidalar.
///
/// Web: `UrgentAssignedPanel.tsx` (`ATTENTION_RANK`, `joinable`,
/// `isUpcoming`), `SecureChat.tsx` (`urgentFinished`), `lib/urgentStage.ts`.
abstract final class UrgentRules {
  static const _rank = {'meeting_active': 0, 'scheduled': 1, 'claimed': 2, 'in_progress': 2, 'open_pool': 3};
  static const _rankUnknown = 5;
  static const rankDone = 9;
  static const doneStatuses = {'completed', 'cancelled', 'expired'};

  static int attentionRank(String status) => _rank[status] ?? (doneStatuses.contains(status) ? rankDone : _rankUnknown);

  /// Diqqat tartibi: jonli uchrashuv, rejalashtirilgan, ishda, navbatda,
  /// noma'lum, yakunlangan. Bir xil darajada — eng yaqin vaqt, keyin eng yangi.
  static List<AssignedUrgent> sorted(List<AssignedUrgent> items) {
    final list = [...items];
    int made(AssignedUrgent r) => r.createdAt?.millisecondsSinceEpoch ?? 0;
    list.sort((a, b) {
      final ra = attentionRank(a.status);
      final rb = attentionRank(b.status);
      if (ra != rb) return ra - rb;
      if (ra < rankDone) {
        final ta = a.scheduledAt;
        final tb = b.scheduledAt;
        if ((ta == null) != (tb == null)) return ta == null ? 1 : -1;
        if (ta != null && tb != null && ta != tb) return ta.compareTo(tb);
      }
      return made(b) - made(a);
    });
    return list;
  }

  /// Uchrashuvga kirish mumkin: qo'ng'iroq va xona id lari bor.
  static bool joinable(AssignedUrgent r) => r.callId.isNotEmpty && r.secureChatRoomId.isNotEmpty;

  /// Kelgusi uchrashuv (vaqt bor va hali o'tmagan holat).
  static bool upcoming(AssignedUrgent r) =>
      r.scheduledAt != null && (r.status == 'scheduled' || r.status == 'meeting_active');

  /// Yozuv yakunlangan (`lifecycle.final_statuses`, bo'lmasa `completed`).
  static bool finished(AssignedUrgent r) {
    if (r.status.isEmpty) return false;
    return r.finalStatuses.isNotEmpty ? r.finalStatuses.contains(r.status) : r.status == 'completed';
  }

  /// Chatni yakunlash mumkinmi (advokat; xona bor va yozuv yakunlanmagan).
  static bool canCompleteChat(AssignedUrgent r) => r.secureChatRoomId.isNotEmpty && !finished(r);

  /// Ro'yxat bosqichi: `active`, `completed`, `cancelled`.
  static String stage(AssignedUrgent r) {
    if (r.status == 'completed') return 'completed';
    if (r.status == 'cancelled' || r.status == 'expired') return 'cancelled';
    return 'active';
  }

  /// Uchrashuv turi: ekspress va YTH oqimlari audio.
  static String callType(AssignedUrgent r) => r.callChannel == 'audio' ? 'audio' : 'video';

  /// Mijoz yo'nalishi (o'zbekcha slug) → amaliyot sohasi kaliti.
  static const directionArea = {
    'jinoiy': 'criminal',
    'fuqarolik': 'civil',
    'oila': 'family',
    'mehnat': 'labor',
    'mamuriy': 'administrative',
    'iqtisodiy': 'economic',
    'soliq': 'tax',
  };

  /// Slug → soha kaliti (apostrof olib tashlanadi); topilmasa null.
  static String? areaOf(String slug) => directionArea[slug.trim().toLowerCase().replaceAll(RegExp("[‘’'`]"), '')];

  /// Filtrdagi xizmat turlari (web `UrgentAssignedPanel` — `KINDS`).
  static const kinds = [
    'video_consultation',
    'express_video_consultation',
    'traffic_accident_consultation',
    'chat_consultation',
    'second_opinion_single',
    'second_opinion_group',
  ];

  /// Kim olgan (web `ownerOf`): `free` — hech kim, `mine` — shu advokat,
  /// `others` — boshqa advokat.
  static String owner(AssignedUrgent r, String me) {
    // Ikkinchi fikr guruhi (2–4 advokat, 2026-11-27): guruhdagi har advokat uchun ham — "meniki".
    if (me.isNotEmpty && r.groupLawyers.any((g) => g.id == me)) return 'mine';
    final taker = r.claimedByUserId.isNotEmpty ? r.claimedByUserId : r.assignedLawyerUserId;
    if (taker.isEmpty) return 'free';
    return me.isNotEmpty && (r.claimedByUserId == me || r.assignedLawyerUserId == me) ? 'mine' : 'others';
  }

  /// Qidiruv (web): mijoz, ISH raqami, ehtiyoj, xizmat nomi va turi.
  static bool matches(AssignedUrgent r, String kindLabel, String query) =>
      workMatches([r.clientName, r.workId, r.need, r.serviceTitle, kindLabel].join(' '), query);
}
