import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';

/// Advokat/yurist bosh sahifasi tanishtiruvi (robot va ko'rsatkichlar) o'zi
/// ochilishi mumkinmi. Mijozdagi qoida bilan bir xil: widget testlarida
/// (`flutter test` — `FLUTTER_TEST`) va dizayn sayohatlarida
/// (`--dart-define=HOME_TOUR=false`) o'chiq — ular sahifani bosib yuradi;
/// tanishtiruvning o'z testlari buni almashtiradi.
final sellerTourEnabledProvider = Provider<bool>(
  (ref) => Env.homeTour && !Platform.environment.containsKey('FLUTTER_TEST'),
);

/// Tanishtiruv ilovaning shu ochilishida ko'rsatildimi. Mijozdagi kabi
/// xotiraga yozilmaydi: ilova to'liq yopilib qayta ochilganda yana chiqadi.
/// Advokat robotli oynaga javob berganda ("Qani, ko'rsating", ×, oyna
/// tashqarisi yoki "orqaga") belgilanadi; oyna javobsiz olib tashlansa
/// (yo'naltirish, chiqish) — belgilanmaydi va keyinroq yana taklif qilinadi.
final sellerTourSeenProvider = NotifierProvider<SellerTourSeen, bool>(SellerTourSeen.new);

class SellerTourSeen extends Notifier<bool> {
  @override
  bool build() => false;

  /// Shu ochilishda boshqa ko'rsatilmaydi.
  void mark() => state = true;
}
