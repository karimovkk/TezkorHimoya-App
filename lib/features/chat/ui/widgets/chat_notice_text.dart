import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

import '../../logic/chat_notice.dart';
import '../../logic/chat_text.dart';
import '../../logic/upload_problem.dart';

/// Fayl rad etilish sababi matni.
String uploadProblemText(AppLocalizations l, UploadProblem p) => switch (p.kind) {
      UploadProblemKind.type => l.chatAttachType,
      UploadProblemKind.size => l.chatAttachTooBig(p.mb),
      UploadProblemKind.quota => l.chatAttachQuota(formatFileSize(p.quotaBytes), formatFileSize(p.usedBytes)),
      UploadProblemKind.broken => l.chatAttachBroken,
    };

/// Controller xabari → SnackBar matni. Server matni (o'zbekcha) ru/en uchun
/// tarjima qilinadi; kod ko'rinishidagi matn ko'rsatilmaydi.
String chatNoticeText(AppLocalizations l, String lang, ChatNotice n) {
  String server(String fallback) {
    final d = n.detail.trim();
    return d.isEmpty || ApiError.isCodeLike(d) ? fallback : localizeServerText(d, lang);
  }

  return switch (n.kind) {
    ChatNoticeKind.sendFailed => server(l.chatWsSendFailed),
    ChatNoticeKind.forbidden => server(l.chatWsForbidden),
    ChatNoticeKind.finished => l.chatFinished,
    ChatNoticeKind.sessionExpired => l.chatWsSessionExpired,
    ChatNoticeKind.contactBlocked => l.commonContactBlocked,
    ChatNoticeKind.attachFailed => l.chatAttachFailed,
    ChatNoticeKind.attachRefused => n.upload == null ? l.chatAttachFailed : uploadProblemText(l, n.upload!),
  };
}
