// Bosh sahifa uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/features/home/data/home_repository.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';

class PreviewHomeRepository implements HomeRepository {
  @override
  Future<List<HomeOrder>> activeOrders() async => [
    HomeOrder.fromJson({
      'id': 'o-1',
      'work_id': 'MP-4821',
      'status': 'in_progress',
      'service_title': 'Ijara shartnomasini tekshirish va xulosa',
      'created_at': '2026-11-12T10:00:00Z',
      'lawyer_name': 'Dilnoza Rahimova',
      'secure_chat_room_id': 'room-1',
      'can_start_chat': true,
    }),
  ];
}

List<Override> homePreviewOverrides() => [homeRepositoryProvider.overrideWithValue(PreviewHomeRepository())];
