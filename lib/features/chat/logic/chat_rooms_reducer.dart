import 'package:tezkor_himoya_app/core/network/json_read.dart';

import '../data/models/secure_room.dart';
import 'chat_text.dart';

/// Xonalar ro'yxatini o'zgartiruvchi sof funksiyalar (web
/// `components/chat/messenger/rooms.ts`). Controller ularni socket
/// hodisalariga qo'llaydi; testlar ham shu yerdan tekshiradi.

/// Eng yangi faollik tepada. Teng vaqtlilar o'z tartibini saqlaydi
/// (barqaror saralash), vaqti yo'q xonalar pastda.
List<SecureRoom> sortRooms(Iterable<SecureRoom> rooms) {
  final list = rooms.toList();
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  indexed.sort((a, b) {
    final ta = a.$2.stamp?.millisecondsSinceEpoch ?? 0;
    final tb = b.$2.stamp?.millisecondsSinceEpoch ?? 0;
    if (ta != tb) return tb.compareTo(ta);
    return a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// `/ws/users/me` dagi `secure_chat.*` hodisasi: xona id'si, xabar va xona
/// qatori — kadrning o'zida yoki `data` ichida (`room_id`, `message`, `room`;
/// yo'g'i — null). Xonalar ro'yxati ham, ochiq xona ham shu bilan o'qiydi.
({String roomId, Map<String, dynamic>? message, Map<String, dynamic>? room}) secureChatEventOf(Map<String, dynamic> e) {
  final data = dict(e['data']);
  Map<String, dynamic>? mapOf(String key) => e[key] is Map ? dict(e[key]) : (data[key] is Map ? dict(data[key]) : null);
  return (roomId: str(e['room_id'] ?? data['room_id']).trim(), message: mapOf('message'), room: mapOf('room'));
}

/// Pastki menyu belgisi: hamma xonalarning o'qilmaganlari yig'indisi.
int totalUnread(Iterable<SecureRoom> rooms) => rooms.fold(0, (sum, r) => sum + r.unreadBadge);

/// Xona o'qildi (o'zgarish bo'lmasa — o'sha ro'yxat qaytadi).
List<SecureRoom> markRoomRead(List<SecureRoom> rooms, String roomId) {
  if (!rooms.any((r) => r.id == roomId && (r.unreadCount > 0 || r.hasUnread))) return rooms;
  return [for (final r in rooms) r.id == roomId ? r.copyWith(unreadCount: 0, hasUnread: false) : r];
}

/// `secure_chat.read_only`: xona faqat o'qish uchun.
List<SecureRoom> markRoomReadOnly(List<SecureRoom> rooms, String roomId) {
  if (!rooms.any((r) => r.id == roomId && !r.readOnly)) return rooms;
  return [for (final r in rooms) r.id == roomId ? r.copyWith(readOnly: true) : r];
}

/// Xona ro'yxatdan olib tashlanadi (chat o'chirildi). Yo'q bo'lsa — o'sha ro'yxat.
List<SecureRoom> withoutRoom(List<SecureRoom> rooms, String roomId) {
  if (!rooms.any((r) => r.id == roomId)) return rooms;
  return [
    for (final r in rooms)
      if (r.id != roomId) r,
  ];
}

/// Xonaning avtomatik o'chirish muddati yangilanadi (o'zgarish bo'lmasa — o'sha ro'yxat).
List<SecureRoom> setRoomAutoDelete(List<SecureRoom> rooms, String roomId, int hours) {
  if (!rooms.any((r) => r.id == roomId && r.autoDeleteHours != hours)) return rooms;
  return [for (final r in rooms) r.id == roomId ? r.copyWith(autoDeleteHours: hours) : r];
}

/// Xonaga xabar keldi (`secure_chat.message_created` yoki xona socketi).
///
/// - Xona tepaga chiqadi, oxirgi xabari yangilanadi.
/// - Boshqa odamniki bo'lsa va xona ochiq bo'lmasa — o'qilmagan +1 (har
///   xabar id'si bir marta; [counted] shuni eslab qoladi).
/// - [room] berilgan bo'lsa, uning maydonlari olinadi (hisoblash yo'q).
/// - Eski `reaction` yozuvi xabar emas — hech narsa o'zgarmaydi.
///
/// null — o'zgarish yo'q. `unknownRoom` — ro'yxatda yo'q xona (ro'yxatni
/// qayta yuklash kerak).
({List<SecureRoom> rooms, bool unknownRoom})? applyRoomMessage({
  required List<SecureRoom> rooms,
  required String roomId,
  required Map<String, dynamic> message,
  Map<String, dynamic>? room,
  required String me,
  required String openRoom,
  required Set<String> counted,
}) {
  if (roomId.isEmpty) return null;
  final type = str(message['message_type']);
  if (room == null && (isLegacyReaction(type) || isHiddenNotice(type, str(message['content'])))) return null;
  SecureRoom? cur;
  for (final r in rooms) {
    if (r.id == roomId) {
      cur = r;
      break;
    }
  }
  final Map<String, dynamic> patch = room != null
      ? {...room, 'id': room['id'] ?? roomId}
      : {
          'id': roomId,
          'updated_at': message['created_at'],
          'last_message_at': message['created_at'],
          'last_message': message,
        };
  final next = cur != null ? cur.merge(patch) : SecureRoom.fromJson(patch);
  if (next.id.isEmpty) return null;
  final sender = str(message['sender_user_id'] ?? message['sender_id']);
  final isMine = (me.isNotEmpty && sender == me) || message['is_mine'] == true;
  final id = str(message['id']);
  var updated = next;
  if (roomId == openRoom) {
    updated = next.copyWith(unreadCount: 0, hasUnread: false);
  } else if (room == null && !isMine && id.isNotEmpty && !counted.contains(id)) {
    counted.add(id);
    updated = next.copyWith(unreadCount: (cur?.unreadCount ?? 0) + 1, hasUnread: true);
  }
  final last = updated.lastMessage;
  if (isMine && last != null) updated = updated.copyWith(lastMessage: last.copyWith(isMine: true));
  return (rooms: sortRooms([updated, ...rooms.where((r) => r.id != roomId)]), unknownRoom: cur == null);
}
