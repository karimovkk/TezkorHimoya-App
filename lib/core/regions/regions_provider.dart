import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/regions/region_catalog.dart';
import 'package:tezkor_himoya_app/core/regions/region_item.dart';

/// `GET /regions` so'raladimi. Widget testlarida o'chiq (tarmoqqa so'rov
/// ketmasin, nomlar ARB'dan); o'z testlari va ilova — yoqiq.
final regionsFetchEnabledProvider = Provider<bool>((ref) => !Platform.environment.containsKey('FLUTTER_TEST'));

/// Hudud nomlari (`GET /regions`, ommaviy — kirishdan oldin ham ishlaydi).
///
/// Ilova ishlab turguncha bir marta o'qiladi, natija [RegionCatalog.current]
/// ga yoziladi — `regionLabelOf` uni `ref` siz ishlatadi. Xato bo'lsa ham
/// provayder xato bermaydi: nomlar ARB'dan (ular backend nomlari bilan bir
/// xil). Qayta o'qish — `ref.invalidate(regionsProvider)`.
///
/// Ro'yxat va tanlash maydonlari shu provayderni kuzatadi — nomlar kelganda
/// qayta chiziladi.
final regionsProvider = FutureProvider<RegionCatalog>((ref) async {
  if (!ref.watch(regionsFetchEnabledProvider)) return RegionCatalog.current.value;
  try {
    final body = await ref.read(apiClientProvider).send('GET', '/regions', authorized: false);
    final catalog = RegionCatalog.of(RegionItem.listFromJson(body));
    if (catalog.loaded) RegionCatalog.current.value = catalog;
  } catch (_) {
    // Internet yo'q yoki eski backend: ARB nomlari qoladi.
  }
  return RegionCatalog.current.value;
});
