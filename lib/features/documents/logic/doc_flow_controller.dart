import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_realtime_event.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_paged_state.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

/// "Yuridik hujjatlarim" tablari: `''` (hammasi), `manual`, `ai`, `lawyer`.
const docFlowModes = ['', 'manual', 'ai', 'lawyer'];

/// Mijozning hujjat so'rovlari (`GET /document-requests/service-flow`),
/// tayyorlash usuli bo'yicha, 20 tadan sahifalab. Hali rasmiylashtirilmagan
/// qatorlar ko'rsatilmaydi ([docFlowVisible]): sahifa butunlay shunday bo'lsa,
/// keyingisi ham o'qiladi (ko'pi bilan [_maxPages] ta). `document_request.*`
/// hodisalarida ro'yxat yangilanadi.
///
/// Web: `law/components/portal/ClientDocumentRequests.tsx`.
final docFlowProvider = AsyncNotifierProvider.autoDispose.family<DocFlowController, DocPagedState<DocFlowItem>, String>(
  DocFlowController.new,
);

class DocFlowController extends AsyncNotifier<DocPagedState<DocFlowItem>> {
  DocFlowController(this.mode);

  /// '' — hammasi.
  final String mode;

  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  /// Oxirgi boshlangan [refresh] raqami: eskiroq javob yangisini bosmaydi.
  int _seq = 0;

  /// Bir yuklashda ketma-ket o'qiladigan sahifalar (ko'rinadigan qator topilmasa).
  static const _maxPages = 5;

  DocumentsRepository get _repo => ref.read(documentsRepositoryProvider);

  @override
  Future<DocPagedState<DocFlowItem>> build() async {
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (DocRealtimeEvent.tryParse(ev) != null) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    return _load();
  }

  Future<DocPagedState<DocFlowItem>> _load() async {
    final got = await _fetch(0, const {});
    return DocPagedState(items: got.items, total: got.items.length, hasMore: got.hasMore, next: got.next);
  }

  /// [offset] dan boshlab sahifalar: kamida bitta ko'rinadigan yangi qator
  /// topilguncha yoki ro'yxat tugaguncha. [seen] — allaqachon ko'rsatilganlar.
  Future<({List<DocFlowItem> items, bool hasMore, int next})> _fetch(int offset, Set<String> seen) async {
    final repo = ref.read(documentsRepositoryProvider);
    final out = <DocFlowItem>[];
    final ids = {...seen};
    var next = offset;
    var more = false;
    for (var i = 0; i < _maxPages; i++) {
      final page = await repo.serviceFlow(mode: mode.isEmpty ? null : mode, offset: next);
      next += page.items.length;
      more = page.hasMore && page.items.isNotEmpty;
      out.addAll(page.items.where((x) => docFlowVisible(x) && ids.add(x.id)));
      if (!more || out.isNotEmpty) break;
    }
    return (items: out, hasMore: more, next: next);
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 600), () => unawaited(refresh().catchError((_) {})));
  }

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi (ro'yxat qoladi).
  /// Faqat oxirgi boshlangan chaqiruvning natijasi qo'llanadi.
  Future<void> refresh() async {
    final my = ++_seq;
    try {
      final next = await _load();
      if (ref.mounted && my == _seq) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted || my != _seq) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, clearMoreError: true));
    try {
      final got = await _fetch(s.next, {for (final x in s.items) x.id});
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      // Shu orada ro'yxat qayta yuklangan: bu sahifa eski ro'yxatniki (yangi
      // holatda `loadingMore` allaqachon o'chiq).
      if (!identical(cur.items, s.items)) return;
      final items = [...cur.items, ...got.items];
      state = AsyncData(
        cur.copyWith(
          items: items,
          total: items.length,
          hasMore: got.hasMore && got.items.isNotEmpty,
          loadingMore: false,
          next: got.next,
        ),
      );
    } catch (e) {
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      if (!identical(cur.items, s.items)) return;
      state = AsyncData(cur.copyWith(loadingMore: false, moreError: e));
    }
  }

  /// Tayyor fayl (Bearer bilan).
  Future<DownloadedFile> download(String requestId) => _repo.file(requestId);

  /// Hujjat chati xonasi (advokat ishni olmaguncha — null).
  Future<String?> chatRoom(String requestId) async {
    final c = await _repo.chat(requestId);
    return c.canOpen ? c.roomId : null;
  }
}
