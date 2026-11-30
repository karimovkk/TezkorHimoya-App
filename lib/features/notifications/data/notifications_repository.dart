import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'models/notification_category.dart';
import 'models/notification_category_counts.dart';
import 'models/notification_item.dart';
import 'models/notification_prefs.dart';
import 'models/telegram_link_start.dart';
import 'notifications_api.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(NotificationsApi(ref.watch(apiClientProvider))),
);

/// Bildirishnomalar JSON → modellar.
class NotificationsRepository {
  NotificationsRepository(this._api);

  final NotificationsApi _api;

  /// Bitta sahifa XOM qatorlar (kanal nusxalari yig'ilmagan).
  Future<List<NotificationItem>> page({
    NotificationCategory? category,
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final raw = await _api.list(category: category?.wire, unreadOnly: unreadOnly, limit: limit, offset: offset);
    return mapList(listFrom(raw, const ['items', 'data', 'notifications']), NotificationItem.fromJson);
  }

  Future<void> markRead(String id) => _api.markRead(id);

  Future<void> readAll() => _api.readAll();

  Future<NotificationCategoryCounts> categoryCounts() async =>
      NotificationCategoryCounts.fromJson(await _api.categories());

  Future<NotificationPrefs> preferences() async => NotificationPrefs.fromJson(dict(await _api.preferences()));

  Future<void> updatePreference(NotificationPrefKey key, bool value) => _api.updatePreferences({key.name: value});

  /// Telegram'ni ulash havolasi. [now] — qurilma soati (muddat shundan sanaladi).
  Future<TelegramLinkStart> startTelegramLink({DateTime? now}) async =>
      TelegramLinkStart.fromResponse(await _api.startTelegramLink(), now ?? DateTime.now());
}
