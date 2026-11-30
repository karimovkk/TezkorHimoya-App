import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Advokatning o'z hujjat so'rovlari ([DocTab] bo'yicha: biriktirilgan,
/// jarayonda, yakunlangan). Yangisi birinchi.
///
/// Web: `DocumentRequestsInbox.tsx` (`assigned`, `progress`, `done`).
final myDocRequestsProvider = AsyncNotifierProvider.autoDispose
    .family<MyDocRequestsController, List<LawyerDocRequest>, DocTab>(MyDocRequestsController.new);

class MyDocRequestsController extends AsyncNotifier<List<LawyerDocRequest>> {
  MyDocRequestsController(this.tab);

  final DocTab tab;

  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  @override
  Future<List<LawyerDocRequest>> build() async {
    ref.onDispose(() {
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (WorkEvents.isDocMine(ev)) unawaited(refresh().catchError((_) {}));
    });
    _reconnects = socket.reconnected.listen((_) => unawaited(refresh().catchError((_) {})));
    return _load();
  }

  Future<List<LawyerDocRequest>> _load() async {
    final rows = await ref.read(sellerDocsRepositoryProvider).mine(status: DocRules.statusOf(tab));
    final list = tab == DocTab.assigned ? rows.where((r) => r.status != 'open_pool').toList() : rows;
    int made(LawyerDocRequest r) => r.createdAt?.millisecondsSinceEpoch ?? 0;
    return list..sort((a, b) => made(b) - made(a));
  }

  Future<void> refresh() async {
    try {
      final next = await _load();
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }
}
