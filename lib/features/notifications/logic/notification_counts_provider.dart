import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/notification_category_counts.dart';
import '../data/notifications_repository.dart';

/// Bo'lim chiplari uchun o'qilmaganlar soni. O'qish va jonli hodisalardan
/// keyin qayta o'qiladi (`ref.invalidate`).
final notificationCountsProvider = FutureProvider.autoDispose<NotificationCategoryCounts>(
  (ref) => ref.watch(notificationsRepositoryProvider).categoryCounts(),
);
