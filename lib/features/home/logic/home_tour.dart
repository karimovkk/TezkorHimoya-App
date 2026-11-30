import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';

/// Bosh sahifa tanishtiruvi (maskot va ko'rsatkichlar) o'zi ochilishi mumkinmi.
/// Widget testlarida (`flutter test` — `FLUTTER_TEST`) va dizayn sayohatlarida
/// (`--dart-define=HOME_TOUR=false`) o'chiq — ular sahifani bosib yuradi;
/// tanishtiruvning o'z testlari buni almashtiradi. Ko'rsatilganmi —
/// `Prefs.homeTourDone` (ilovaning har ochilishida bir marta — xotiraga yozilmaydi).
final homeTourEnabledProvider = Provider<bool>(
  (ref) => Env.homeTour && !Platform.environment.containsKey('FLUTTER_TEST'),
);
