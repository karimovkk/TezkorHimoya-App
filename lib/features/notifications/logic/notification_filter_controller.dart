import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/notification_category.dart';
import 'notification_filter.dart';

/// Ekran ochiq ekan amal qiladigan filtr (yopilganda tozalanadi).
final notificationFilterProvider = NotifierProvider.autoDispose<NotificationFilterController, NotificationFilter>(
  NotificationFilterController.new,
);

class NotificationFilterController extends Notifier<NotificationFilter> {
  @override
  NotificationFilter build() => const NotificationFilter();

  void setCategory(NotificationCategory? category) =>
      state = NotificationFilter(category: category, unreadOnly: state.unreadOnly);

  void setUnreadOnly(bool unreadOnly) => state = NotificationFilter(category: state.category, unreadOnly: unreadOnly);
}

/// Yuklangan bildirishnomalar ichida matn bo'yicha qidiruv (web
/// `NotificationsPanel` qidiruvi; serverga yuborilmaydi). Ekran yopilganda
/// tozalanadi.
final notificationSearchProvider = NotifierProvider.autoDispose<NotificationSearchController, String>(
  NotificationSearchController.new,
);

class NotificationSearchController extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) {
    if (query != state) state = query;
  }

  void clear() => state = '';
}
