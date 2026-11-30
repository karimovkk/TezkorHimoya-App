import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/regions/region_item.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';

/// Backenddan o'qilgan hudud nomlari (`GET /regions`) — xotirada, ilova
/// ishlab turguncha.
///
/// Nom yordamchilari (`regionLabelOf`) `BuildContext` va `ref` siz chaqiriladi,
/// shuning uchun joriy katalog bitta umumiy joyda — [current]. Yuklanmagan
/// bo'lsa (kirishdan oldin internet yo'q, xato) nomlar ARB'dan olinadi: ular
/// backend nomlari bilan bir xil yozilgan, foydalanuvchi farqni ko'rmaydi.
@immutable
class RegionCatalog {
  const RegionCatalog._(this._labels, this.keys);

  /// Yuklanmagan katalog: 14 kalit, nomlari ARB'dan.
  static const empty = RegionCatalog._(<String, Map<String, String>>{}, regionKeyOrder);

  /// Backend ro'yxatidan. Tartib — egasi tartibi (14 kalit), backend bergan
  /// noma'lum kalit (bo'lsa) — oxirida, backend tartibida.
  factory RegionCatalog.of(List<RegionItem> items) {
    final labels = <String, Map<String, String>>{
      for (final r in items)
        if (r.key.isNotEmpty && r.labels.isNotEmpty) r.key: Map.unmodifiable(r.labels),
    };
    final extra = [
      for (final r in items)
        if (!isRegionKey(r.key) && labels.containsKey(r.key)) r.key,
    ];
    return RegionCatalog._(Map.unmodifiable(labels), List.unmodifiable([...regionKeyOrder, ...extra]));
  }

  final Map<String, Map<String, String>> _labels;

  /// Ro'yxatlardagi kalitlar tartibi.
  final List<String> keys;

  /// Backend nomlari keldi.
  bool get loaded => _labels.isNotEmpty;

  /// [key] ning backend nomlari (til → nom); yo'q bo'lsa — bo'sh.
  Map<String, String> labelsOf(String key) => _labels[key] ?? const {};

  /// [key] — ro'yxatdagi kalit (14 tadan biri yoki backend bergan qo'shimcha).
  bool has(String key) => keys.contains(key);

  /// Joriy katalog. Yangilanganda tinglovchilar (masalan, ochiq tanlash
  /// maydoni) qayta chiziladi.
  static final ValueNotifier<RegionCatalog> current = ValueNotifier(empty);

  /// Testlar uchun: yuklanmagan holatga qaytaradi.
  @visibleForTesting
  static void reset() => current.value = empty;

  @override
  String toString() => 'RegionCatalog(${loaded ? '${_labels.length} ta nom' : 'yuklanmagan'})';
}
