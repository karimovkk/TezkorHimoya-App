import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/assigned_urgent_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// "Mening Tezkor ishlarim" (`GET /urgent-advokat/requests/assigned`).
/// 401/403/404/405/501 — "mavjud emas" (xato emas). Har `urgent_advokat.*`
/// hodisasida va qayta ulanishda yangilanadi; so'rash (polling) yo'q.
///
/// Web: `components/portal/UrgentAssignedPanel.tsx`.
final assignedUrgentProvider = AsyncNotifierProvider.autoDispose<AssignedUrgentController, AssignedUrgentState>(
  AssignedUrgentController.new,
);

/// Bo'lim mavjud emas deb hisoblanadigan xato.
bool urgentUnavailable(Object? e) =>
    e is ApiError && (e.status == 401 || e.status == 403 || e.status == 404 || e.status == 405 || e.status == 501);

class AssignedUrgentController extends AsyncNotifier<AssignedUrgentState> {
  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  @override
  Future<AssignedUrgentState> build() async {
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (WorkEvents.isUrgent(ev)) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    return _load();
  }

  Future<AssignedUrgentState> _load() async {
    try {
      final items = await ref.read(assignedUrgentRepositoryProvider).list();
      return AssignedUrgentState(items: UrgentRules.sorted(items));
    } catch (e) {
      if (urgentUnavailable(e)) return const AssignedUrgentState.missing();
      rethrow;
    }
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 400), () => unawaited(refresh().catchError((_) {})));
  }

  /// Qayta o'qish. Ro'yxat ko'rinib turgan bo'lsa, xato tashlanadi.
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
