import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_repository.dart';

/// "Ziddiyatni tekshirish" sahifasi holati.
@immutable
class ConflictCheckState {
  const ConflictCheckState({this.busy = false, this.result, this.error});

  final bool busy;
  final ConflictResult? result;
  final Object? error;
}

/// Alohida tekshiruv (web `ConflictModal`): telefon, JShShIR, qarshi tomon
/// yoki vakillardan kamida bittasi bilan `POST /conflicts/check`.
final conflictCheckProvider = NotifierProvider.autoDispose<ConflictCheckController, ConflictCheckState>(
  ConflictCheckController.new,
);

class ConflictCheckController extends Notifier<ConflictCheckState> {
  @override
  ConflictCheckState build() => const ConflictCheckState();

  Future<void> run(ConflictQuery query) async {
    if (state.busy || query.isEmpty) return;
    state = const ConflictCheckState(busy: true);
    try {
      final result = await ref.read(sellerClientsRepositoryProvider).check(query);
      if (ref.mounted) state = ConflictCheckState(result: result);
    } catch (e) {
      if (ref.mounted) state = ConflictCheckState(error: e);
    }
  }

  /// Maydon o'zgardi — eski natija endi kiritilgan ma'lumotga tegishli emas.
  void reset() {
    if (state.busy || (state.result == null && state.error == null)) return;
    state = const ConflictCheckState();
  }
}
