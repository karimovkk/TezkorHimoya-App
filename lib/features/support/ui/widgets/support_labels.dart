import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';

/// Holat nomi. Noma'lum holat — kalitning o'zi odam o'qiydigan ko'rinishda
/// (web `humanize`); xom kod ko'rsatilmaydi.
String supportStatusLabel(AppLocalizations l, String status) => switch (status) {
  'ai_handling' => l.supportStatusAiHandling,
  'waiting_operator' => l.supportStatusWaitingOperator,
  'claimed' => l.supportStatusClaimed,
  'transferred' => l.supportStatusTransferred,
  'waiting_client_confirm' => l.supportStatusWaitingConfirm,
  'reopened' => l.supportStatusReopened,
  'closed' => l.supportStatusClosed,
  'resolved' => l.supportStatusResolved,
  'cancelled' => l.supportStatusCancelled,
  'in_progress' => l.supportStatusInProgress,
  'open' => l.supportStatusOpen,
  'new' => l.supportStatusNew,
  _ => supportHumanize(status),
};

/// Kutilayotgan holatlar (operator yoki mijoz javobi).
const _waiting = {'waiting_operator', 'reopened', 'waiting_client_confirm', 'new', 'open'};

/// Jarayondagi holatlar (AI yoki operator yozmoqda).
const _active = {'ai_handling', 'claimed', 'transferred', 'in_progress'};

/// Holat ohangi (ilova qoidasi — faqat ko'k, to'q va kulrang; sariq va yashil
/// yo'q): ochiq suhbat (kutilmoqda yoki jarayonda) — ko'k, hal qilingan,
/// yakunlangan va bekor — kulrang. Holatlar belgisi bilan farqlanadi.
AppTone supportStatusTone(String status) =>
    _waiting.contains(status) || _active.contains(status) ? AppTone.info : AppTone.neutral;

/// Holat belgisi (chip ichida): kutilmoqda — qum soat, jarayonda — chat, hal
/// qilingan — "✓", yakunlangan — "✓✓".
IconData supportStatusIcon(String status) => switch (status) {
  _ when _waiting.contains(status) => AppIcons.hourglass,
  _ when _active.contains(status) => AppIcons.chatText,
  'resolved' => AppIcons.check,
  _ => SupportTicket.closedStatuses.contains(status) ? AppIcons.checks : AppIcons.dot,
};

/// Mavzu nomi: ilova tarjimasi, bo'lmasa server yorlig'i, bo'lmasa kalit.
String supportCategoryLabel(AppLocalizations l, String key, {SupportMeta? meta}) {
  final own = switch (key) {
    'general' => l.supportCategoryGeneral,
    _ when SupportMeta.hiddenCategory(key) => l.supportCategoryGeneral,
    'marketplace' => l.supportCategoryMarketplace,
    'documents' || 'document' => l.supportCategoryDocuments,
    'urgent_advokat' => l.supportCategoryUrgent,
    'account' => l.supportCategoryAccount,
    'technical' => l.supportCategoryTechnical,
    _ => '',
  };
  if (own.isNotEmpty || key.isEmpty) return own;
  final server = meta?.categoryLabel(key) ?? '';
  return server.isNotEmpty ? serverTextIn(l, server) : supportHumanize(key);
}

/// Mavzu belgisi.
IconData supportCategoryIcon(String key) => switch (key) {
  _ when SupportMeta.hiddenCategory(key) => AppIcons.chatText,
  'marketplace' => AppIcons.findLawyer,
  'documents' || 'document' => AppIcons.document,
  'urgent_advokat' => AppIcons.bolt,
  'account' => AppIcons.person,
  'technical' => AppIcons.settings,
  _ => AppIcons.chatText,
};

/// Xabar yuboruvchisining roli ('' — ko'rsatilmaydi).
String supportRoleLabel(AppLocalizations l, String role) => switch (role) {
  'operator' || 'call_center' || 'call_center_lawyer' || 'support' => l.supportRoleOperator,
  'ai' || 'assistant' || 'ai_instructor' || 'bot' => l.supportRoleAi,
  'system' => l.supportRoleSystem,
  'manager' => l.supportRoleManager,
  'admin' || 'superadmin' => l.supportRoleAdmin,
  'sales' => l.supportRoleSales,
  _ => '',
};

/// `waiting_client_confirm` → "Waiting client confirm".
String supportHumanize(String key) {
  final s = key.replaceAll(RegExp(r'[_.\-]+'), ' ').trim();
  return s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}';
}
