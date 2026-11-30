import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/assigned_urgent_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

final assignedUrgentRepositoryProvider = Provider<AssignedUrgentRepository>(
  (ref) => AssignedUrgentRepository(AssignedUrgentApi(ref.read(apiClientProvider))),
);

/// Biriktirilgan Tezkor advokat so'rovlari: JSON → modellar.
class AssignedUrgentRepository {
  AssignedUrgentRepository(this._api);

  final AssignedUrgentApi _api;

  Future<List<AssignedUrgent>> list() async =>
      mapList(listFrom(await _api.list(), const ['items', 'data', 'requests']), AssignedUrgent.fromJson);

  Future<AssignedUrgent> detail(String id) async => AssignedUrgent.fromJson(dict(await _api.detail(id)));

  /// Uchrashuvga qatnashchi sifatida qo'shilish: join-token → [CallSession].
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
  }) async {
    final creds = dict(await _api.joinToken(roomId, callId));
    return CallSession.fromJson({
      ...creds,
      // Web tartibi: `livekit_*` avval, keyin qisqa nom.
      'url': pick(creds, const ['livekit_url', 'url']),
      'token': pick(creds, const ['livekit_token', 'token']),
      'room': pick(creds, const ['livekit_room', 'room']),
      'id': callId,
      'room_id': roomId,
      'call_type': callType,
    }, title: title);
  }

  /// Chat konsultatsiyasini yakunlash (xulosa bilan).
  Future<void> completeChat(String id, String summary) => _api.completeChat(id, summary.trim());

  /// Ilova faylini Bearer bilan yuklaydi; havola backendga tegishli bo'lmasa null.
  Future<DownloadedFile?> download(String url) async {
    final path = workBackendPath(url);
    return path == null ? null : _api.download(path);
  }
}
