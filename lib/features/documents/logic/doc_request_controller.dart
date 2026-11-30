import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_realtime_event.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

/// Hujjat so'rovi sahifasi (faqat ko'rish): holat, tayyor fayl va advokat
/// bilan chat. Ilova so'rov yaratmaydi va uni o'zgartirmaydi.
///
/// Holat tekshiruvi: hujjat tayyorlanayotganda har 4 s (150 marta), advokat
/// kutilganda har 15 s (240 marta). `/ws/users/me` dagi `document_request.*`
/// hodisalari tezroq yangilaydi.
///
/// Web: `law/components/portal/DocumentRequestPanel.tsx`.
final docRequestProvider = AsyncNotifierProvider.autoDispose.family<DocRequestController, DocRequestState, String>(
  DocRequestController.new,
);

class DocRequestController extends AsyncNotifier<DocRequestState> {
  DocRequestController(this.requestId);

  final String requestId;

  static const _fastEvery = Duration(seconds: 4);
  static const _slowEvery = Duration(seconds: 15);
  static const _fastTicks = 150;
  static const _slowTicks = 240;
  static const _settle = Duration(milliseconds: 700);

  Timer? _poll;
  Timer? _soon;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;
  String _pollKey = '';
  int _left = 0;
  bool _ticking = false;

  DocumentsRepository get _repo => ref.read(documentsRepositoryProvider);

  @override
  Future<DocRequestState> build() async {
    ref.onDispose(_dispose);
    final req = await ref.watch(documentsRepositoryProvider).request(requestId);
    listenSelf((_, next) {
      final s = next.value;
      if (s != null) _syncPoll(s);
    });
    _listenSocket();
    return DocRequestState(req: req, stage: stageFor(req));
  }

  void _dispose() {
    _poll?.cancel();
    _soon?.cancel();
    _events?.cancel();
    _reconnects?.cancel();
    _poll = null;
    _pollKey = '';
  }

  // ── Holat ───────────────────────────────────────────────────────

  String _pollKeyOf(DocRequestState s) {
    if (s.fatal != DocFatal.none || !isPolledStage(s.stage)) return '';
    return '${isHumanWait(s.stage)}';
  }

  void _emit(DocRequestState next) {
    if (!ref.mounted) return;
    var s = next;
    if (s.pollStopped && _pollKeyOf(s) != _pollKey) s = s.copyWith(pollStopped: false);
    state = AsyncData(s);
  }

  void _syncPoll(DocRequestState s) {
    final key = _pollKeyOf(s);
    if (key == _pollKey) return;
    _pollKey = key;
    _poll?.cancel();
    _poll = null;
    if (key.isEmpty) return;
    final human = isHumanWait(s.stage);
    _left = human ? _slowTicks : _fastTicks;
    _poll = Timer.periodic(human ? _slowEvery : _fastEvery, (_) {
      if (_left-- > 0) {
        unawaited(_tick());
        return;
      }
      _poll?.cancel();
      _poll = null;
      final cur = state.value;
      if (cur != null && ref.mounted) state = AsyncData(cur.copyWith(pollStopped: true));
    });
  }

  void _listenSocket() {
    final socket = ref.read(userSocketProvider);
    _events?.cancel();
    _reconnects?.cancel();
    _events = socket.events.listen(_onEvent);
    _reconnects = socket.reconnected.listen((_) {
      if (_pollKey.isNotEmpty) _soonTick();
    });
  }

  void _soonTick() {
    _soon?.cancel();
    _soon = Timer(_settle, () => unawaited(_tick()));
  }

  void _onEvent(Map<String, dynamic> ev) {
    final rt = DocRealtimeEvent.tryParse(ev);
    final s = state.value;
    if (rt == null || s == null || !ref.mounted || rt.created) return;
    if (rt.ids.isNotEmpty && !rt.ids.contains(requestId)) return;
    if (rt.name == 'document_request.meeting_created') _emit(s.withNotice(DocNotice.meetingStarted));
    _soonTick();
  }

  /// So'rovni qayta o'qib, yangi bosqichni qo'llaydi (tayyor bo'lsa — xabar).
  void _apply(DocRequest r, {bool manual = false}) {
    final cur = state.value;
    if (cur == null || !ref.mounted) return;
    final next = stageFor(r);
    final moved = cur.copyWith(req: r, stage: next, busy: DocBusy.none);
    if (next == DocStage.done && cur.stage != DocStage.done) {
      _emit(moved.withNotice(DocNotice.ready));
    } else if (manual && next == cur.stage && next == DocStage.generating) {
      _emit(moved.withNotice(DocNotice.stillPending));
    } else {
      _emit(moved);
    }
  }

  Future<void> _tick() async {
    if (_ticking || !ref.mounted || state.value == null) return;
    _ticking = true;
    try {
      final r = await _repo.request(requestId);
      _apply(r);
    } on ApiError catch (e) {
      final s = state.value;
      if (!ref.mounted || s == null) return;
      if (e.status == 403 || e.status == 404) {
        _emit(s.copyWith(fatal: e.status == 403 ? DocFatal.noAccess : DocFatal.notFound));
      }
    } catch (_) {
      // Tarmoq xatolari: keyingi tekshiruvda qayta urinadi.
    } finally {
      _ticking = false;
    }
  }

  // ── Amallar ─────────────────────────────────────────────────────

  bool _start(DocBusy busy) {
    final s = state.value;
    if (s == null || s.busy != DocBusy.none) return false;
    _emit(s.copyWith(busy: busy));
    return true;
  }

  void _idle() {
    final s = state.value;
    if (s != null && ref.mounted) _emit(s.copyWith(busy: DocBusy.none));
  }

  /// "Holatni tekshirish" va tortib yangilash.
  Future<void> refresh() async {
    if (!_start(DocBusy.refreshing)) return;
    try {
      final r = await _repo.request(requestId);
      _apply(r, manual: true);
    } on ApiError catch (e) {
      final cur = state.value;
      if (!ref.mounted || cur == null) return;
      if (e.status == 403 || e.status == 404) {
        _emit(cur.copyWith(busy: DocBusy.none, fatal: e.status == 403 ? DocFatal.noAccess : DocFatal.notFound));
        return;
      }
      _emit(cur.copyWith(busy: DocBusy.none));
      rethrow;
    } catch (_) {
      _idle();
      rethrow;
    }
  }

  /// Tayyor fayl (PDF yoki DOCX), Bearer bilan. Eski so'rovlarda
  /// `contract_file.file_base64` ishlatiladi. Fayl ochiq bo'lmasa (402/409) —
  /// xato tashlanadi.
  Future<DownloadedFile?> fetchFile() async {
    if (!_start(DocBusy.file)) return null;
    try {
      return _named(await _repo.file(requestId));
    } on ApiError catch (e) {
      final inline = _inlineFile();
      if (inline != null && e.status != 402) return inline;
      rethrow;
    } finally {
      _idle();
    }
  }

  DownloadedFile _named(DownloadedFile f) {
    if (f.fileName.isNotEmpty) return f;
    final cf = state.value?.req.contractFile;
    final ext = extFromMime(f.contentType);
    final name = (cf?.fileName.isNotEmpty ?? false) ? cf!.fileName : _fallbackName(ext);
    return DownloadedFile(bytes: f.bytes, fileName: name, contentType: f.contentType);
  }

  String _fallbackName(String ext) {
    final short = requestId.length > 8 ? requestId.substring(0, 8) : requestId;
    return 'hujjat-$short${ext.isNotEmpty ? '.$ext' : ''}';
  }

  DownloadedFile? _inlineFile() {
    final cf = state.value?.req.contractFile;
    if (cf == null || cf.fileBase64.isEmpty) return null;
    try {
      final raw = cf.fileBase64.contains(',') && cf.fileBase64.startsWith('data:')
          ? cf.fileBase64.substring(cf.fileBase64.indexOf(',') + 1)
          : cf.fileBase64;
      final bytes = base64Decode(raw.replaceAll(RegExp(r'\s'), ''));
      final name = cf.fileName.isNotEmpty ? cf.fileName : _fallbackName(extFromMime(cf.mimeType));
      return DownloadedFile(bytes: bytes, fileName: name, contentType: cf.mimeType);
    } on FormatException {
      return null;
    }
  }

  /// Advokat bilan chat xonasi (advokat ishni olmaguncha — null).
  Future<String?> chatRoom() async {
    if (!_start(DocBusy.chat)) return null;
    try {
      final c = await _repo.chat(requestId);
      return c.canOpen ? c.roomId : null;
    } finally {
      _idle();
    }
  }
}
