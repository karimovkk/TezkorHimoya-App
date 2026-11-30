import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_delivery_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Bitta hujjat so'rovi (advokat yozuvi): tafsilot, eski DOCX yetkazish,
/// uchrashuv va fayllar. Olish/yakunlash hodisalarida qayta o'qiladi.
///
/// Web: `DocumentEditorWorkspace.tsx` (yozuv qismi), `DocumentRequestsInbox.tsx`
/// (`FulfillModal`).
final docRecordProvider = AsyncNotifierProvider.autoDispose.family<DocRecordController, LawyerDocRequest, String>(
  DocRecordController.new,
);

class DocRecordController extends AsyncNotifier<LawyerDocRequest> {
  DocRecordController(this.recordId);

  final String recordId;

  StreamSubscription<Map<String, dynamic>>? _events;

  SellerDocsRepository get _repo => ref.read(sellerDocsRepositoryProvider);

  @override
  Future<LawyerDocRequest> build() async {
    ref.onDispose(() => _events?.cancel());
    _events = ref.read(userSocketProvider).events.listen((ev) {
      if (WorkEvents.concernsDocRecord(ev, recordId)) unawaited(refresh().catchError((_) {}));
    });
    return _repo.detail(recordId);
  }

  Future<void> refresh() async {
    try {
      final next = await _repo.detail(recordId);
      if (ref.mounted) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Eski yetkazish: tayyor DOCX ni yuklaydi.
  Future<DocDeliveryResult> fulfill(WorkUpload file, {String notes = ''}) async {
    final r = await _repo.fulfill(state.requireValue, file, notes: notes);
    await _quietRefresh();
    return r;
  }

  /// Shu ekranda boshlangan uchrashuv (qayta qo'shilish uchun).
  CallSession? _meeting;

  /// Mijoz bilan 15 daqiqalik video uchrashuv. Shu ekranda boshlangani hali
  /// ochiq bo'lsa unga qayta qo'shiladi (ikkinchi uchrashuv va mijozga
  /// ikkinchi taklif yo'q); tugagan bo'lsa (409/404/410) yangisi boshlanadi.
  /// Yo'l yaroqsiz bo'lsa null.
  ///
  /// Web: `DocumentEditorWorkspace.tsx` (`startMeeting`, `rejoinMeeting`).
  Future<CallSession?> openMeeting({required String title}) async {
    final prev = _meeting;
    if (prev != null) {
      try {
        return await _repo.joinMeeting(prev);
      } on ApiError catch (e) {
        if (!e.isConflict && !e.isNotFound && !e.isGone) rethrow;
        _meeting = null;
      }
    }
    final session = await _repo.startMeeting(state.requireValue.meetingUrl, title: title);
    if (session != null && session.canJoin && session.sessionId.isNotEmpty && (session.roomId ?? '').isNotEmpty) {
      _meeting = session;
    }
    return session;
  }

  /// Fayl (havola backendga tegishli bo'lmasa — null).
  Future<DownloadedFile?> download(String url) => _repo.download(url);

  Future<void> _quietRefresh() async {
    if (!ref.mounted) return;
    try {
      await refresh();
    } catch (_) {}
  }
}
