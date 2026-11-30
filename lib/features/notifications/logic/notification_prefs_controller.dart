import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/notification_prefs.dart';
import '../data/notifications_repository.dart';

/// Bildirishnoma sozlamalari. Har bir almashtirish faqat o'z kalitini
/// yuboradi (`PUT` qisman birlashtiradi); xato bo'lsa o'sha kalit qaytariladi.
final notificationPrefsProvider =
    AsyncNotifierProvider.autoDispose<NotificationPrefsController, NotificationPrefs>(NotificationPrefsController.new);

class NotificationPrefsController extends AsyncNotifier<NotificationPrefs> {
  @override
  Future<NotificationPrefs> build() => ref.watch(notificationsRepositoryProvider).preferences();

  /// Kalitni almashtiradi. Xato chaqiruvchiga qaytadi (ekran xabar ko'rsatadi).
  Future<void> toggle(NotificationPrefKey key) async {
    final cur = state.value;
    if (cur == null) return;
    final next = !cur[key];
    state = AsyncData(cur.withValue(key, next));
    try {
      await ref.read(notificationsRepositoryProvider).updatePreference(key, next);
    } catch (_) {
      final now = state.value;
      if (ref.mounted && now != null) state = AsyncData(now.withValue(key, !next));
      rethrow;
    }
  }
}
