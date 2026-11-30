import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';

/// "Yutuqlar" va "Tajriba" sahifalarining fonsiz bir rangli gliflari
/// (`assets/images/glyphs/`, "Xizmatlar" uslubi). `merit_inquiry.png` —
/// surishtiruv lupasi, shu bo'lim uchun kod bilan chizilgan (2026-11-24).
abstract final class MeritGlyphs {
  static const _g = 'assets/images/glyphs';

  static const trophy = '$_g/trophy.png';
  static const medal = '$_g/medal.png';
  static const briefcase = '$_g/briefcase.png';
  static const organization = '$_g/organization.png';
  static const document = '$_g/document.png';
  static const gallery = '$_g/gallery.png';
  static const upload = '$_g/upload.png';
  static const calendar = '$_g/calendar.png';
  static const shieldCheck = '$_g/shield_check.png';
  static const shieldWarning = '$_g/shield_warning.png';
  static const ai = '$_g/ai.png';
  static const lightbulb = '$_g/lightbulb.png';
  static const lock = '$_g/lock.png';
  static const trendingUp = '$_g/trending_up.png';
  static const history = '$_g/history.png';
  static const tag = '$_g/tag.png';
  static const person = '$_g/person.png';
  static const personAdd = '$_g/person_add.png';
  static const send = '$_g/send.png';
  static const visibility = '$_g/visibility.png';
  static const checklist = '$_g/checklist.png';
  static const done = '$_g/done_badge.png';
  static const scales = '$_g/scales.png';

  /// Ish bosqichi (web `STAGE_ICON`): tergovgacha tekshiruv — hujjat va
  /// qalqon, surishtiruv — lupa, dastlabki tergov — ro'yxat, sud — bolg'a;
  /// noma'lum bosqich — tarozi.
  static String stage(String value) => switch (value) {
    'pre_investigation' => '$_g/policy.png',
    'inquiry' => '$_g/merit_inquiry.png',
    'preliminary_investigation' => checklist,
    'court' => '$_g/gavel.png',
    _ => scales,
  };

  /// Natija (web `RESULT_ICON`): to'liq — "✓" doira, qisman — o'sish.
  static String result(String value) => value == 'partial' ? trendingUp : done;

  /// Dalil fayli turi bo'yicha: rasm yoki hujjat.
  static String file(String name) {
    final lower = name.toLowerCase();
    const images = ['.png', '.jpg', '.jpeg', '.webp', '.heic'];
    return images.any(lower.endsWith) ? gallery : document;
  }
}

/// Tekshiruv holatining ko'rinishi (holat qatori — `StateBar`): belgi, nom,
/// qisqa izoh va ohang (ko'k / kulrang / qizil — yashil va sariq yo'q).
typedef MeritStatusLook = ({IconData icon, String title, String note, StateBarTone tone});

/// Yutuq holati qatori.
MeritStatusLook achievementStatusLook(AppLocalizations l, String status) => (
  icon: switch (status) {
    'approved' => AppIcons.sealCheckFill,
    'ai_analysis_pending' || 'pending_review' => AppIcons.hourglass,
    'changes_requested' => AppIcons.editNote,
    'rejected' => AppIcons.cancel,
    'superseded' => AppIcons.history,
    _ => AppIcons.info,
  },
  title: achievementStatusLabel(l, status),
  note: switch (status) {
    'approved' => l.sellerProfileV3AchApprovedText,
    'ai_analysis_pending' || 'pending_review' => l.sellerProfileV3ReviewPendingText,
    'changes_requested' => l.sellerProfileV3ChangesText,
    'rejected' => l.sellerProfileV3RejectedText,
    _ => '',
  },
  tone: reviewBarTone(status),
);
