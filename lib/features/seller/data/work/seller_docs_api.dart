import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Hujjat so'rovlari (advokat ishi, page_id: `lawyer_document_requests`):
/// navbatchi navbat, olish, o'z yozuvlari, muharrir, uchrashuv, yetkazish.
///
/// Web: `law/lib/services/backend.ts` (2236–2642).
class SellerDocsApi {
  const SellerDocsApi(this._api);

  final ApiClient _api;

  static String record(String id) => '/lawyers/me/document-requests/${enc(id)}';

  /// `GET /call-center/document-requests/open`.
  Future<dynamic> pool() => _api.get('/call-center/document-requests/open');

  /// `POST {claim_url}` `{}`.
  Future<dynamic> claim(String path) => _api.post(path, body: const <String, dynamic>{});

  /// `GET /lawyers/me/document-requests[?status=claimed|open_pool|completed]`.
  Future<dynamic> mine({String? status}) =>
      _api.get('/lawyers/me/document-requests', query: status == null ? null : {'status': status});

  /// `GET /lawyers/me/document-requests/{recordId}`.
  Future<dynamic> detail(String recordId) => _api.get(record(recordId));

  /// `GET /lawyers/me/document-requests/{recordId}/editor` (olinmagan — 409).
  Future<dynamic> editor(String recordId) => _api.get('${record(recordId)}/editor');

  /// `PUT {draft_url}` `{content_text}`.
  Future<dynamic> saveDraft(String path, Map<String, dynamic> body) => _api.put(path, body: body);

  /// `POST {finalize_url}` `{notes}`.
  Future<dynamic> finalize(String path, String notes) => _api.post(path, body: {'notes': notes});

  /// `POST {meeting_url}` `{call_type, title}`.
  Future<dynamic> meeting(String path, Map<String, dynamic> body) => _api.post(path, body: body);

  /// `POST /secure-chats/{room}/calls/{call}/join` `{}` — ochiq uchrashuvga
  /// qayta qo'shilish (LiveKit ma'lumoti; uchrashuv tugagan bo'lsa 409).
  Future<dynamic> joinMeeting(String roomId, String callId) =>
      _api.post('/secure-chats/${enc(roomId)}/calls/${enc(callId)}/join', body: const <String, dynamic>{});

  /// `POST {fulfill_file_url}` multipart: `file` (.docx) + `notes?`.
  Future<dynamic> fulfill(String path, FormData Function() form, Map<String, String> fields) =>
      _api.upload(path, form, fields: fields);

  Future<DownloadedFile> download(String path) => _api.download(path);

  /// `GET …/{recordId}/editor/sources` (olinmagan — 409 `detail.claim_url`).
  Future<dynamic> editorSources(String recordId) => _api.get('${record(recordId)}/editor/sources');

  /// `POST …/{recordId}/editor/source` `{source_type, attachment_id?}` — eski
  /// muharrir sessiyasini backend yopadi.
  Future<dynamic> setEditorSource(String recordId, Map<String, dynamic> body) =>
      _api.post('${record(recordId)}/editor/source', body: body);

  /// `POST …/{recordId}/editor/source-upload` multipart: `file` (.docx) + `note?`.
  Future<dynamic> uploadEditorSource(String recordId, FormData Function() form, Map<String, String> fields) =>
      _api.upload('${record(recordId)}/editor/source-upload', form, fields: fields);
}
