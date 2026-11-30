import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_group.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';

/// Xizmatlar ekranidagi karta: bitta xizmat yoki guruh (bir nechta tur).
class UrgentCard {
  const UrgentCard({required this.key, required this.items, this.group});

  /// Xizmat yoki guruh kaliti.
  final String key;
  final UrgentGroup? group;
  final List<UrgentService> items;

  bool get isGroup => group != null;

  /// Karta bosilganda taklif qilinadigan xizmat.
  UrgentService get primary => items.first;

  /// Hamma turlar darhol (navbatchi advokatga) boradi.
  bool get allImmediate => items.every((s) => s.immediateCall);

  /// Hamma turlar navbatga tushadi.
  bool get noneImmediate => items.every((s) => !s.immediateCall);
}

/// Katalogdagi guruhlar + web o'zi qo'shadigan "videokonsultatsiya turi"
/// guruhi (oddiy + shoshilinch), agar ikkalasi bo'lsa va backend ularni
/// guruhlamagan bo'lsa.
///
/// Web: `cards` (`UrgentAdvocatePanel.tsx`).
List<UrgentGroup> urgentGroupsOf(UrgentCatalog catalog) {
  final backend = catalog.groups;
  final keys = catalog.services.map((s) => s.key).toSet();
  final haveBoth = UrgentKinds.videoGroupItems.every(keys.contains);
  final claimed = backend.expand((g) => g.items).toSet();
  if (haveBoth && !UrgentKinds.videoGroupItems.any(claimed.contains)) {
    return [
      ...backend,
      const UrgentGroup(key: UrgentKinds.videoGroupKey, title: '', items: UrgentKinds.videoGroupItems),
    ];
  }
  return backend;
}

/// Xizmat qaysi guruhga tegishli (bo'lmasa null).
UrgentGroup? urgentGroupOf(UrgentCatalog catalog, String serviceKey) {
  for (final g in urgentGroupsOf(catalog)) {
    if (g.items.contains(serviceKey)) return g;
  }
  return null;
}

/// Kartalar: katalog tartibida, guruh birinchi a'zosining o'rnida; keyin
/// barqaror tartiblash: video, chat, YTH, so'ng qolganlari.
List<UrgentCard> buildUrgentCards(UrgentCatalog catalog) {
  final groups = urgentGroupsOf(catalog);
  final owner = <String, UrgentGroup>{};
  for (final g in groups) {
    for (final k in g.items) {
      owner[k] = g;
    }
  }
  final out = <UrgentCard>[];
  final placed = <String>{};
  for (final s in catalog.services) {
    final g = owner[s.key];
    if (g == null) {
      out.add(UrgentCard(key: s.key, items: [s]));
      continue;
    }
    if (!placed.add(g.key)) continue;
    final items = catalog.services.where((x) => g.items.contains(x.key)).toList();
    if (items.isNotEmpty) out.add(UrgentCard(key: g.key, group: g, items: items));
  }
  int rank(UrgentCard c) {
    var best = UrgentKinds.cardOrder.length;
    for (final s in c.items) {
      final i = UrgentKinds.cardOrder.indexOf(s.key);
      if (i >= 0 && i < best) best = i;
    }
    return best;
  }

  // Barqaror tartiblash (Dart sort barqaror emas).
  final indexed = [for (var i = 0; i < out.length; i++) (i, out[i])];
  indexed.sort((a, b) {
    final r = rank(a.$2).compareTo(rank(b.$2));
    return r != 0 ? r : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Xizmat sahifasining xizmati (`/c/urgent/new?kind=`): katalogdagi xizmat;
/// guruh kaliti (`second_opinion`, `video_consultation_kind` — eski havolalar)
/// — guruhning katalogdagi birinchi turi; bo'sh yoki noma'lum kalit — null
/// (sahifada "topilmadi").
UrgentService? urgentServiceOf(UrgentCatalog catalog, String key) {
  if (key.isEmpty) return null;
  final direct = catalog.service(key);
  if (direct != null) return direct;
  for (final g in urgentGroupsOf(catalog)) {
    if (g.key != key) continue;
    for (final k in g.items) {
      final s = catalog.service(k);
      if (s != null) return s;
    }
  }
  return null;
}
