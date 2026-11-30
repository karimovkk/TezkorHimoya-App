import 'package:tezkor_himoya_app/core/router/redirect.dart' show sellerWebPathOf;
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Mijozlar bazasiga kirish qoidalari (sessiyadan; so'rovsiz).
abstract final class ClientAccess {
  /// Bo'lim ochiq: faqat tasdiqlangan advokat/yurist (web `PENDING_ALLOWED`
  /// da yo'q — tasdiqlanmagan hisobda so'rov ham yuborilmaydi).
  static bool open(SessionState s) => s.isSeller && !s.sellerLimited;

  /// "Mening ishlarim" sahifasi ochiq (rol siyosati `lawyer_works` ni yashirmagan).
  static bool cases(SessionState s) => open(s) && !s.policy.hides(PageIds.lawyerWorks);

  /// Maxfiy chat tugmalari chiziladi: kabinetda `secure_chat` yopiq bo'lsa — yo'q
  /// (`sellerChatsLock` qoidasi bilan bir xil).
  static bool chats(SessionState s) {
    if (!open(s)) return false;
    final seller = s.seller;
    return seller == null || seller.secureChat;
  }

  /// "Fayllarim" ochiq (rol siyosati web portaldagi `files` papkasini yopmagan) —
  /// kartadagi "Fayllar" qatori.
  static bool files(SessionState s) {
    final user = s.user;
    if (!open(s) || user == null) return false;
    final web = sellerWebPathOf(Routes.sellerFiles, user.appRole);
    return web == null || !s.policy.hidesRoute(web);
  }
}
