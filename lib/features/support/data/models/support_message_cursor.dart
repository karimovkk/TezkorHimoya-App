/// Xabarlarni so'rash tartibi (`?order=`).
enum SupportMessageOrder { asc, desc }

/// Yuklangan xabarlar oynasi: eskiroqlarini qayerdan so'rash.
///
/// Backend `order=desc` ni e'tiborsiz qoldirishi mumkin (web
/// `loadLatestMessages`): unda xabarlar o'sish tartibida, oxirgi oyna
/// `total - limit` dan olinadi va eskilari [start] dan oldin so'raladi.
class SupportMessageCursor {
  const SupportMessageCursor({required this.order, required this.loaded, required this.start, required this.hasOlder});

  static const none = SupportMessageCursor(order: SupportMessageOrder.desc, loaded: 0, start: 0, hasOlder: false);

  /// Qaysi tartibda o'qilmoqda.
  final SupportMessageOrder order;

  /// `desc`: eng yangisidan boshlab nechta xom qator o'qilgan (keyingi offset).
  /// `asc`: o'qilgan oynaning oxiri.
  final int loaded;

  /// `asc`: o'qilgan oynaning boshi (eskilari shundan oldin).
  final int start;

  /// Eskiroq xabarlar bor.
  final bool hasOlder;

  SupportMessageCursor copyWith({int? loaded, int? start, bool? hasOlder}) => SupportMessageCursor(
        order: order,
        loaded: loaded ?? this.loaded,
        start: start ?? this.start,
        hasOlder: hasOlder ?? this.hasOlder,
      );
}
