import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_claim_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Navbatchi advokatlar navbati (`GET /call-center/document-requests/open`)
/// va ishni olish. Navbat hodisalarida yangilanadi (so'rash yo'q).
///
/// Web: `components/portal/DocumentRequestsInbox.tsx` (`PoolCard`).
final docPoolProvider = AsyncNotifierProvider.autoDispose<DocPoolController, DocPoolState>(DocPoolController.new);

class DocPoolController extends AsyncNotifier<DocPoolState> {
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  SellerDocsRepository get _repo => ref.read(sellerDocsRepositoryProvider);

  @override
  Future<DocPoolState> build() async {
    ref.onDispose(() {
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (WorkEvents.isDocPool(ev)) unawaited(refresh().catchError((_) {}));
    });
    _reconnects = socket.reconnected.listen((_) => unawaited(refresh().catchError((_) {})));
    return DocPoolState(items: await _repo.pool());
  }

  Future<void> refresh() async {
    try {
      final items = await _repo.pool();
      if (!ref.mounted) return;
      final prev = state.value;
      state = AsyncData(prev == null ? DocPoolState(items: items) : prev.copyWith(items: items));
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Ishni olish. Muvaffaqiyatda yozuv id li natija, 409/403 da null
  /// (holat kartochkada ko'rinadi); boshqa xatolar tashlanadi.
  Future<DocClaimResult?> claim(DocPoolItem item) async {
    try {
      final r = await _repo.claim(item.claimUrl, recordId: item.id);
      _mark(item.id, DocClaimOutcome.claimed);
      return r;
    } on ApiError catch (e) {
      if (e.isConflict) {
        _mark(item.id, DocClaimOutcome.taken);
        return null;
      }
      if (e.isForbidden) _mark(item.id, DocClaimOutcome.denied);
      rethrow;
    }
  }

  void _mark(String id, DocClaimOutcome o) {
    final s = state.value;
    if (!ref.mounted || s == null) return;
    state = AsyncData(s.copyWith(outcomes: {...s.outcomes, id: o}));
  }
}
