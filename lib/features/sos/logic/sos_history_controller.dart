import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/sos/data/models/sos_request.dart';
import 'package:tezkor_himoya_app/features/sos/data/sos_repository.dart';

/// "Murojaatlarim" (2026-11-23): mijozning shoshilinch murojaatlari —
/// `GET /sos/me` (yangisi birinchi, oxirgi [pageSize] tasi).
///
/// Polling yo'q: `/ws/users/me` dagi SOS hodisalari (`sos.*` yoki
/// `notification.created` ichidagi `data.event`) ~300 ms dan keyin, socket
/// qayta ulanganda esa darhol jim yangilaydi. Faqat o'qish.
final sosHistoryProvider = AsyncNotifierProvider.autoDispose<SosHistoryController, List<SosRequest>>(
  SosHistoryController.new,
);

class SosHistoryController extends AsyncNotifier<List<SosRequest>> {
  static const pageSize = 20;

  Timer? _debounce;

  SosRepository get _repo => ref.read(sosRepositoryProvider);

  /// SOS ga tegishli socket hodisasi.
  static bool isSosEvent(Map<String, dynamic> e) {
    final name = str(e['event']).trim().toLowerCase();
    if (name.startsWith('sos')) return true;
    if (name != 'notification.created') return false;
    final inner = str(dict(dict(e['notification'])['data'])['event']).trim().toLowerCase();
    return inner.startsWith('sos');
  }

  @override
  Future<List<SosRequest>> build() async {
    final socket = ref.read(userSocketProvider);
    final events = socket.events.listen((e) {
      if (!isSosEvent(e)) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), () => unawaited(reload()));
    });
    final reconnect = socket.reconnected.listen((_) => unawaited(reload()));
    ref.onDispose(() {
      _debounce?.cancel();
      events.cancel();
      reconnect.cancel();
    });
    return (await _repo.mine(limit: pageSize)).items;
  }

  /// Jim yangilash: xato bo'lsa joriy ro'yxat qoladi.
  Future<void> reload() async {
    try {
      final page = await _repo.mine(limit: pageSize);
      if (ref.mounted) state = AsyncData(page.items);
    } on ApiError {
      // Keyingi hodisada yoki qayta ochilganda yana urinadi.
    }
  }
}
