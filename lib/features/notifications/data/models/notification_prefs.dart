import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Sozlama kaliti (backend nomi bilan bir xil). Ilova ichidagi yetkazish
/// doim yoqiq, shuning uchun `in_app` yo'q.
enum NotificationPrefKey {
  push,
  sms,
  telegram,
  email,
  orders,
  messages;

  /// Kanal (qayerga) yoki mavzu (nima haqida).
  bool get isChannel => this == push || this == sms || this == telegram || this == email;
}

/// Bildirishnoma sozlamalari (`GET /notifications/preferences`).
/// Avval tekis kalitlar, keyin `channels`, keyin `events`/`categories`
/// ichidan o'qiladi; qiymat bayroq, son, `"on"` kabi matn yoki
/// `{enabled|on|value|active}` obyekt bo'lishi mumkin; topilmasa — o'chiq.
/// Web: `getNotificationPreferences` / `prefOn` (backend.ts).
class NotificationPrefs {
  const NotificationPrefs(this.values);

  final Map<NotificationPrefKey, bool> values;

  bool operator [](NotificationPrefKey key) => values[key] ?? false;

  NotificationPrefs withValue(NotificationPrefKey key, bool value) => NotificationPrefs({...values, key: value});

  factory NotificationPrefs.fromJson(Map<String, dynamic> d) {
    final channels = dict(d['channels']);
    final events = dict(d['events'] ?? d['categories']);
    return NotificationPrefs({
      for (final k in NotificationPrefKey.values)
        k: prefOn(d[k.name]) ?? prefOn(channels[k.name]) ?? prefOn(events[k.name]) ?? false,
    });
  }

  /// Bitta qiymatni o'qiydi; tushunarsiz bo'lsa null.
  static bool? prefOn(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      if (RegExp(r'^(true|1|on|yes|enabled)$').hasMatch(s)) return true;
      if (RegExp(r'^(false|0|off|no|disabled)$').hasMatch(s)) return false;
      return null;
    }
    if (v is Map) return prefOn(pickDefined(dict(v), const ['enabled', 'on', 'value', 'active']));
    return null;
  }
}
