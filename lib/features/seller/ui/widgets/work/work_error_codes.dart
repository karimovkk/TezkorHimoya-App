import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

/// Tashqi advokat qoidalari kodlari (2026-11-21, MOBILE §6): matni umumiy —
/// `errorText` ning o'zidagi `commonErr*` (m21-pay-core) — shu yerda faqat
/// ish xatolari ro'yxatiga qo'shiladi (server matni ustidan).
const workCommonErrorCodes = [
  'external_seller_call_requires_paid_order',
  'external_seller_invite_forbidden',
  'external_seller_search_forbidden',
];

/// Advokat ishlaridagi server xato kodlari matni (`errorText(codes: ...)`).
///
/// Web: `marketplace.errors` (`useMarketError`).
Map<String, String> workErrorCodes(AppLocalizations l) => {
  for (final code in workCommonErrorCodes) code: errorTextFor(l, l.localeName, ApiError(403, code: code)),
  'assignment_not_accepting': l.sellerWorkErrAssignmentNotAccepting,
  'assignment_not_declinable': l.sellerWorkErrAssignmentNotDeclinable,
  'decline_reason_required': l.sellerWorkErrDeclineReasonRequired,
  'assignment_response_deadline_expired': l.sellerWorkErrDeadlineExpired,
  'marketplace_result_required': l.sellerWorkErrResultRequired,
  'required_checklist_incomplete': l.sellerWorkErrChecklistIncomplete,
  'active_marketplace_order_not_found': l.sellerWorkErrActiveOrderNotFound,
  'cancellation_review_already_open': l.sellerWorkErrReviewAlreadyOpen,
  'callcenter_role_required': l.sellerWorkErrCallcenterRoleRequired,
};

/// Rad javobi (403 va h.k.) matni: ma'lum kod tarjimasi, bo'lmasa server
/// matni, bo'lmasa [fallback]. Server matnlari faqat o'zbekcha keladi, shuning
/// uchun ru/en uchun `localizeServerText` orqali tarjima qilinadi.
///
/// Web: `errDetail(e) || tc("orderForbidden")` (`OrderActions.tsx`).
String workRefusalText(BuildContext context, ApiError e, String fallback) {
  // Kod `detail.code` da yoki (2026-11-21 hujjatlaridagi shakl) tepada.
  final code = e.errorCode.isNotEmpty ? e.errorCode : str(e.data['code']).trim();
  final byCode = workErrorCodes(AppLocalizations.of(context))[code];
  if (byCode != null) return byCode;
  final text = localizeServerText(e.serverText, Localizations.localeOf(context).languageCode);
  return text.isNotEmpty ? text : fallback;
}
