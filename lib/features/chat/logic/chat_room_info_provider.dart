import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import '../data/chat_repository.dart';
import '../data/models/secure_room.dart';
import 'chat_access.dart';
import 'chat_rooms_controller.dart';

/// `GET /secure-chats/{roomId}` — faqat xona umumiy ro'yxatda topilmasa
/// (masalan bildirishnomadan ochilgan yangi xona). Xato — null.
final chatRoomDetailProvider = FutureProvider.autoDispose.family<SecureRoom?, String>((ref, roomId) async {
  try {
    return await ref.watch(chatRepositoryProvider).room(roomId);
  } on ApiError {
    return null;
  }
});

/// Xona sarlavhasi va holati uchun qator: avval umumiy ro'yxatdan (jonli
/// yangilanadi), ro'yxat yuklangan-u xona unda yo'q bo'lsa — tafsilotdan.
final chatRoomInfoProvider = Provider.autoDispose.family<SecureRoom?, String>((ref, roomId) {
  final found = ref.watch(chatRoomsProvider.select<({bool loaded, SecureRoom? room})>((v) {
    final rooms = v.value;
    if (rooms == null) return (loaded: false, room: null);
    for (final r in rooms) {
      if (r.id == roomId) return (loaded: true, room: r);
    }
    return (loaded: !v.isLoading, room: null);
  }));
  if (found.room != null) return found.room;
  if (!found.loaded || !ref.watch(chatAllowedProvider)) return null;
  return ref.watch(chatRoomDetailProvider(roomId)).value;
});
