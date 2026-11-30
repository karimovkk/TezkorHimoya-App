import '../data/models/notification_category.dart';
import '../data/models/notification_item.dart';
import 'notification_fold.dart';

/// Bildirishnomalar ro'yxati holati.
///
/// [rows] — serverdan kelgan XOM qatorlar (kanal nusxalari bilan), [items] —
/// ulardan yig'ilgan elementlar ([NotificationCategory.hidden] bo'limidagilarsiz). Sahifalash xom qatorlar bo'yicha
/// ([rawOffset]): yig'ish elementlar sonini kamaytiradi, shuning uchun
/// elementlar soni offset bo'la olmaydi. Har o'zgarishda butun ro'yxat qayta
/// yig'iladi — sahifa chegarasida bo'linib qolgan hodisa ham bitta bo'ladi.
class NotificationsPage {
  NotificationsPage({
    required this.rows,
    required this.rawOffset,
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  }) : items = [
         for (final i in foldNotifications(rows))
           if (i.category != NotificationCategory.hidden) i,
       ];

  NotificationsPage._(this.rows, this.items, this.rawOffset, this.hasMore, this.loadingMore, this.moreError);

  final List<NotificationItem> rows;
  final List<NotificationItem> items;
  final int rawOffset;
  final bool hasMore;
  final bool loadingMore;
  final Object? moreError;

  bool get hasUnread => items.any((i) => !i.read);

  /// Keyingi sahifaning offseti (xom qatorlar).
  ///
  /// "Faqat o'qilmaganlar"da server to'plami o'zgarib turadi: o'qilgan
  /// qatorlar undan chiqadi, jonli kelganlari tepaga qo'shiladi. Shuning uchun
  /// offset — yuklanganlardan hali o'qilmaganlari soni; aks holda o'qilganlar
  /// oralig'idagi qatorlar o'tkazib yuboriladi. Boshqa filtrlarda — [rawOffset].
  int nextOffset({required bool unreadOnly}) => unreadOnly ? rows.where((r) => !r.read).length : rawOffset;

  /// Qatorlar o'zgardi (o'qildi, jonli qo'shildi): qayta yig'iladi.
  NotificationsPage withRows(List<NotificationItem> rows, {int? rawOffset, bool? hasMore}) =>
      NotificationsPage(rows: rows, rawOffset: rawOffset ?? this.rawOffset, hasMore: hasMore ?? this.hasMore);

  NotificationsPage copyWith({bool? loadingMore, Object? moreError, bool clearMoreError = false}) =>
      NotificationsPage._(
        rows,
        items,
        rawOffset,
        hasMore,
        loadingMore ?? this.loadingMore,
        clearMoreError ? null : (moreError ?? this.moreError),
      );
}
