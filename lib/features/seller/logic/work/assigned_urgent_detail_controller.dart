import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/assigned_urgent_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Biriktirilgan so'rov tafsiloti (`GET /urgent-advokat/requests/{id}`) va
/// chat konsultatsiyasini yakunlash.
///
/// Web: `UrgentAssignedPanel.tsx` (`AssignedDetail`, join tugmasi),
/// `SecureChat.tsx` (`completeChat`).
final assignedUrgentDetailProvider = AsyncNotifierProvider.autoDispose
    .family<AssignedUrgentDetailController, AssignedUrgent, String>(AssignedUrgentDetailController.new);

class AssignedUrgentDetailController extends AsyncNotifier<AssignedUrgent> {
  AssignedUrgentDetailController(this.requestId);

  final String requestId;

  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  AssignedUrgentRepository get _repo => ref.read(assignedUrgentRepositoryProvider);

  @override
  Future<AssignedUrgent> build() async {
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
    return _repo.detail(requestId);
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 400), () => unawaited(refresh().catchError((_) {})));
  }

  Future<void> refresh() async {
    try {
      final next = await _repo.detail(requestId);
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Chat konsultatsiyasini yakunlash. 409 — allaqachon yakunlangan (natija bir).
  Future<void> completeChat(String summary) async {
    try {
      await _repo.completeChat(requestId, summary);
    } on ApiError catch (e) {
      if (!e.isConflict) rethrow;
    }
    if (!ref.mounted) return;
    try {
      await refresh();
    } catch (_) {}
  }

  /// Ilova fayli (havola backendga tegishli bo'lmasa — null).
  Future<DownloadedFile?> download(UrgentFile f) => _repo.download(f.url);
}
