/// Sahifalangan ro'yxat holati (katalog va "Yuridik hujjatlarim").
class DocPagedState<T> {
  const DocPagedState({
    required this.items,
    required this.total,
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
    this._next,
  });

  final List<T> items;

  /// Keyingi sahifaning server siljishi (ba'zi qatorlar ko'rsatilmasa —
  /// [items] sonidan ko'p bo'ladi).
  int get next => _next ?? items.length;
  final int? _next;

  /// Server bergan umumiy son (ko'rsatish uchun).
  final int total;
  final bool hasMore;
  final bool loadingMore;

  /// Keyingi sahifani yuklashdagi xato (ro'yxat ko'rinib turadi).
  final Object? moreError;

  DocPagedState<T> copyWith({
    List<T>? items,
    int? total,
    bool? hasMore,
    bool? loadingMore,
    Object? moreError,
    bool clearMoreError = false,
    int? next,
  }) => DocPagedState(
    items: items ?? this.items,
    total: total ?? this.total,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearMoreError ? null : (moreError ?? this.moreError),
    next: next ?? _next,
  );
}
