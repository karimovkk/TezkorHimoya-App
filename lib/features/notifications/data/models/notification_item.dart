import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'json_helpers.dart';
import 'notification_category.dart';
import 'notification_delivery.dart';

/// Inbox qatori (`GET /notifications`) yoki yig'ilgan (fold) element.
///
/// Backend bitta hodisa uchun HAR KANALGA alohida qator yozadi (`kind` —
/// kanal). Ular bitta elementga yig'iladi: [ids] — barcha qatorlar,
/// [channels] — barcha kanallar. Web: `normRow` (lib/services/notify.ts).
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.ids,
    required this.title,
    required this.body,
    required this.event,
    required this.kind,
    required this.channel,
    required this.channels,
    required this.category,
    required this.data,
    required this.read,
    required this.createdAt,
    required this.deliveries,
  });

  /// Vakil qator id'si (yig'ilganda `in_app` qatori).
  final String id;

  /// Shu element o'z ichiga olgan barcha qator id'lari (o'qilgan deb belgilash uchun).
  final List<String> ids;
  final String title;
  final String body;

  /// Hodisa nomi (`data.event`, `event`, `event_type`); '' — hodisasiz qator.
  final String event;

  /// Backendning xom `kind` qiymati (hozir — kanal).
  final String kind;
  final String channel;
  final List<String> channels;
  final NotificationCategory category;

  /// `meta` + `data` (data ustun), hodisa haqidagi id'lar shu yerda
  /// (`order_id`, `room_id`, `record_id`, ...).
  final Map<String, dynamic> data;

  /// Yig'ilganda: hamma qatorlar o'qilgan bo'lsa.
  final bool read;

  /// Yig'ilganda: eng erta qator vaqti.
  final DateTime? createdAt;
  final List<NotificationDelivery> deliveries;

  factory NotificationItem.fromJson(Map<String, dynamic> d) {
    final meta = parseJsonDict(pickDefined(d, const ['meta', 'metadata']));
    final data = <String, dynamic>{...meta, ...parseJsonDict(d['data'])};
    final kind = str(pickDefined(d, const ['kind', 'type'])).trim();
    // `kind` bugun kanal; kelajakda haqiqiy tur bo'lishi mumkin.
    final kindIsChannel = isNotificationChannel(NotificationDelivery.normChannel(kind));
    final rawChannel = str(d['channel'] ?? d['channel_type'] ?? meta['channel']).trim();
    final channel = NotificationDelivery.normChannel(rawChannel.isNotEmpty ? rawChannel : (kindIsChannel ? kind : ''));
    final event = notificationEventOf(
      str(data['event'] ?? d['event'] ?? d['event_type'] ?? (kind.isNotEmpty && !kindIsChannel ? kind : '')).trim(),
    );
    final id = str(d['id']);
    final title = str(d['title']);
    final status = str(d['status']).trim().toLowerCase();
    final read = d['read'];
    final isRead = d['is_read'];
    return NotificationItem(
      id: id,
      ids: id.isEmpty ? const [] : [id],
      title: title,
      body: str(pickDefined(d, const ['body', 'message'])),
      event: event,
      kind: kind,
      channel: channel,
      channels: channel.isEmpty ? const [] : [channel],
      category: categoryOf(event, [channel], title, data),
      data: data,
      read: read is bool ? read : (isRead is bool ? isRead : status == 'read'),
      createdAt: dateOf(pickDefined(d, const ['created_at', 'createdAt'])),
      deliveries: NotificationDelivery.listFrom(d),
    );
  }

  NotificationItem copyWith({
    List<String>? ids,
    List<String>? channels,
    NotificationCategory? category,
    Map<String, dynamic>? data,
    bool? read,
    DateTime? createdAt,
    List<NotificationDelivery>? deliveries,
  }) => NotificationItem(
    id: id,
    ids: ids ?? this.ids,
    title: title,
    body: body,
    event: event,
    kind: kind,
    channel: channel,
    channels: channels ?? this.channels,
    category: category ?? this.category,
    data: data ?? this.data,
    read: read ?? this.read,
    createdAt: createdAt ?? this.createdAt,
    deliveries: deliveries ?? this.deliveries,
  );
}
