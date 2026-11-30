/// Kabinet bo'limi holatlarining yorliqlari va ohanglari.
library;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/weekly_day.dart';

/// Advokat guvohnomasi holati.
String practiceStatusLabel(AppLocalizations l, String status) => switch (status) {
  'not_submitted' => l.sellerCabinetPracticeNotSubmitted,
  'pending_review' => l.sellerCabinetPracticePending,
  'approved' => l.sellerCabinetPracticeApproved,
  'rejected' => l.sellerCabinetPracticeRejected,
  'changes_requested' => l.sellerCabinetPracticeChanges,
  _ => l.sellerCabinetStatusUnknown,
};

/// Yutuq holati.
String achievementStatusLabel(AppLocalizations l, String status) => switch (status) {
  'ai_analysis_pending' => l.sellerCabinetAchStatusAi,
  'pending_review' => l.sellerCabinetAchStatusPending,
  'approved' => l.sellerCabinetAchStatusApproved,
  'changes_requested' => l.sellerCabinetAchStatusChanges,
  'rejected' => l.sellerCabinetAchStatusRejected,
  'superseded' => l.sellerCabinetAchStatusSuperseded,
  _ => l.sellerCabinetStatusUnknown,
};

/// Tajriba holati.
String experienceStatusLabel(AppLocalizations l, String status) => switch (status) {
  'pending_review' => l.sellerCabinetExpStatusPending,
  'approved' => l.sellerCabinetExpStatusApproved,
  'rejected' => l.sellerCabinetExpStatusRejected,
  'changes_requested' => l.sellerCabinetExpStatusChanges,
  'cancelled' => l.sellerCabinetExpStatusCancelled,
  'superseded' => l.sellerCabinetExpStatusSuperseded,
  _ => l.sellerCabinetStatusUnknown,
};

/// Xizmat holati.
String serviceStatusLabel(AppLocalizations l, String status) => switch (status) {
  'active' => l.sellerCabinetServiceActive,
  'paused' => l.sellerCabinetServicePaused,
  _ => l.sellerCabinetServiceInactive,
};

/// Onboarding qadami (2026-11-21, v3 prototipidagi nomlar: "Shaxsni
/// tasdiqlash", "Xizmat sozlamalari").
String onboardingStepLabel(AppLocalizations l, String key, String serverTitle, int index, {bool advocate = true}) =>
    switch (key) {
      'profile' => l.sellerCabinetStepProfile,
      'identity' => l.sellerProfileV3StepIdentity,
      'documents' => l.sellerCabinetStepDocuments,
      'services' => l.sellerCabinetStepServices,
      // Xizmat sozlamalari — veb-kabinetda yakunlanadi.
      'pricing' => l.sellerHomeStepSetup,
      _ => serverTitle.isNotEmpty ? serverTextIn(l, serverTitle) : l.sellerCabinetStepN(index + 1),
    };

// ── v3 (2026-11-21): holat qatori (`StateBar`) — faqat ko'k / kulrang / qizil ──

/// Tekshiruv holati qatorining ohangi: rad etilgan — qizil (muvaffaqiyatsiz),
/// almashtirilgan va bekor qilingan — kulrang, qolgani (tekshiruvda,
/// tuzatish so'ralgan, tasdiqlangan) — ko'k. Yashil va sariq yo'q.
StateBarTone reviewBarTone(String status) => switch (status) {
  'rejected' => StateBarTone.danger,
  'superseded' || 'cancelled' || 'other' => StateBarTone.neutral,
  _ => StateBarTone.info,
};

/// Advokatlik staji "X yil Y oy" ko'rinishida (backend hisoblagan yillardan,
/// bo'lmasa kunlardan; "11,97" emas). null — ma'lumot yo'q.
String? practiceYearsLabel(AppLocalizations l, {num? years, num? days}) {
  final int months;
  if (years != null && years > 0) {
    months = (years * 12 + 1e-6).floor();
  } else if (days != null && days > 0) {
    months = (days / 30.4375).floor();
  } else {
    return null;
  }
  final y = months ~/ 12;
  final m = months % 12;
  if (y > 0 && m > 0) return l.sellerProfileV3YearsMonths(y, m);
  if (y > 0) return l.sellerProfileV3Years(y);
  return l.sellerProfileV3Months(m);
}

/// Haftaning qisqa nomi (0 — dushanba).
String weekdayShort(AppLocalizations l, int day) => switch (day) {
  0 => l.sellerCabinetDayShortMon,
  1 => l.sellerCabinetDayShortTue,
  2 => l.sellerCabinetDayShortWed,
  3 => l.sellerCabinetDayShortThu,
  4 => l.sellerCabinetDayShortFri,
  5 => l.sellerCabinetDayShortSat,
  _ => l.sellerCabinetDayShortSun,
};

/// Haftaning to'liq nomi (0 — dushanba).
String weekdayName(AppLocalizations l, int day) => switch (day) {
  0 => l.sellerCabinetDayMon,
  1 => l.sellerCabinetDayTue,
  2 => l.sellerCabinetDayWed,
  3 => l.sellerCabinetDayThu,
  4 => l.sellerCabinetDayFri,
  5 => l.sellerCabinetDaySat,
  _ => l.sellerCabinetDaySun,
};

/// Ish vaqtining qisqa ko'rinishi (Profil tabidagi "Ish vaqti" izohi):
/// ketma-ket, bir xil vaqtli ish kunlari bitta oraliqqa yig'iladi —
/// "Du–Ju, 09:00–18:00 · Sh, 10:00–15:00". Ish kuni yo'q bo'lsa — izoh.
String scheduleSummary(AppLocalizations l, List<WeeklyDay> weekly) {
  if (WeeklyDay.isAllDay(weekly)) return l.sellerCabinetAllDayShort;
  final days = [...weekly]..sort((a, b) => a.day.compareTo(b.day));
  final parts = <String>[];
  var i = 0;
  while (i < days.length) {
    final d = days[i];
    if (!d.enabled) {
      i++;
      continue;
    }
    var j = i;
    while (j + 1 < days.length &&
        days[j + 1].enabled &&
        days[j + 1].day == days[j].day + 1 &&
        days[j + 1].start == d.start &&
        days[j + 1].end == d.end) {
      j++;
    }
    final range = i == j ? weekdayShort(l, d.day) : '${weekdayShort(l, d.day)}–${weekdayShort(l, days[j].day)}';
    parts.add('$range, ${d.start}–${d.end}');
    i = j + 1;
  }
  return parts.isEmpty ? l.sellerProfileV3ScheduleOff : parts.join(' · ');
}
