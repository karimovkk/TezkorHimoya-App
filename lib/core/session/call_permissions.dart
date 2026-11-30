import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_controller.dart';

/// Qo'ng'iroq va uchrashuv huquqlari — chat va «Uchrashuvlar» bo'limi uchun
/// umumiy qoida (2026-11-23, w2-meetings; avval `features/chat/logic/chat_access.dart`
/// ichida edi — chat bu yerdan oladi, xatti-harakati o'zgarmagan).
///
/// Web: `canMakeCalls` (`lib/auth.tsx`) — `meetings.manage` ruxsati yoki
/// call-center roli; tasdiqlanmagan sotuvchiga `PortalShell` «Uchrashuvlar»
/// sahifasini yopadi (`PENDING_ALLOWED`).

/// Qo'ng'iroq BOSHLASH (uchrashuv yaratish) huquqi: backend `meetings.manage`
/// ruxsati yoki call-center roli (web `canMakeCalls`). Qolganlar faqat
/// qo'shila oladi. Advokat/yurist uchun kabinetdagi `available_actions.calls`
/// ham kerak (kabinet yuklanmagan bo'lsa — tasdiqlanganmi).
bool canStartCallsFor(SessionState s) {
  final u = s.user;
  if (!s.isSignedIn || u == null) return false;
  final roles = [u.role, ...u.roles].map((r) => r.trim().toLowerCase());
  final allowed = u.can('meetings.manage') || roles.any((r) => r.contains('call_center'));
  if (!allowed) return false;
  if (u.isSeller) return s.seller?.calls ?? !s.sellerLimited;
  return true;
}

/// «Uchrashuvlar» bo'limi (advokat/yurist) ochiqmi: hisob tasdiqlangan va
/// `meetings.manage` ruxsati yoki kabinetdagi `available_actions.calls`.
/// Tasdiqlanmagan sotuvchida va mijozda — yopiq (uchrashuvga taklif bilan
/// qo'shilish — `MeetingJoinScreen` — hamma rolga ochiq, bu qoidaga bog'liq
/// emas). Kabinet hali yuklanmagan bo'lsa — tasdiqlangan hisobga ochiq.
bool meetingsOpenFor(SessionState s) {
  final u = s.user;
  if (!s.isSignedIn || u == null || !u.isSeller) return false;
  if (s.sellerLimited) return false;
  return u.can('meetings.manage') || (s.seller?.calls ?? true);
}

/// [canStartCallsFor] joriy sessiya uchun.
final callHostAllowedProvider = Provider<bool>((ref) => canStartCallsFor(ref.watch(sessionProvider)));

/// [meetingsOpenFor] joriy sessiya uchun.
final meetingsOpenProvider = Provider<bool>((ref) => meetingsOpenFor(ref.watch(sessionProvider)));
