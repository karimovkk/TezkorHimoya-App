import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_service.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Ilova belgisidagi tezkor menyuni sessiya (kirish/chiqish, rol, rol
/// siyosati, tasdiq holati) va ilova tili bilan bir xil tutadi. `app.dart`
/// uni tinglab, tirik saqlaydi. Sessiya (advokatda — rol siyosati ham) hali
/// noma'lum bo'lsa menyuga tegilmaydi; kirilmagan bo'lsa — tozalanadi.
final quickLaunchSyncProvider = Provider<void>((ref) {
  final items = quickLaunchItems(ref.watch(sessionProvider), lookupAppLocalizations(ref.watch(localeProvider)));
  if (items != null) unawaited(ref.read(launchServiceProvider).syncQuickActions(items));
});
