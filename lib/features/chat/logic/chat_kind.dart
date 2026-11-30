import '../data/models/chat_urgent_record.dart';
import '../data/models/secure_room.dart';

/// Xona qaysi ishga tegishli — ro'yxat filtri uchun (web `ChatList` `kindOf`).
enum ChatKind {
  /// Tezkor advokat yozuvi bor.
  urgent,

  /// Marketplace buyurtmasi (`order_id`).
  order,

  /// Ish (`case_id`).
  legalCase,
  other,
}

/// Tartib: Tezkor advokat yozuvi, buyurtma, ish, boshqa.
ChatKind chatKindOf(SecureRoom room, Map<String, ChatUrgentRecord> records) {
  if (records.containsKey(room.id)) return ChatKind.urgent;
  if (room.orderId != null) return ChatKind.order;
  if (room.caseId != null) return ChatKind.legalCase;
  return ChatKind.other;
}
