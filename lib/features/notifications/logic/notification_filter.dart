import '../data/models/notification_category.dart';

/// Filtrdagi bo'limlar (2026-11-18, foydalanuvchi talabi — "tushunarli, oddiy"):
/// "Hammasi" (null) dan keyin Buyurtmalar, Xabarlar, Hujjatlar. Tizim
/// xabarlari alohida bo'lim emas — ular faqat "Hammasi"da ko'rinadi. Backend
/// nomlari o'zgarmagan (`?category=`).
const notificationFilterCategories = [
  NotificationCategory.orders,
  NotificationCategory.chat,
  NotificationCategory.documents,
];

/// Ro'yxat filtri: bo'lim (null — hammasi) va faqat o'qilmaganlar.
/// Ikkalasi ham server tomonida qo'llanadi (`category`, `unread_only`).
/// "O'qilmagan" almashtirgichi 2026-11-18 da ekrandan olib tashlangan
/// (foydalanuvchi talabi) — [unreadOnly] doim `false`, imkoniyat qoladi.
class NotificationFilter {
  const NotificationFilter({this.category, this.unreadOnly = false});

  final NotificationCategory? category;
  final bool unreadOnly;

  /// Bo'lim tanlanmagan: "hammasini o'qilgan" — `POST /notifications/read-all`.
  bool get allCategories => category == null;

  @override
  bool operator ==(Object other) =>
      other is NotificationFilter && other.category == category && other.unreadOnly == unreadOnly;

  @override
  int get hashCode => Object.hash(category, unreadOnly);
}

/// Qidiruv so'rovi bo'yicha moslik: so'rov bo'laklarga (bo'shliq bilan)
/// ajratiladi va HAR BIRI [haystack] ichida bo'lishi kerak (katta-kichik
/// harf, apostrof shakllari va ortiqcha bo'shliq hisobga olinmaydi). Bo'sh
/// so'rov — hammasi mos.
bool notificationTextMatches(String query, Iterable<String> haystack) {
  final words = normalizeSearchText(query).split(' ').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return true;
  final text = normalizeSearchText(haystack.join(' '));
  return words.every(text.contains);
}

/// Qidiruv uchun matn: kichik harf, o‘/o'/oʻ — bitta shakl, bo'shliqlar bittadan.
String normalizeSearchText(String s) =>
    s.toLowerCase().replaceAll(RegExp('[\u2018\u2019\u02BB\u02BC`\u00B4]'), "'").replaceAll(RegExp(r'\s+'), ' ').trim();
