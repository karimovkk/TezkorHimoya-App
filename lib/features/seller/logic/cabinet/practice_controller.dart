import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/advocate_practice.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Guvohnoma fayli qoidalari (`GET /marketplace/me/advocate-license/config`).
final licenseConfigProvider = FutureProvider.autoDispose<EvidenceRules>(
  (ref) => ref.read(practiceRepositoryProvider).licenseConfig(),
);

/// Advokatlik amaliyoti: guvohnoma holati va staj. Operator qarori
/// (`marketplace.advocate_license_reviewed`, `...advocate_practice_updated`)
/// kelganda va socket qayta ulanganda qayta o'qiladi.
final practiceProvider = AsyncNotifierProvider.autoDispose<PracticeController, AdvocatePractice>(
  PracticeController.new,
);

class PracticeController extends AsyncNotifier<AdvocatePractice> {
  Timer? _debounce;

  static const _events = {'marketplace.advocate_license_reviewed', 'marketplace.advocate_practice_updated'};

  @override
  Future<AdvocatePractice> build() async {
    final socket = ref.read(userSocketProvider);
    final events = socket.on('marketplace.').listen((e) {
      if (_events.contains(str(e['event']))) _reloadSoon();
    });
    final resync = socket.reconnected.listen((_) => _reloadSoon());
    ref.onDispose(() {
      events.cancel();
      resync.cancel();
      _debounce?.cancel();
    });
    return ref.read(practiceRepositoryProvider).practice();
  }

  void _reloadSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (ref.mounted) ref.invalidateSelf();
    });
  }
}
