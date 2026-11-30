import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_delivery_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/editor_source.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';

/// Hujjat muharriri sessiyasi. Olinmagan yozuv uchun [DocClaimNeeded] xatosi
/// (UI "Ishni olish" ni taklif qiladi). Matnli qoralama saqlanadi va
/// yakunlanadi (OnlyOffice ilovada ochilmaydi).
///
/// Web: `DocumentEditorWorkspace.tsx`, `saveDocumentRequestDraft`,
/// `finalizeDocumentRequest` (`backend.ts`).
final docEditorProvider = AsyncNotifierProvider.autoDispose.family<DocEditorController, DocEditorSession, String>(
  DocEditorController.new,
);

class DocEditorController extends AsyncNotifier<DocEditorSession> {
  DocEditorController(this.recordId);

  final String recordId;

  SellerDocsRepository get _repo => ref.read(sellerDocsRepositoryProvider);

  @override
  Future<DocEditorSession> build() => _repo.editor(recordId);

  /// Ishni olib, muharrirni qayta ochadi. 409 — boshqa advokat oldi.
  Future<void> claim(String claimUrl) async {
    await _repo.claim(claimUrl, recordId: recordId);
    if (!ref.mounted) return;
    try {
      await ref.read(docRecordProvider(recordId).notifier).refresh();
    } catch (_) {}
    if (ref.mounted) ref.invalidateSelf();
  }

  /// Matnli qoralamani saqlash; saqlangan vaqt qaytadi.
  Future<DateTime> saveDraft(String text) async {
    await _repo.saveDraft(state.requireValue, text);
    return DateTime.now();
  }

  /// Hujjatni yakunlab, mijozga yuboradi.
  Future<DocDeliveryResult> finalize(String notes) async {
    final r = await _repo.finalize(state.requireValue, notes);
    if (ref.mounted) {
      try {
        await ref.read(docRecordProvider(recordId).notifier).refresh();
      } catch (_) {}
    }
    return r;
  }
}

/// Muharrir manbalari (`GET …/editor/sources`) — "Muharrir nimadan
/// boshlansin?" oynasi uchun. Olinmagan yozuv — [DocClaimNeeded] xatosi
/// (oyna "Ishni olish"ni taklif qiladi). Tanlash yoki yuklash muvaffaqiyatli
/// bo'lsa muharrir sessiyasi qayta o'qiladi (eskisini backend yopgan).
///
/// Web: `portal/EditorSourcePicker.tsx`.
final editorSourcesProvider = AsyncNotifierProvider.autoDispose.family<EditorSourcesController, EditorSources, String>(
  EditorSourcesController.new,
);

class EditorSourcesController extends AsyncNotifier<EditorSources> {
  EditorSourcesController(this.recordId);

  final String recordId;

  EditorSourcesRepository get _repo => ref.read(editorSourcesRepositoryProvider);

  @override
  Future<EditorSources> build() => _repo.sources(recordId);

  /// Manbani tanlaydi. Xato tashlanadi (oyna o'zida ko'rsatadi).
  Future<void> pick(EditorSource o) async {
    final next = await _repo.pick(recordId, o);
    _changed(next);
  }

  /// O'z DOCX'ini manba qiladi. Xato tashlanadi.
  Future<void> upload(WorkUpload file) async {
    final next = await _repo.upload(recordId, file);
    _changed(next);
  }

  /// Ishni navbatdan olib, manbalarni qayta o'qiydi. 409 — boshqa advokat oldi
  /// ([ApiError] tashlanadi).
  Future<void> claim(String claimUrl) async {
    await ref.read(sellerDocsRepositoryProvider).claim(claimUrl, recordId: recordId);
    if (!ref.mounted) return;
    try {
      await ref.read(docRecordProvider(recordId).notifier).refresh();
    } catch (_) {}
    if (!ref.mounted) return;
    ref.invalidate(docEditorProvider(recordId));
    ref.invalidateSelf();
  }

  void _changed(EditorSources next) {
    if (!ref.mounted) return;
    state = AsyncData(next);
    // Manba o'zgardi — eski sessiya yopilgan: muharrir qayta o'qiladi.
    ref.invalidate(docEditorProvider(recordId));
  }
}
