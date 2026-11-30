import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Suhbatdoshning onlayn holati (MD 2026-11-26 §9): ishtirokchi qatoridagi `is_online`, `last_seen_at`,
/// `last_seen_category` yoki `presence.changed` hodisasi.
///
/// Backend faqat faol pullik xizmat ishtirokchilari orasida beradi — maydonlar umuman yo'q bo'lsa
/// holat noma'lum ([tryParse] null) va hech narsa ko'rsatilmaydi. Yashirgan odamda aniq vaqt yo'q,
/// faqat toifa (`recently`, `this_week`, `long_ago`); toifa ham yo'q — noma'lum.
class PeerPresence {
  const PeerPresence({required this.online, required this.receivedAt, this.lastSeenAt, this.category = ''});

  final bool online;
  final DateTime? lastSeenAt;
  final String category;

  /// Qachon olindi: eski "onlayn" belgisi abadiy turib qolmasin ([freshFor]).
  final DateTime receivedAt;

  /// Shuncha vaqt yangilanmagan "onlayn" ishonchsiz (server 45 s da ulanishni eskirgan deydi;
  /// sahifa holatni har [refreshEvery] da qayta o'qiydi).
  static const freshFor = Duration(seconds: 90);
  static const refreshEvery = Duration(seconds: 60);

  static const categories = {'recently', 'this_week', 'long_ago'};

  /// Hozir onlaynmi (eski ma'lumot — yo'q).
  bool onlineAt(DateTime now) => online && now.difference(receivedAt) <= freshFor;

  static PeerPresence? tryParse(Map<String, dynamic> j, {DateTime? now}) {
    if (!j.containsKey('is_online') && !j.containsKey('last_seen_at') && !j.containsKey('last_seen_category')) {
      return null;
    }
    final category = str(j['last_seen_category']).trim();
    return PeerPresence(
      online: j['is_online'] == true,
      lastSeenAt: dateOf(j['last_seen_at']),
      category: categories.contains(category) ? category : '',
      receivedAt: now ?? DateTime.now(),
    );
  }
}
