import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Biriktirilgan Tezkor advokat so'rovlari (page_id: `urgent_jobs`).
/// Advokat faqat qatnashchi: ro'yxat, tafsilot, uchrashuvga qo'shilish va
/// chat konsultatsiyasini yakunlash.
///
/// Web: `listAssignedUrgentRequests`, `getUrgentRequest`, `getCallJoinToken`,
/// `completeUrgentChat` (`law/lib/services/backend.ts`).
class AssignedUrgentApi {
  const AssignedUrgentApi(this._api);

  final ApiClient _api;

  /// `GET /urgent-advokat/requests/assigned` (web parametr yubormaydi).
  Future<dynamic> list() => _api.get('/urgent-advokat/requests/assigned');

  /// `GET /urgent-advokat/requests/{id}`.
  Future<dynamic> detail(String id) => _api.get('/urgent-advokat/requests/${enc(id)}');

  /// `GET /secure-chats/{room}/calls/{call}/join-token` — LiveKit kirish.
  Future<dynamic> joinToken(String roomId, String callId) =>
      _api.get('/secure-chats/${enc(roomId)}/calls/${enc(callId)}/join-token');

  /// `POST /urgent-advokat/requests/{id}/chat/complete` `{summary}`.
  Future<dynamic> completeChat(String id, String summary) =>
      _api.post('/urgent-advokat/requests/${enc(id)}/chat/complete', body: {'summary': summary});

  Future<DownloadedFile> download(String path) => _api.download(path);
}
