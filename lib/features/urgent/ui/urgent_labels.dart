import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_names.dart';

/// Tezkor advokat ekranlari uchun tarjima qilingan nomlar (belgilar —
/// `UrgentGlyphs`, sohalar — `UrgentAreas`).
///
/// Backend nomlari faqat o'zbekcha keladi, shuning uchun ma'lum kalitlar
/// ilova tarjimasi bilan, noma'lumlari backend nomi bilan ko'rsatiladi.
/// Rangli holat chiplari yo'q: holat ish kartasidagi qadamlar va holat
/// qatorida (ko'k, to'q, kulrang).
abstract final class UrgentLabels {
  /// `snake_case` → "Snake case" (noma'lum holat/slug uchun).
  static String humanize(String raw) => UrgentNames.humanize(raw);

  /// Xizmat turi nomi ([UrgentNames.kind]).
  static String kind(AppLocalizations l, String key, [String fallback = '']) => UrgentNames.kind(l, key, fallback);

  static String status(AppLocalizations l, String status) => switch (status) {
    'open_pool' => l.urgentStatusOpenPool,
    'claimed' => l.urgentStatusClaimed,
    'scheduled' => l.urgentStatusScheduled,
    'in_progress' => l.urgentStatusInProgress,
    'meeting_active' => l.urgentStatusMeetingActive,
    'completed' => l.urgentStatusCompleted,
    'cancelled' => l.urgentStatusCancelled,
    'expired' => l.urgentStatusExpired,
    _ => humanize(status),
  };

  /// Tafsilot sahifasidagi holat sarlavhasi (do'stona gap).
  static String headline(AppLocalizations l, String s) => switch (s) {
    'open_pool' => l.urgentHeadOpenPool,
    'claimed' => l.urgentHeadClaimed,
    'scheduled' => l.urgentHeadScheduled,
    'in_progress' => l.urgentHeadInProgress,
    'meeting_active' => l.urgentHeadMeeting,
    'completed' => l.urgentHeadCompleted,
    'cancelled' => l.urgentHeadCancelled,
    'expired' => l.urgentHeadExpired,
    _ => status(l, s),
  };

  /// Jarayon bosqichi: 1 yuborildi, 2 qabul qilindi, 3 konsultatsiya,
  /// 4 yakunlandi; 0 — bekor qilingan yoki muddati o'tgan ([UrgentNames.step]).
  static int step(String status) => UrgentNames.step(status);

  /// Ish kartasidagi qisqa qadam nomlari (2026-11-20): So'rov · Advokat ·
  /// Jarayonda · Natija — 320 pt va katta matnda ham kichraymay o'qiladi.
  /// Live Activity o'z `urgentStep*` nomlarida qoladi.
  static List<String> trackLabels(AppLocalizations l) => [
    l.urgentTrackRequest,
    l.urgentTrackLawyer,
    l.urgentTrackWork,
    l.urgentTrackResult,
  ];

  /// Kuzatuvning ekran o'quvchi yozuvi: "3/4 · Uchrashuv boshlandi".
  static String trackSemantics(AppLocalizations l, String status) =>
      '${l.ordersStepCount(step(status))} · ${headline(l, status)}';

  /// Advokatlar guruhi (ikkinchi fikr guruhi yoki bir nechta advokat).
  static bool isPanel(UrgentRequest r) =>
      r.serviceKind == UrgentKinds.secondGroup || r.groupLawyers.where((p) => p.name.isNotEmpty).length > 1;

  /// Ish kartasidagi advokat ('' — hali tayinlanmagan): navbatchi advokat
  /// ismi; guruhda — birinchisi va "+N" (hamma ism so'rov tafsilotlarida).
  /// "+N" ism bilan bo'linmas bo'shliq orqali: qatorda yolg'iz qolmaydi va
  /// avatar bosh harflari ismdan olinadi.
  static String cardLawyer(UrgentRequest r) {
    final panel = [
      for (final p in r.groupLawyers)
        if (p.name.isNotEmpty) p.name,
    ];
    if (panel.length > 1) return '${panel.first} +${panel.length - 1}';
    if (r.assignedLawyerName.isNotEmpty) return r.assignedLawyerName;
    return panel.isEmpty ? '' : panel.first;
  }

  /// Ish kartasi yozuvlari: "ISH", "Navbatchi advokat" (guruhda —
  /// "Advokatlar"), "Tayinlanmoqda", "Nusxa olish".
  static CaseLabels caseLabels(AppLocalizations l, UrgentRequest r) => CaseLabels(
    caseLabel: l.ordersCase,
    specialist: isPanel(r) ? l.urgentCardLawyers : l.urgentOnDutyLawyer,
    assigning: l.ordersCaseAssigning,
    copy: l.commonCopy,
  );

  static String channel(AppLocalizations l, String channel) => switch (channel) {
    UrgentChannels.video => l.urgentChVideo,
    UrgentChannels.chat => l.urgentChChat,
    UrgentChannels.audio => l.urgentChAudio,
    _ => humanize(channel),
  };

  static String callState(AppLocalizations l, String state) => switch (state) {
    'calling' => l.urgentCallCalling,
    'active' => l.urgentCallActive,
    'ended' => l.urgentCallEnded,
    _ => humanize(state),
  };
}
