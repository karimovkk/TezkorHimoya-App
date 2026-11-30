import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/sos/data/models/sos_category.dart';

/// Vaziyat turining nomi.
String sosCategoryLabel(AppLocalizations l, String key) => switch (key) {
  SosCategory.arrest => l.sosCatArrest,
  SosCategory.police => l.sosCatPolice,
  SosCategory.court => l.sosCatCourt,
  SosCategory.search => l.sosCatSearch,
  SosCategory.contract => l.sosCatContract,
  _ => l.sosCatOther,
};

/// Vaziyat turining belgisi — hammasining bir rangli rasm varianti bor
/// (`AppGlyphs`): qulf (hibs), mayoq (politsiya), bolg'a (sud), ko'z (tintuv),
/// hujjat (shartnoma), xabar (boshqa).
IconData sosCategoryIcon(String key) => switch (key) {
  SosCategory.arrest => AppIcons.lock,
  SosCategory.police => AppIcons.sos,
  SosCategory.court => AppIcons.gavel,
  SosCategory.search => AppIcons.visibility,
  SosCategory.contract => AppIcons.document,
  _ => AppIcons.chat,
};

/// Murojaat holati (`GET /sos/me`, 2026-11-23) — mijozga tushunarli nom.
/// Noma'lum holat — "Jarayonda".
String sosStatusLabel(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
  'operator_ringing' || 'pending' || 'new' || 'open' || 'created' || 'queued' || 'searching' => l.sosStatusRinging,
  'assigned' || 'claimed' || 'accepted' || 'operator_claimed' => l.sosStatusAssigned,
  'on_the_way' => l.sosStatusOnTheWay,
  'arrived' => l.sosStatusArrived,
  'completed' || 'resolved' || 'closed' || 'done' => l.sosStatusDone,
  'cancelled' || 'canceled' => l.sosStatusCancelled,
  'expired' || 'missed' || 'failed' || 'rejected' => l.sosStatusClosed,
  _ => l.sosStatusInProgress,
};
