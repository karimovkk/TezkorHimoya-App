import 'dart:math';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Bildirishnomalar HTTP chaqiruvlari (faqat [ApiClient] orqali).
class NotificationsApi {
  NotificationsApi(this._api);

  final ApiClient _api;

  /// `GET /notifications?category=&unread_only=true&limit=1..100&offset=`.
  /// `limit`/`offset` xom qatorlarni sanaydi (kanal nusxalari ham).
  Future<dynamic> list({String? category, bool unreadOnly = false, int limit = 20, int offset = 0}) => _api.get(
    '/notifications',
    query: {
      'category': category,
      if (unreadOnly) 'unread_only': 'true',
      'limit': limit.clamp(1, 100),
      'offset': max(0, offset),
    },
  );

  /// `POST /notifications/{id}/read` — bitta qator.
  Future<void> markRead(String id) => _api.post('/notifications/${Uri.encodeComponent(id)}/read');

  /// `POST /notifications/read-all` — faqat filtrsiz ko'rinishda.
  Future<void> readAll() => _api.post('/notifications/read-all');

  /// `GET /notifications/categories` — bo'limlar bo'yicha o'qilmaganlar.
  Future<dynamic> categories() => _api.get('/notifications/categories');

  /// `GET /notifications/preferences`.
  Future<dynamic> preferences() => _api.get('/notifications/preferences');

  /// `PUT /notifications/preferences` — qisman: faqat o'zgargan kalit.
  Future<void> updatePreferences(Map<String, bool> patch) => _api.put('/notifications/preferences', body: patch);

  /// `POST /telegram/link/start {}` — bir martalik Telegram havolasi (10 daqiqa).
  /// Faqat foydalanuvchi «Ulash»ni bosganda chaqiriladi.
  Future<dynamic> startTelegramLink() => _api.post('/telegram/link/start', body: const <String, dynamic>{});
}
