import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `GET /regions` (ommaviy) elementi: kalit va to'rt tildagi nomi.
///
/// Javob: `{items: [{key, labels: {uz_latn, uz_cyrl, ru, en}}], total: 14}`
/// (MOBILE §4, FRONTEND §5.1). Zaxira: oddiy ro'yxat, `regions`/`data`
/// kalitlari, `label_i18n`/`labels_i18n` va `label` (matn).
@immutable
class RegionItem {
  const RegionItem({required this.key, required this.labels});

  /// Backend kaliti (`tashkent`, `tashkent_region`, …).
  final String key;

  /// Til → nom: `uz_latn`, `uz_cyrl`, `ru`, `en` (bo'sh qiymatlarsiz).
  final Map<String, String> labels;

  factory RegionItem.fromJson(Map<String, dynamic> j) {
    final raw = dict(pick(j, const ['labels', 'label_i18n', 'labels_i18n']));
    final labels = <String, String>{
      for (final e in raw.entries)
        if (e.value is String && (e.value as String).trim().isNotEmpty)
          e.key.trim().toLowerCase().replaceAll('-', '_'): (e.value as String).trim(),
    };
    // Faqat bitta matn (`label`) — o'zbekcha lotin deb olinadi.
    final label = str(j['label']).trim();
    if (labels.isEmpty && label.isNotEmpty) labels['uz_latn'] = label;
    return RegionItem(key: str(j['key'] ?? j['id'] ?? j['code']).trim(), labels: labels);
  }

  /// Javobdagi hududlar: kalitsizlari tashlanadi, takror kalit — birinchisi.
  static List<RegionItem> listFromJson(Object? body) {
    final seen = <String>{};
    return [
      for (final x in listFrom(body, const ['items', 'regions', 'data']))
        if (x is Map)
          if (RegionItem.fromJson(dict(x)) case final r when r.key.isNotEmpty && seen.add(r.key)) r,
    ];
  }

  @override
  bool operator ==(Object other) => other is RegionItem && other.key == key && mapEquals(other.labels, labels);

  @override
  int get hashCode => Object.hash(key, Object.hashAllUnordered(labels.entries.map((e) => '${e.key}=${e.value}')));

  @override
  String toString() => 'RegionItem($key)';
}
