import 'json_read.dart';

/// Sahifalangan ro'yxat: backend `?limit=20&offset=0` → `{items, total}`.
class Page<T> {
  const Page({required this.items, required this.total, this.offset = 0});

  const Page.empty()
      : items = const [],
        total = 0,
        offset = 0;

  final List<T> items;
  final int total;
  final int offset;

  bool get hasMore => offset + items.length < total;
  int get nextOffset => offset + items.length;

  /// Keyingi sahifani qo'shib, bitta ro'yxat qiladi.
  Page<T> append(Page<T> next) => Page(
        items: [...items, ...next.items],
        total: next.total,
        offset: offset,
      );

  /// Javobdan sahifa yasaydi. `total` bo'lmasa, ro'yxat uzunligi va
  /// [limit] bo'yicha "yana bormi" taxmin qilinadi.
  static Page<T> from<T>(
    Object? body,
    T Function(Map<String, dynamic> j) fromJson, {
    int offset = 0,
    int? limit,
    List<String> keys = const ['items', 'data', 'results'],
  }) {
    final raw = listFrom(body, keys);
    final items = raw.whereType<Map>().map((m) => fromJson(dict(m))).toList();
    final j = dict(body);
    final t = intOrNull(pick(j, const ['total', 'count', 'total_count']));
    final total = t ??
        (limit != null && items.length >= limit
            ? offset + items.length + 1
            : offset + items.length);
    return Page(items: items, total: total, offset: offset);
  }
}
