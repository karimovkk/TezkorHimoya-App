import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'doc_client.dart';
import 'doc_request.dart';
import 'doc_request_events.dart';
import 'doc_requests_repository.dart';
import 'doc_upload_rules.dart';
import 'picked_doc_file.dart';

/// Imkoniyat yoqilganmi. Widget testlarida (`FLUTTER_TEST`) o'chiq — boshqa
/// bo'limlarning testlarida kirish nuqtalari (bosh sahifa kartasi, profil
/// soni, buyurtma bo'limlari) hech narsa chizmaydi va so'rov yubormaydi; bu
/// imkoniyatning o'z testlari `true` qilib qo'yadi.
final docRequestsEnabledProvider = Provider<bool>((ref) => !Platform.environment.containsKey('FLUTTER_TEST'));

/// So'rovlar ro'yxati. [unavailable] — backend bu yo'lni bermayapti (GET
/// 403/404/405): sessiya davomida kirish nuqtalari yashiriladi, avtomatik
/// qayta so'ralmaydi (faqat sahifadagi "Qayta urinish").
@immutable
class DocRequestList {
  const DocRequestList(this.items) : unavailable = false;

  const DocRequestList.unavailable() : items = const [], unavailable = true;

  final List<DocRequest> items;
  final bool unavailable;

  List<DocRequest> get pending => [
    for (final r in items)
      if (r.pending) r,
  ];
  int get pendingCount => items.where((r) => r.pending).length;

  /// Avval kutilayotganlar (yangisi tepada), keyin yuborilganlar, oxirida
  /// qolgani; vaqti bir xil bo'lsa — kelgan tartibida (barqaror).
  static List<DocRequest> sorted(Iterable<DocRequest> items) {
    int rank(DocRequest r) => r.pending ? 0 : (r.fulfilled ? 1 : 2);
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final indexed = items.indexed.toList()
      ..sort((x, y) {
        final (i, a) = x;
        final (j, b) = y;
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        final byTime = (b.sortAt ?? epoch).compareTo(a.sortAt ?? epoch);
        return byTime != 0 ? byTime : i.compareTo(j);
      });
    return [for (final (_, r) in indexed) r];
  }
}

/// Yaratish/yuborish natijasi noaniq (javob kelmadi): so'rov serverga yetgan
/// bo'lishi mumkin — qayta yubormasdan ro'yxatdan qidiriladi.
bool _ambiguous(ApiError e) => (e.status == 0 && !e.isAborted) || e.status == 408 || e.status == 502 || e.status == 504;

/// Ikkala ro'yxatning umumiy qismi: rol darvozasi, sessiyaga bog'lanish,
/// "ishlamayapti" holati, yangilash (bir vaqtda bitta), socket/qayta
/// ulanish/ilova qaytishi belgilari.
abstract class _DocRequestsNotifier extends AsyncNotifier<DocRequestList> {
  /// Kimga ochiq: ruxsat bo'lsa — foydalanuvchi id si, aks holda null.
  String? _keyOf(SessionState s);

  Future<List<DocRequest>> _load(DocRequestsRepository repo);

  int _gen = 0;
  bool _unavailable = false;
  bool _active = false;
  DateTime? _fetchedAt;
  Future<Object?>? _inflight;
  Timer? _debounce;

  /// Socket belgisidan keyin shuncha kutib bitta yangilash (ketma-ket hodisalar).
  static const debounce = Duration(milliseconds: 400);

  @override
  Future<DocRequestList> build() async {
    _gen++;
    _unavailable = false;
    _fetchedAt = null;
    _inflight = null;
    _debounce?.cancel();
    final enabled = ref.watch(docRequestsEnabledProvider);
    final key = ref.watch(sessionProvider.select(_keyOf));
    _active = enabled && key != null;
    if (!_active) return const DocRequestList([]);
    _watchSignals();
    return _fetch();
  }

  void _watchSignals() {
    final socket = ref.watch(userSocketProvider);
    final subs = <StreamSubscription<Object?>>[
      socket.events.listen(_onFrame, onError: (Object _) {}),
      socket.reconnected.listen((_) => unawaited(refresh()), onError: (Object _) {}),
      ref
          .watch(appResumesProvider)
          .listen((_) => unawaited(refreshIfStale(const Duration(seconds: 5))), onError: (Object _) {}),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        s.cancel().ignore();
      }
      _debounce?.cancel();
    });
  }

  void _onFrame(Map<String, dynamic> frame) {
    // Faqat hujjat/fayl bilan bog'liq bo'lishi mumkin bo'lgan kadrlar (chat
    // xabarlari bildirishnomasi ro'yxatni qayta o'qitmaydi).
    if (!DocRequestEvents.mayConcern(frame)) return;
    _debounce?.cancel();
    _debounce = Timer(debounce, () => unawaited(refresh()));
  }

  Future<DocRequestList> _fetch() async {
    try {
      final items = await _load(ref.read(docRequestsRepositoryProvider));
      _fetchedAt = DateTime.now();
      return DocRequestList(DocRequestList.sorted(items));
    } on ApiError catch (e) {
      if (e.status == 403 || e.status == 404 || e.status == 405) {
        _unavailable = true;
        return const DocRequestList.unavailable();
      }
      rethrow;
    }
  }

  /// Qayta o'qiydi (bir vaqtda bitta). Xato bo'lsa — xatoni qaytaradi (null —
  /// muvaffaqiyat); eski ro'yxat bo'lsa u saqlanadi. "Ishlamayapti" holatida
  /// faqat [force] bilan (sahifadagi "Qayta urinish").
  Future<Object?> refresh({bool force = false}) {
    if (!ref.mounted || !_active) return Future.value();
    if (_unavailable && !force) return Future.value();
    if (state.isLoading && !state.hasValue && !force) return Future.value();
    return _inflight ??= _run(force).whenComplete(() => _inflight = null);
  }

  /// Oxirgi o'qish [age] dan eski bo'lsa — yangilaydi (karta yoki son ko'ringanda).
  Future<Object?> refreshIfStale(Duration age) {
    final at = _fetchedAt;
    if (at != null && DateTime.now().difference(at) < age) return Future.value();
    return refresh();
  }

  Future<Object?> _run(bool force) async {
    final gen = _gen;
    if (force) _unavailable = false;
    try {
      final next = await _fetch();
      if (gen == _gen && ref.mounted) state = AsyncData(next);
      return null;
    } catch (e, st) {
      if (gen != _gen || !ref.mounted) return e;
      final prev = state.value;
      if (prev == null || prev.unavailable || force) state = AsyncError(e, st);
      return e;
    }
  }

  List<DocRequest> get _items => state.value?.items ?? const [];

  void _put(DocRequest r) {
    if (!ref.mounted || r.id.isEmpty) return;
    final rest = _items.where((x) => x.id != r.id);
    state = AsyncData(DocRequestList(DocRequestList.sorted([r, ...rest])));
  }

  /// Ro'yxatni qayta o'qib, [id] li qatorni qaytaradi (topilmasa — null).
  Future<DocRequest?> _refetchRow(String id) async {
    await refresh();
    for (final r in _items) {
      if (r.id == id) return r;
    }
    return null;
  }
}

/// Mijozga kelgan so'rovlar — faqat kirgan MIJOZ uchun (boshqa rol va
/// mehmonda so'rov yuborilmaydi, bo'sh ro'yxat). Sessiya almashsa (chiqish,
/// boshqa hisob) — tozalanadi.
///
/// Yangilanadi: sahifa ochilganda va tortib yangilashda ([refresh]), ilova
/// qaytganda, socketdagi `notification.created` yoki shu turdagi hodisada
/// (400 ms dan keyin bitta), qayta ulanganda va bosh sahifa kartasi yoki
/// profil soni ko'ringanda ([refreshIfStale], 30 s).
final incomingDocRequestsProvider = AsyncNotifierProvider<IncomingDocRequests, DocRequestList>(IncomingDocRequests.new);

/// Mijoz yuborishi kerak bo'lgan so'rovlar soni ("ishlamayapti" holatida — 0).
final incomingPendingCountProvider = Provider<int>(
  (ref) => ref.watch(incomingDocRequestsProvider.select((v) => v.value?.pendingCount ?? 0)),
);

class IncomingDocRequests extends _DocRequestsNotifier {
  final _uploads = <String, Future<DocRequest>>{};

  @override
  String? _keyOf(SessionState s) => s.isSignedIn && s.isClient ? s.user!.id : null;

  @override
  Future<List<DocRequest>> _load(DocRequestsRepository repo) => repo.incoming();

  /// Hujjatni yuboradi (har so'rovga bir vaqtda bitta yuklash). Muvaffaqiyat —
  /// yangilangan so'rov ro'yxatga qo'yiladi. Javob kelmasa (internet uzildi,
  /// 408/502/504) — ro'yxat qayta o'qiladi: so'rov "Yuborildi" bo'lib qolgan
  /// bo'lsa — muvaffaqiyat. Bekor qilinsa — hech narsa o'zgarmaydi. 404/409 —
  /// ro'yxat yangilanadi va xato qaytadi.
  Future<DocRequest> fulfil(
    String id,
    PickedDocFile file, {
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) => _uploads[id] ??= _fulfil(id, file, onProgress, cancelToken).whenComplete(() {
    // Blok — `remove` qaytargan Future'ni kutib qolmasin (o'zini kutib qotardi).
    _uploads.remove(id);
  });

  Future<DocRequest> _fulfil(
    String id,
    PickedDocFile file,
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  ) async {
    final repo = ref.read(docRequestsRepositoryProvider);
    try {
      final r = await repo.fulfil(id, file, onProgress: onProgress, cancelToken: cancelToken);
      if (r != null && r.id == id) {
        _put(r);
        return r;
      }
      final fresh = await _refetchRow(id);
      if (fresh != null && fresh.fulfilled) return fresh;
      // Javob 2xx, lekin ro'yxat hali eski — joyida "Yuborildi".
      final old = fresh ?? _items.where((x) => x.id == id).firstOrNull;
      final done = (old ?? DocRequest(id: id, title: '')).copyWith(
        status: DocRequestStatus.fulfilled,
        fulfilledAt: DateTime.now().toUtc(),
        file: DocRequestFile(fileName: file.name, size: file.size),
      );
      _put(done);
      return done;
    } on ApiError catch (e) {
      if (e.isAborted) rethrow;
      if (_ambiguous(e)) {
        final fresh = await _refetchRow(id);
        if (fresh != null && fresh.fulfilled) return fresh;
      } else if (e.status == 404 || e.status == 409) {
        unawaited(refresh());
      }
      rethrow;
    }
  }
}

/// Advokat yuborgan so'rovlar — faqat tasdiqlangan advokat/yurist uchun
/// (cheklangan hisobda so'rov yuborilmaydi). Sessiya almashsa — tozalanadi.
final outgoingDocRequestsProvider = AsyncNotifierProvider<OutgoingDocRequests, DocRequestList>(OutgoingDocRequests.new);

/// Bitta mijozning so'rovlari (buyurtma sahifasidagi bo'lim): qatorda mijoz
/// id si bo'lsa — shu bo'yicha; hech bir qatorda bo'lmasa — shu sessiyada
/// ilovadan yaratilganlari ([OutgoingDocRequests.createdFor]).
final outgoingForClientProvider = Provider.family<AsyncValue<DocRequestList>, String>((ref, clientUserId) {
  final all = ref.watch(outgoingDocRequestsProvider);
  final created = ref.read(outgoingDocRequestsProvider.notifier).createdFor;
  return all.whenData(
    (list) =>
        list.unavailable ? list : DocRequestList(OutgoingDocRequests.forClient(list.items, clientUserId, created)),
  );
});

class OutgoingDocRequests extends _DocRequestsNotifier {
  Future<DocRequest>? _creating;

  /// Shu sessiyada yaratilgan so'rov id → mijoz id (ro'yxatda mijoz id si
  /// kelmasa ham buyurtma sahifasida ko'rinsin).
  final _createdFor = <String, String>{};

  Map<String, String> get createdFor => Map.unmodifiable(_createdFor);

  @override
  String? _keyOf(SessionState s) => s.isSignedIn && s.isSeller && !s.sellerLimited ? s.user!.id : null;

  @override
  Future<DocRequestList> build() {
    _createdFor.clear();
    return super.build();
  }

  @override
  Future<List<DocRequest>> _load(DocRequestsRepository repo) => repo.outgoing();

  /// [clientUserId] ning so'rovlari (qoidasi — [outgoingForClientProvider]).
  static List<DocRequest> forClient(List<DocRequest> items, String clientUserId, Map<String, String> createdFor) {
    final id = clientUserId.trim();
    if (id.isEmpty) return const [];
    final known = items.any((r) => r.clientUserId.isNotEmpty);
    return [
      for (final r in items)
        if ((known && r.clientUserId == id) || createdFor[r.id] == id) r,
    ];
  }

  /// Mijozdan hujjat so'raydi (bir vaqtda bitta). Javob kelmasa (internet
  /// uzildi, 408/502/504) — QAYTA YUBORILMAYDI: ro'yxat qayta o'qiladi va shu
  /// mijozga shu nomli yangi so'rov (oxirgi 120 s) topilsa — muvaffaqiyat;
  /// topilmasa — xato.
  Future<DocRequest> create({required String clientUserId, required String title, String message = ''}) =>
      _creating ??= _create(clientUserId, title, message).whenComplete(() => _creating = null);

  Future<DocRequest> _create(String clientUserId, String title, String message) async {
    final repo = ref.read(docRequestsRepositoryProvider);
    final before = {for (final r in _items) r.id};
    final started = DateTime.now().toUtc();
    try {
      final r = await repo.create(clientUserId: clientUserId, title: title, message: message);
      if (r != null) {
        final row = r.clientUserId.isEmpty ? r.copyWith(clientUserId: clientUserId) : r;
        _createdFor[row.id] = clientUserId;
        _put(row);
        return row;
      }
      // Javob so'rovning o'zi emas (web javobni ishlatmagan) — ro'yxatdan topiladi.
      final found = await _findCreated(clientUserId, title, before, started);
      return found ?? DocRequest(id: '', title: title, clientUserId: clientUserId, createdAt: started);
    } on ApiError catch (e) {
      if (!_ambiguous(e)) rethrow;
      final found = await _findCreated(clientUserId, title, before, started);
      if (found != null) return found;
      rethrow;
    }
  }

  Future<DocRequest?> _findCreated(String clientUserId, String title, Set<String> before, DateTime started) async {
    await refresh();
    final want = _norm(title);
    for (final r in _items) {
      if (!r.pending || _norm(r.title) != want || before.contains(r.id)) continue;
      if (r.clientUserId.isNotEmpty && r.clientUserId != clientUserId) continue;
      final at = r.createdAt;
      // Oldingi ro'yxat noma'lum bo'lsa — faqat yaqinda yaratilgani.
      if (before.isEmpty && at != null && started.difference(at) > const Duration(seconds: 120)) continue;
      final row = r.clientUserId.isEmpty ? r.copyWith(clientUserId: clientUserId) : r;
      _createdFor[row.id] = clientUserId;
      // Yangi holat — bitta mijoz ro'yxati ([outgoingForClientProvider]) ham yangilansin.
      _put(row);
      return row;
    }
    return null;
  }

  static String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

/// Yuklash cheklovlari (bir marta o'qiladi; o'qib bo'lmasa — standart).
final docUploadPolicyProvider = FutureProvider<DocUploadPolicy>((ref) async {
  if (!ref.watch(docRequestsEnabledProvider)) return DocUploadPolicy.defaults;
  return ref.watch(docRequestsRepositoryProvider).policy();
});

/// Advokatning mijozlari (yangi so'rov uchun; sahifa yopilsa — tashlanadi).
final docClientsProvider = FutureProvider.autoDispose<List<DocClient>>(
  (ref) => ref.watch(docRequestsRepositoryProvider).clients(),
);
