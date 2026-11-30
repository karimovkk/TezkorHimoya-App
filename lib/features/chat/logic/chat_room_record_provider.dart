import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import '../data/chat_repository.dart';
import '../data/models/chat_urgent_record.dart';
import 'chat_urgent_records_controller.dart';

/// Xona tegishli bo'lgan Tezkor advokat yozuvi (umumiy ro'yxatdan);
/// null — oddiy xona (buyurtma, ish yoki boshqa).
final chatRoomRecordProvider = Provider.autoDispose.family<ChatUrgentRecord?, String>(
  (ref, roomId) => ref.watch(chatUrgentRecordsProvider.select((v) => v.value?[roomId])),
);

/// Yozuvning o'zi: `GET /urgent-advokat/requests/{id}`. Ro'yxat javoblarida
/// `lifecycle` va baholash oynasi bo'lmasligi mumkin — ish tugagani aniq shu
/// yerdan bilinadi. Xato — null (chat ro'yxatdagi yozuv bilan ishlayveradi).
final chatRecordDetailProvider = FutureProvider.autoDispose.family<ChatUrgentRecord?, String>((ref, recordId) async {
  try {
    return await ref.watch(chatRepositoryProvider).urgentRecord(recordId);
  } on ApiError {
    return null;
  }
});
