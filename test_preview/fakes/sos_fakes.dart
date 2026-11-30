// Shoshilinch yordam (SOS) ko'rinishi uchun soxta holat: sahifa faqat
// ma'lumot va ishonch telefoni; "Murojaatlarim" — tayyor ro'yxat (tarmoq yo'q).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/features/sos/data/models/sos_request.dart';
import 'package:tezkor_himoya_app/features/sos/logic/sos_history_controller.dart';

/// [history] — "Murojaatlarim" (`GET /sos/me`; standart bo'sh — sarlavhada
/// tugma yo'q). Ko'rinishda tarmoqqa so'rov ketmaydi.
List<Override> sosPreviewOverrides([List<SosRequest> history = const []]) => [
  sosHistoryProvider.overrideWith(() => PreviewSosHistory(history)),
];

/// "Murojaatlarim" — tayyor ro'yxat.
class PreviewSosHistory extends SosHistoryController {
  PreviewSosHistory(this.items);

  final List<SosRequest> items;

  @override
  Future<List<SosRequest>> build() async => items;

  @override
  Future<void> reload() async {}
}

/// Ko'rinish uchun murojaatlar: faol (advokat yo'lda, chat bor), operator
/// chaqirilmoqda va yakunlangan.
final previewSosHistory = [
  SosRequest.fromJson(const {
    'id': 'sos-3',
    'status': 'on_the_way',
    'category': 'arrest',
    'chat_room_id': 'room-sos-3',
    'operator': {'name': 'Dilshod Karimov'},
    'created_at': '2026-11-23T09:05:00Z',
  }),
  SosRequest.fromJson(const {
    'id': 'sos-2',
    'status': 'operator_ringing',
    'category': 'police',
    'created_at': '2026-11-23T08:40:00Z',
  }),
  SosRequest.fromJson(const {
    'id': 'sos-1',
    'status': 'completed',
    'category': 'contract',
    'chat_room_id': 'room-sos-1',
    'created_at': '2026-11-20T14:10:00Z',
  }),
];
