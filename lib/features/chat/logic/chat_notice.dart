import 'upload_problem.dart';

enum ChatNoticeKind {
  /// Xabar yuborilmadi (umumiy).
  sendFailed,

  /// Socket 403 yoki REST 403: bu chatga yozish mumkin emas.
  forbidden,

  /// 409: chat yakunlangan.
  finished,

  /// Socket 401 dan keyin tokenni yangilab bo'lmadi.
  sessionExpired,

  /// Server kontakt ma'lumotini blokladi (`platform_contact_blocked`).
  contactBlocked,

  /// Fayl yuborilmadi (umumiy).
  attachFailed,

  /// Fayl rad etildi (tur, hajm, joy, shikast) — [ChatNotice.upload].
  attachRefused,
}

/// Controllerdan ekranga bir martalik xabar (SnackBar). Har biri yangi
/// obyekt, shuning uchun ekran `select` bilan o'zgarishni sezadi.
class ChatNotice {
  ChatNotice(this.kind, {this.detail = '', this.upload});

  final ChatNoticeKind kind;

  /// Server matni (o'zbekcha) yoki kontakt blokidagi `filtered_preview`.
  final String detail;
  final UploadProblem? upload;
}
