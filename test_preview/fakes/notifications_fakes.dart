// Bildirishnomalar bo'limi uchun soxta ma'lumot (ko'rinish va simulyator
// sayohati). Tarmoqqa hech narsa ketmaydi: repozitoriy xotiradagi qatorlardan
// javob beradi — filtr, "o'qilgan" va sozlamalar ham ishlaydi.
//
// Faqat bildirishnomalar repozitoriysi almashtiriladi. Sessiya (kirgan
// mijoz — havolalar uchun), socket (`userSocketProvider`, jonli hodisalar)
// va hisoblagichlar (`badgesProvider`, o'qilgandan keyin yangilanadi) —
// umumiy holatdan (`base_fakes.dart`).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/telegram_link_start.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_api.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';

/// Xotiradagi bildirishnomalar va sozlamalar.
class PreviewNotificationsRepository extends NotificationsRepository {
  PreviewNotificationsRepository() : super(NotificationsApi(ApiClient(tokens: SecureStore())));

  final List<Map<String, dynamic>> rows = _previewRows(DateTime.now());

  NotificationPrefs prefs = NotificationPrefs.fromJson(const {
    'push': true,
    'sms': false,
    'telegram': true,
    'email': false,
    'orders': true,
    'messages': true,
  });

  List<NotificationItem> get _items => rows.map(NotificationItem.fromJson).toList();

  @override
  Future<List<NotificationItem>> page({
    NotificationCategory? category,
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async => _items
      .where((n) => (category == null || n.category == category) && (!unreadOnly || !n.read))
      .skip(offset)
      .take(limit)
      .toList();

  @override
  Future<void> markRead(String id) async {
    for (final r in rows) {
      if (r['id'] == id) r['read'] = true;
    }
  }

  @override
  Future<void> readAll() async {
    for (final r in rows) {
      r['read'] = true;
    }
  }

  @override
  Future<NotificationCategoryCounts> categoryCounts() async {
    final out = <NotificationCategory, int>{};
    for (final n in _items.where((n) => !n.read)) {
      out[n.category] = (out[n.category] ?? 0) + 1;
    }
    return NotificationCategoryCounts(out);
  }

  @override
  Future<NotificationPrefs> preferences() async => prefs;

  @override
  Future<void> updatePreference(NotificationPrefKey key, bool value) async => prefs = prefs.withValue(key, value);

  /// Telegram havolasi (ko'rinish uchun soxta bot; hech narsa ochilmaydi).
  @override
  Future<TelegramLinkStart> startTelegramLink({DateTime? now}) async => TelegramLinkStart.fromResponse(const {
    'url': 'https://t.me/tezkor_himoya_bot?start=preview',
    'expires_in': 600,
  }, now ?? DateTime.now());
}

/// Bildirishnomalar repozitoriysini xotiradagisi bilan almashtiradi.
List<Override> notificationsPreviewOverrides() => [
  notificationsRepositoryProvider.overrideWithValue(PreviewNotificationsRepository()),
];

/// Bugun, kecha va avvalroq kelgan hodisalar (yangisi birinchi). Chat
/// xabari ikki kanal orqali kelgan — ro'yxatda bitta element bo'ladi.
List<Map<String, dynamic>> _previewRows(DateTime now) {
  String at(int daysAgo, int hour, int minute) =>
      DateTime(now.year, now.month, now.day - daysAgo, hour, minute).toUtc().toIso8601String();
  Map<String, dynamic> row(
    String id,
    String at, {
    String kind = 'in_app',
    String title = '',
    String body = '',
    bool read = false,
    Map<String, dynamic> data = const {},
    List<Map<String, dynamic>> deliveries = const [],
  }) => {
    'id': id,
    'kind': kind,
    'title': title,
    'body': body,
    'read': read,
    'created_at': at,
    'data': data,
    if (deliveries.isNotEmpty) 'deliveries': deliveries,
  };
  final chat = {'event': 'secure_chat_message', 'room_id': 'room-1'};
  const chatText = "Hujjatlaringizni ko'rib chiqdim. Ertaga soat 10:00 da qo'ng'iroq qilaman.";
  return [
    row('n1', at(0, 9, 41), body: chatText, data: chat),
    row(
      'n1-tg',
      at(0, 9, 41),
      kind: 'telegram',
      body: chatText,
      data: chat,
      deliveries: [
        {'channel': 'telegram', 'status': 'delivered'},
      ],
    ),
    row('n2', at(0, 8, 15), data: {'event': 'order_accepted', 'order_work_id': 'MP-4821', 'order_id': 'o-1'}),
    row('n3', at(0, 7, 2), body: 'Mehnat nizosi', read: true, data: {'event': 'document_request_created'}),
    row('n4', at(1, 18, 20), body: 'Ijara shartnomasi', data: {'event': 'document_request_file_ready'}),
    row(
      'n5',
      at(1, 11, 5),
      body: 'Dilnoza Rahimova',
      read: true,
      data: {'event': 'meeting_invite', 'caller_name': 'Dilnoza Rahimova', 'room_id': 'room-1', 'call_id': 'call-1'},
    ),
    row(
      'n6',
      at(3, 16, 30),
      read: true,
      data: {'event': 'order_status_changed', 'order_work_id': 'MP-4790', 'status': 'in_progress', 'order_id': 'o-2'},
    ),
    row(
      'n7',
      at(4, 10, 0),
      title: 'Tezkor Himoya yangilandi',
      body: "Endi hujjatlarni ilovaning o'zida imzolash mumkin.",
      read: true,
      data: {'category': 'system'},
    ),
  ];
}
