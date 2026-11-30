import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/chat_order_lock.dart';
import 'chat_order_lock_provider.dart';

// Qo'ng'iroq boshlash huquqi endi yadroda ([canStartCallsFor] — «Uchrashuvlar»
// bilan umumiy, 2026-11-23); chatni import qilganlar uchun shu yerdan ham.
export 'package:tezkor_himoya_app/core/session/call_permissions.dart' show canStartCallsFor;

/// Xabarlar bo'limi ochiqmi.
///
/// Mijoz uchun doim ochiq. Advokat/yurist uchun kabinetdagi
/// `available_actions.secure_chat`; kabinet hali yuklanmagan bo'lsa yoki
/// kalit bo'lmasa — `!limited_access` (tasdiqlanmagan sotuvchiga yopiq).
bool chatAllowedFor(SessionState s) {
  final u = s.user;
  if (!s.isSignedIn || u == null) return false;
  if (!u.isSeller) return true;
  return s.seller?.secureChat ?? !s.sellerLimited;
}

final chatAllowedProvider = Provider<bool>((ref) => chatAllowedFor(ref.watch(sessionProvider)));

/// Chat xonasi va unga bog'liq buyurtma. [orderId] — oddiy buyurtma xonasi
/// (`room.order_id`); Tezkor advokat va boshqa xonalarda — ''.
typedef ChatCallRoom = ({String roomId, String orderId});

/// Shu xonada qo'ng'iroq BOSHLASH huquqi (xonaga qarab, 2026-11-23 — egasi:
/// mijoz buyurtmadan keyin advokat bilan video va audio qo'ng'iroq qila
/// olishi):
/// - backend shu xonada qo'ng'iroqni rad etgan ([refused] — 402/403,
///   `callRefusalsProvider`) — hech kimga tugma yo'q;
/// - xodim va `meetings.manage` li hisob — avvalgidek [canStartCallsFor]
///   (har qanday xonada);
/// - advokat/yurist (tashqi advokat, MOBILE §6: `meetings.manage` endi
///   berilmaydi) — faqat rasmiylashtirilgan, faol buyurtmaning xonasida: xabarlar
///   ochiq ([chatAllowedFor]), buyurtmaning qo'ng'iroq holati [CallGate.ok]
///   (rasmiylashtirilgan, `can_create_call`, yopilmagan), qulf qo'ng'iroqqa ruxsat
///   beradi va chat faqat o'qish uchun emas. Qo'ng'iroq faqat shu buyurtma
///   mijozi bilan (taklif ro'yxatini `ChatRoomController` cheklaydi). Tezkor va
///   hujjat xonalari bunga kirmaydi ([orderId] bo'sh — backend savoli 19);
/// - mijoz — faqat o'z buyurtmasining xonasida ([orderId]; `GET
///   /marketplace/me/orders/{id}` faqat o'z buyurtmasini qaytaradi — [lock]
///   shundan): qulf yuklangan, qo'ng'iroq ruxsat etilgan (`calls_allowed`, bo'lmasa
///   buyurtma yopilmagan) va chat faqat o'qish uchun emas. [gate] — buyurtmaning
///   qo'ng'iroq holati ([OrderCallFacts.gate]: rasmiylashtirish, `can_create_call`):
///   ma'lum bo'lsa — faqat [CallGate.ok].
///
/// Web'da mijoz qo'ng'iroqni buyurtma sahifasidan boshlaydi (`ContactAdvocate`);
/// ilovada chatdan ham — o'sha backend yo'li (`POST /secure-chats/{room}/calls`),
/// rad etilsa tugma yo'qoladi.
bool canStartCallsInRoom(
  SessionState s, {
  String orderId = '',
  ChatOrderLock? lock,
  CallGate? gate,
  bool refused = false,
}) {
  if (refused) return false;
  if (canStartCallsFor(s)) return true;
  if (!s.isSignedIn || orderId.trim().isEmpty) return false;
  if (s.isSeller) {
    if (!chatAllowedFor(s)) return false;
    return gate == CallGate.ok && lock != null && lock.callsAllowed && !lock.chatReadOnly;
  }
  if (!s.isClient) return false;
  if (gate != null && gate != CallGate.ok) return false;
  return lock != null && lock.callsAllowed && !lock.chatReadOnly;
}

/// [canStartCallsInRoom] chat xonasi uchun: rad etilganlar ro'yxati va
/// buyurtma qulfi (`chatOrderLockProvider` — chat sahifasi o'qiydigan o'sha
/// nusxa, qo'shimcha so'rov yo'q; mijoz va advokatning buyurtma xonasida o'qiladi).
final chatRoomCanStartCallsProvider = Provider.autoDispose.family<bool, ChatCallRoom>((ref, room) {
  final s = ref.watch(sessionProvider);
  final refused = ref.watch(callRefusalsProvider.select((r) => r.contains(room.roomId)));
  final orderId = room.orderId.trim();
  final needsLock = !refused && !canStartCallsFor(s) && (s.isClient || s.isSeller) && orderId.isNotEmpty;
  final lock = needsLock ? ref.watch(chatOrderLockProvider((orderId: orderId, roomId: room.roomId))).value : null;
  return canStartCallsInRoom(s, orderId: orderId, lock: lock, gate: lock?.callGate, refused: refused);
});
