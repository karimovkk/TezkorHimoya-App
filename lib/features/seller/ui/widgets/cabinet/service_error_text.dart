import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_error.dart';

/// Xizmat xatosi uchun matn (web `sellerServices.errors`).
String serviceErrorText(BuildContext context, ServiceError e) {
  final l = AppLocalizations.of(context);
  return switch (e.kind) {
    ServiceErrorKind.setup => l.sellerServicesV3SetupText,
    ServiceErrorKind.advocateOnly => l.sellerCabinetErrAdvocateOnly,
    ServiceErrorKind.pendingAccount => l.sellerCabinetErrPendingAccount,
    ServiceErrorKind.forbidden => l.commonForbidden,
    ServiceErrorKind.notFound => l.sellerCabinetErrNotFound,
    // Qoidalar ilovaning o'zida qabul qilinadi.
    ServiceErrorKind.rulesRequired => l.sellerServicesV3ErrRules,
    ServiceErrorKind.contact || ServiceErrorKind.other => errorText(context, e.error),
  };
}
