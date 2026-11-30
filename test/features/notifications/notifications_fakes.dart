import 'dart:async';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/telegram_link_start.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_api.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';

/// Testlar uchun soxta obyektlar: tarmoqqa hech narsa chiqmaydi.

ApiClient offlineApi() => ApiClient(tokens: SecureStore());

class FakeSession extends SessionController {
  @override
  SessionState build() =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'me', 'role': 'client'}));
}

class FakeBadges extends BadgesController {
  int refreshes = 0;

  @override
  BadgeCounts build() => const BadgeCounts(notifications: 5);

  @override
  Future<void> refreshNotifications() async => refreshes++;
}

class FakeUserSocket extends UserSocket {
  FakeUserSocket() : super(offlineApi());
  final frames = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> on(String prefix) => frames.stream.where((m) => str(m['event']).startsWith(prefix));
}

class FakeNotificationsRepository extends NotificationsRepository {
  FakeNotificationsRepository() : super(NotificationsApi(offlineApi()));

  List<Map<String, dynamic>> rows = [];
  final pages = <(NotificationCategory?, bool, int)>[];
  final readIds = <String>[];
  int readAllCalls = 0;
  NotificationPrefs prefs = const NotificationPrefs({});
  bool failPrefs = false;
  final prefWrites = <String, bool>{};

  /// Berilsa, sahifa javobi shu tugaguncha kutadi (so'rov baribir yoziladi).
  Completer<void>? gate;

  @override
  Future<List<NotificationItem>> page({
    NotificationCategory? category,
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    pages.add((category, unreadOnly, offset));
    final wait = gate;
    if (wait != null) await wait.future;
    // Server kabi: bo'lim va "faqat o'qilmagan" server tomonida qo'llanadi.
    return rows
        .map(NotificationItem.fromJson)
        .where((n) => (category == null || n.category == category) && (!unreadOnly || !n.read))
        .skip(offset)
        .take(limit)
        .toList();
  }

  /// Server kabi: o'qilgan qator "faqat o'qilmaganlar" to'plamidan chiqadi.
  /// O'qish so'rovi xato bilan tugaydi (so'rov baribir yoziladi).
  bool failRead = false;

  @override
  Future<void> markRead(String id) async {
    readIds.add(id);
    if (failRead) throw ApiError(503);
    for (final r in rows) {
      if (r['id'] == id) r['read'] = true;
    }
  }

  @override
  Future<void> readAll() async {
    readAllCalls++;
    for (final r in rows) {
      r['read'] = true;
    }
  }

  /// `GET /notifications/categories` javobi (bo'limlar bo'yicha o'qilmaganlar).
  NotificationCategoryCounts counts = const NotificationCategoryCounts.empty();

  @override
  Future<NotificationCategoryCounts> categoryCounts() async => counts;

  @override
  Future<NotificationPrefs> preferences() async => prefs;

  @override
  Future<void> updatePreference(NotificationPrefKey key, bool value) async {
    if (failPrefs) throw StateError('offline');
    prefWrites[key.name] = value;
  }

  /// `POST /telegram/link/start` javobi (xom JSON) yoki tashlanadigan xato.
  Object? telegramAnswer = const {'url': 'https://t.me/tezkor_bot?start=abc123', 'expires_in': 600};
  Object? telegramError;

  /// Necha marta havola so'raldi.
  int telegramStarts = 0;

  @override
  Future<TelegramLinkStart> startTelegramLink({DateTime? now}) async {
    telegramStarts++;
    if (telegramError != null) throw telegramError!;
    return TelegramLinkStart.fromResponse(telegramAnswer, now ?? DateTime.now());
  }
}

Map<String, dynamic> row(String id, String kind, String at, Map<String, dynamic> data, {bool read = false}) => {
  'id': id,
  'title': 'Yangi xabar',
  'body': 'Salom',
  'kind': kind,
  'read': read,
  'data': data,
  'created_at': at,
};

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
