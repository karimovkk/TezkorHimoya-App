/// Bir guruhning (faol yoki yakunlangan) sahifalashi.
class SupportTicketsPaging {
  const SupportTicketsPaging({this.nextOffset = 0, this.hasMore = false, this.loadingMore = false, this.moreError});

  /// Keyingi sahifaning offseti (shu guruhdan serverdan o'qilgan qatorlar soni).
  final int nextOffset;
  final bool hasMore;
  final bool loadingMore;

  /// Oxirgi "yana yuklash" xatosi (tugma "Qayta urinish" bo'ladi).
  final Object? moreError;

  SupportTicketsPaging copyWith({bool? loadingMore, Object? moreError, bool clearMoreError = false}) =>
      SupportTicketsPaging(
        nextOffset: nextOffset,
        hasMore: hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        moreError: clearMoreError ? null : (moreError ?? this.moreError),
      );
}
