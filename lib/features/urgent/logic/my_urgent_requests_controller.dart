import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';

/// Mijozning Tezkor advokat so'rovlari: `GET /urgent-advokat/requests/me`.
///
/// Polling yo'q. `/ws/users/me` da `urgent_advokat.*` (yoki operator
/// yaratgani haqidagi `support.assist_urgent_advokat_request_created`)
/// kelganda ~300 ms dan keyin, socket qayta ulanganda esa darhol jim
/// yangilanadi (web `UrgentAdvocatePanel`).
final myUrgentRequestsProvider =
    AsyncNotifierProvider.autoDispose<MyUrgentRequestsController, List<UrgentRequest>>(MyUrgentRequestsController.new);

class MyUrgentRequestsController extends AsyncNotifier<List<UrgentRequest>> {
  static const assistEvent = 'support.assist_urgent_advokat_request_created';

  Timer? _debounce;

  UrgentRepository get _repo => ref.read(urgentRepositoryProvider);

  /// So'rovlarga tegishli socket hodisasi.
  static bool isUrgentEvent(String event) => event.startsWith('urgent_advokat.') || event == assistEvent;

  @override
  Future<List<UrgentRequest>> build() async {
    final socket = ref.read(userSocketProvider);
    final events = socket.events.listen((e) {
      if (!isUrgentEvent(str(e['event']))) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), () => unawaited(reload()));
    });
    final reconnect = socket.reconnected.listen((_) => unawaited(reload()));
    ref.onDispose(() {
      _debounce?.cancel();
      events.cancel();
      reconnect.cancel();
    });
    return _repo.mine();
  }

  /// Jim yangilash: xato bo'lsa joriy ro'yxat qoladi.
  Future<void> reload() async {
    try {
      final items = await _repo.mine();
      if (ref.mounted) state = AsyncData(items);
    } on ApiError {
      // Keyingi hodisada yoki "tortib yangilash"da qayta urinadi.
    }
  }

  /// Tortib yangilash: xato bo'lsa chaqiruvchiga qaytaradi (SnackBar uchun).
  Future<void> refresh() async {
    final items = await _repo.mine();
    if (ref.mounted) state = AsyncData(items);
  }

  /// Amal (bekor qilish) javobidagi yangi yozuvni ro'yxatga qo'yadi.
  void replace(UrgentRequest updated) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([for (final r in current) r.id == updated.id ? updated : r]);
  }
}
