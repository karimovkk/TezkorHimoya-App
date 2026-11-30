import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_claim_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_delivery_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/editor_source.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_form.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

final sellerDocsRepositoryProvider = Provider<SellerDocsRepository>(
  (ref) => SellerDocsRepository(SellerDocsApi(ref.read(apiClientProvider))),
);

/// Muharrir ochilmadi: ish hali olinmagan (409, `detail.claim_url`).
class DocClaimNeeded implements Exception {
  const DocClaimNeeded(this.claimUrl);

  final String claimUrl;

  @override
  String toString() => 'DocClaimNeeded';
}

/// Hujjat so'rovlari (advokat): JSON → modellar.
class SellerDocsRepository {
  SellerDocsRepository(this._api);

  final SellerDocsApi _api;

  Future<List<DocPoolItem>> pool() async =>
      mapList(listFrom(await _api.pool(), const ['items', 'data']), DocPoolItem.fromJson);

  /// Navbatdan olish. 409 — boshqa advokat oldi, 403 — ruxsat yo'q.
  Future<DocClaimResult> claim(String claimUrl, {required String recordId}) async {
    final path = workPathOr(claimUrl, '/call-center/document-requests/${enc(recordId)}/claim');
    return DocClaimResult.fromJson(dict(await _api.claim(path)), claimUrl: path);
  }

  Future<List<LawyerDocRequest>> mine({String? status}) async => mapList(
    listFrom(await _api.mine(status: status), const ['items', 'data', 'requests']),
    LawyerDocRequest.fromJson,
  );

  Future<LawyerDocRequest> detail(String recordId) async =>
      LawyerDocRequest.fromJson(dict(await _api.detail(recordId)));

  /// Muharrir sessiyasi. Olinmagan yozuv uchun [DocClaimNeeded] tashlanadi.
  Future<DocEditorSession> editor(String recordId) async {
    try {
      return DocEditorSession.fromJson(dict(await _api.editor(recordId)), fallbackRecordId: recordId);
    } on ApiError catch (e) {
      if (e.status == 409) {
        final claim = str(dict(e.data['detail'])['claim_url']);
        throw DocClaimNeeded(claim.isNotEmpty ? claim : '/call-center/document-requests/${enc(recordId)}/claim');
      }
      rethrow;
    }
  }

  /// Matnli qoralamani saqlash (OnlyOffice ulanmagan holat uchun).
  Future<void> saveDraft(DocEditorSession s, String text) => _api.saveDraft(
    workPathOr(s.draftUrl, '${SellerDocsApi.record(s.recordId)}/editor/draft'),
    {'content_text': text},
  );

  /// Muharrirdan yakunlash: hujjat mijozga yuboriladi.
  Future<DocDeliveryResult> finalize(DocEditorSession s, String notes) async => DocDeliveryResult.fromJson(
    dict(await _api.finalize(workPathOr(s.finalizeUrl, '${SellerDocsApi.record(s.recordId)}/editor/finalize'), notes)),
  );

  /// 15 daqiqalik video uchrashuv. Yo'l backendga tegishli bo'lmasa null.
  Future<CallSession?> startMeeting(String meetingUrl, {required String title}) async {
    final path = workBackendPath(meetingUrl);
    if (path == null) return null;
    final m = dict(await _api.meeting(path, {'call_type': 'video', 'title': title}));
    return CallSession.fromJson(
      {...m, if (strOrNull(m['call_type']) == null) 'call_type': 'video'},
      title: title,
      isCaller: true,
    );
  }

  /// Avval boshlangan uchrashuvga qayta qo'shilish: yangi LiveKit ma'lumoti
  /// olinadi, yangi uchrashuv va mijozga ikkinchi taklif yo'q. Web kabi
  /// qatnashchi sifatida (`isCaller: false`). Tugagan bo'lsa [ApiError] 409.
  ///
  /// Web: `rejoinMeeting` → `joinCall` (`DocumentEditorWorkspace.tsx`).
  Future<CallSession> joinMeeting(CallSession meeting) async {
    final roomId = meeting.roomId ?? '';
    final creds = dict(await _api.joinMeeting(roomId, meeting.sessionId));
    return CallSession.fromJson({
      ...creds,
      // Web tartibi: `livekit_*` avval, keyin qisqa nom.
      'url': pick(creds, const ['livekit_url', 'url']),
      'token': pick(creds, const ['livekit_token', 'token']),
      'room': pick(creds, const ['livekit_room', 'room']),
      'id': meeting.sessionId,
      'room_id': roomId,
      'call_type': meeting.callType,
    }, title: meeting.title);
  }

  /// Eski yetkazish: tayyor DOCX ni yuklash (`notes` ixtiyoriy).
  Future<DocDeliveryResult> fulfill(LawyerDocRequest r, WorkUpload file, {String notes = ''}) async {
    final path = workPathOr(r.fulfillFileUrl, '${SellerDocsApi.record(r.id)}/fulfill-file');
    final fields = {if (notes.trim().isNotEmpty) 'notes': notes.trim()};
    return DocDeliveryResult.fromJson(dict(await _api.fulfill(path, () => workForm(file, fields: fields), fields)));
  }

  /// Faylni Bearer bilan yuklaydi; havola backendga tegishli bo'lmasa null.
  Future<DownloadedFile?> download(String url) async {
    final path = workBackendPath(url);
    return path == null ? null : _api.download(path);
  }
}

final editorSourcesRepositoryProvider = Provider<EditorSourcesRepository>(
  (ref) => EditorSourcesRepository(SellerDocsApi(ref.read(apiClientProvider))),
);

/// Muharrir manbasi (2026-11-23, web `EditorSourcePicker.tsx`,
/// `getEditorSources`/`setEditorSource`/`uploadEditorSource`): toza shablon,
/// bo'sh hujjat, AI loyiha, mijoz fayli yoki o'z DOCX. Olinmagan yozuv —
/// [DocClaimNeeded] (409 `detail.claim_url`). Manba o'zgarsa backend eski
/// muharrir sessiyasini yopadi — chaqiruvchi sessiyani qayta o'qiydi.
class EditorSourcesRepository {
  EditorSourcesRepository(this._api);

  final SellerDocsApi _api;

  Future<T> _claimAware<T>(String recordId, Future<T> Function() run) async {
    try {
      return await run();
    } on ApiError catch (e) {
      if (e.status == 409) {
        final claim = str(dict(e.data['detail'])['claim_url']);
        if (claim.isNotEmpty) throw DocClaimNeeded(claim);
      }
      rethrow;
    }
  }

  Future<EditorSources> sources(String recordId) =>
      _claimAware(recordId, () async => EditorSources.fromJson(await _api.editorSources(recordId), recordId: recordId));

  Future<EditorSources> pick(String recordId, EditorSource o) => _claimAware(recordId, () async {
    final raw = await _api.setEditorSource(recordId, {
      'source_type': o.sourceType,
      if (o.attachmentId.isNotEmpty) 'attachment_id': o.attachmentId,
    });
    return EditorSources.fromJson(raw, recordId: recordId, fallbackCurrent: o.sourceType);
  });

  /// O'z DOCX'ini yuklash ([note] — ixtiyoriy izoh).
  Future<EditorSources> upload(String recordId, WorkUpload file, {String note = ''}) => _claimAware(recordId, () async {
    final fields = {if (note.trim().isNotEmpty) 'note': note.trim()};
    final raw = await _api.uploadEditorSource(recordId, () => workForm(file, fields: fields), fields);
    return EditorSources.fromJson(raw, recordId: recordId, fallbackCurrent: 'attachment');
  });
}
