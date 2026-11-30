import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, mapEquals, setEquals;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/data/ws_stt_jobs.dart';

/// Matnga o'girish kimga ochiq (MOBILE STT §1, §6): tasdiqlangan advokat va
/// yurist. Mijoz va tasdiqlanmagan hisobda amal ko'rsatilmaydi (server baribir 403).
final wsSttAllowedProvider = Provider<bool>((ref) {
  final s = ref.watch(sessionProvider);
  return s.isSignedIn && s.isSeller && !s.sellerLimited;
});

/// Fayllar matni holati (fayl ID → oxirgi ma'lum matn).
@immutable
class WsSttState {
  const WsSttState({this.items = const {}, this.notAudio = const {}, this.sending = const {}, this.limitedUntil});

  /// POST, GET va hodisalardan kelgan holatlar (daraxtdagidan yangiroq bo'lishi mumkin).
  final Map<String, WsTranscript> items;

  /// 415 `audio_file_required` — "Audio emas".
  final Set<String> notAudio;

  /// So'rovi ketayotgan fayllar.
  final Set<String> sending;

  /// 429 — shu vaqtgacha yangi so'rov yuborilmaydi.
  final DateTime? limitedUntil;

  /// Faylning amaldagi matni: shu yerdagisi yoki daraxtdagisi — qaysi yangi bo'lsa.
  WsTranscript? of(WorkspaceFile f) => WsTranscript.newer(items[f.id], f.transcript);

  /// Ro'yxatda ko'rsatiladigan holat: yuborilayotgan yangi yoki xato fayl —
  /// navbatda (tayyori tayyorligicha qoladi).
  WsSttStatus statusOf(WorkspaceFile f) {
    final s = of(f)?.status ?? WsSttStatus.notRequested;
    if (sending.contains(f.id) && (s == WsSttStatus.notRequested || s == WsSttStatus.failed)) {
      return WsSttStatus.queued;
    }
    return s;
  }

  bool limitedAt(DateTime now) => limitedUntil?.isAfter(now) ?? false;

  WsSttState copyWith({
    Map<String, WsTranscript>? items,
    Set<String>? notAudio,
    Set<String>? sending,
    DateTime? limitedUntil,
    bool clearLimit = false,
  }) => WsSttState(
    items: items ?? this.items,
    notAudio: notAudio ?? this.notAudio,
    sending: sending ?? this.sending,
    limitedUntil: clearLimit ? null : (limitedUntil ?? this.limitedUntil),
  );
}

/// So'rov natijasi (ekran xabari uchun).
@immutable
class WsSttOutcome {
  const WsSttOutcome({
    this.queued = 0,
    this.ready = 0,
    this.failed = 0,
    this.notAudio = 0,
    this.limitedUntil,
    this.error,
  });

  /// Yangi navbatga qo'yilgan yoki allaqachon o'girilayotganlar.
  final int queued;

  /// Darhol tayyor qaytganlar (avval o'girilgan).
  final int ready;

  /// Darhol xato qaytganlar (masalan, fayl xotirada yo'q).
  final int failed;

  /// Audio bo'lmagani uchun yuborilmaganlar.
  final int notAudio;

  /// 429 — shu vaqtgacha kutish kerak.
  final DateTime? limitedUntil;

  /// Boshqa xato (403, 404, 422, internet yo'q).
  final Object? error;

  bool get sent => queued + ready + failed > 0;
}

/// Ish fayllarini matnga o'girish (MOBILE STT 2026-11-23 §4.4, §5, §6):
///
/// - [request] — `POST /workspace/files/transcribe` (1–20 ta, faqat
///   `transcribable` fayllar; bitta yaroqsiz fayl butun so'rovni rad etadi).
///   415 — ro'yxatdagi fayllar "Audio emas" bo'ladi va qolganlari bir marta
///   qayta yuboriladi; 429 — [WsSttState.limitedUntil] (`Retry-After`).
/// - Kuzatuv: `workspace.file_transcript_updated` hodisasi va BITTA umumiy
///   so'rovchi — faqat ekranda ko'rinib turgan ([watch]) navbatdagi yoki
///   o'girilayotgan fayl bo'lsa, har 5 soniyada `GET …/transcript` (bir
///   tikda ko'pi bilan [maxPerTick] ta: o'girilayotganlari har safar,
///   navbatdagilari navbat bilan). Ilova fonda — so'rov yo'q.
/// - Faol ishlar qurilmada saqlanadi ([WsSttJobStore]): ilova qayta ochilganda,
///   fondan qaytganda va socket qayta ulanganda har biri qayta o'qiladi;
///   tayyor yoki xato bo'lgani o'chiriladi.
///
/// Faqat [wsSttAllowedProvider] ochiq bo'lsa ishlaydi. Matn log qilinmaydi.
final wsSttProvider = NotifierProvider.autoDispose<WsSttController, WsSttState>(WsSttController.new);

class WsSttController extends Notifier<WsSttState> {
  /// Bitta so'rovdagi eng ko'p fayl.
  static const maxBatch = 20;

  /// Umumiy so'rovchi oralig'i (backend `retry_after`).
  static const pollEvery = Duration(seconds: 5);

  /// Bir tikda ko'pi bilan shuncha `GET`.
  static const maxPerTick = 3;

  /// 429 da `Retry-After` kelmasa.
  static const limitFallback = Duration(minutes: 5);

  /// Fayl bo'yicha so'rovlar avlodi: yangi POST eski GET javobini bekor qiladi.
  final _epoch = <String, int>{};
  final _fetching = <String>{};

  /// Ekranlar ko'rsatayotgan fayllar (egasi → fayl ID → daraxtdagi matn).
  final _watched = <Object, Map<String, WsTranscript?>>{};

  /// Saqlangan faol ishlar (fayl ID bo'yicha).
  final _jobs = <String, WsSttJob>{};

  Timer? _timer;
  bool _ticking = false;
  int _turn = 0;
  bool _running = false;
  bool _foreground = true;
  bool _hidden = false;
  String _user = '';
  int _gen = 0;
  AppLifecycleListener? _life;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<Map<String, dynamic>>? _notices;
  StreamSubscription<void>? _reconnects;

  WorkspaceRepository get _repo => ref.read(workspaceRepositoryProvider);

  @override
  WsSttState build() {
    final allowed = ref.watch(wsSttAllowedProvider);
    final user = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final gen = ++_gen;
    ref.onDispose(() => _stop(gen));
    _user = user;
    _jobs.clear();
    _epoch.clear();
    if (allowed && user.isNotEmpty) _start(gen);
    return const WsSttState();
  }

  // ── Ommaviy amallar ───────────────────────────────────────────────

  /// [files] ni matnga o'giradi: faqat `transcribable` va "Audio emas" deb
  /// belgilanmaganlari, ko'pi bilan [maxBatch] ta.
  Future<WsSttOutcome> request(Iterable<WorkspaceFile> files, WsSttLanguage language) async {
    final until = state.limitedUntil;
    if (until != null && until.isAfter(DateTime.now())) return WsSttOutcome(limitedUntil: until);
    final ids = <String>[];
    var skipped = 0;
    for (final f in files) {
      if (f.id.isEmpty || ids.contains(f.id)) continue;
      if (!f.transcribable || state.notAudio.contains(f.id)) {
        skipped++;
        continue;
      }
      if (ids.length < maxBatch) ids.add(f.id);
    }
    if (ids.isEmpty) return WsSttOutcome(notAudio: skipped);
    return _send(ids, language, skipped: skipped, again: true);
  }

  /// Xato bo'lgan faylni qayta yuboradi (avvalgi tilda).
  Future<WsSttOutcome> retry(WorkspaceFile file) => request([file], state.of(file)?.language ?? WsSttLanguage.auto);

  /// Bitta faylning matni (ko'ruvchi ochilganda): xato tashlanadi. Fayl yo'q
  /// yoki ruxsat yo'q (404/403) — saqlangan ishi ham o'chiriladi.
  Future<WsTranscript> fetch(String fileId) async {
    final gen = _gen;
    final epoch = _epoch[fileId] ?? 0;
    final WsTranscript t;
    try {
      t = await _repo.transcript(fileId);
    } on ApiError catch (e) {
      if (ref.mounted && gen == _gen && (e.status == 404 || e.status == 403)) _forget(fileId);
      rethrow;
    }
    if (ref.mounted && gen == _gen && (_epoch[fileId] ?? 0) == epoch) {
      _store([t]);
      _schedule();
    }
    return t;
  }

  /// Ekran [owner] hozir [files] ni ko'rsatmoqda (fayl ID → daraxtdagi matn).
  /// Ulardan biri navbatda yoki o'girilayotgan bo'lsa — umumiy so'rovchi yuradi.
  void watch(Object owner, Map<String, WsTranscript?> files) {
    final prev = _watched[owner];
    if (prev != null && mapEquals(prev, files)) return;
    if (files.isEmpty) {
      unwatch(owner);
      return;
    }
    _watched[owner] = Map.unmodifiable(files);
    _schedule();
  }

  void unwatch(Object owner) {
    if (_watched.remove(owner) == null) return;
    _schedule();
  }

  /// 429 muddati o'tdi — holat qatori yopiladi.
  void clearLimitIfPast() {
    final until = state.limitedUntil;
    if (until != null && !until.isAfter(DateTime.now())) state = state.copyWith(clearLimit: true);
  }

  // ── Ichki ishlar ──────────────────────────────────────────────────

  void _start(int gen) {
    _running = true;
    try {
      final socket = ref.read(userSocketProvider);
      _events = socket.on('workspace.file_transcript_updated').listen((m) {
        if (gen == _gen) _onEvent(m);
      });
      // Ilova ichidagi bildirishnoma (`transcription.ready|failed`, §6 "Push handling"):
      // matnsiz — o'sha fayl GET bilan qayta o'qiladi.
      _notices = socket.on('notification.created').listen((m) {
        if (gen == _gen) _onNotice(m);
      });
      _reconnects = socket.reconnected.listen((_) {
        if (gen == _gen) unawaited(_refreshActive());
      });
    } catch (_) {
      // Socket yo'q (test) — so'rovchi baribir ishlaydi.
    }
    _life = AppLifecycleListener(
      onHide: () {
        _hidden = true;
        _foreground = false;
        _cancelTimer();
      },
      onResume: () {
        _foreground = true;
        if (!_hidden) return;
        _hidden = false;
        // Fonda kelgan hodisalar yo'qolgan bo'lishi mumkin — hammasi qayta o'qiladi.
        unawaited(_refreshActive());
        _schedule();
      },
    );
    unawaited(_restore(gen));
  }

  void _stop(int gen) {
    if (gen != _gen) return;
    _running = false;
    _cancelTimer();
    _events?.cancel().ignore();
    _notices?.cancel().ignore();
    _reconnects?.cancel().ignore();
    _events = null;
    _notices = null;
    _reconnects = null;
    _life?.dispose();
    _life = null;
    _fetching.clear();
    _ticking = false;
  }

  /// Saqlangan faol ishlar: avval "navbatda" ko'rinadi, keyin har biri qayta o'qiladi.
  Future<void> _restore(int gen) async {
    final saved = await ref.read(wsSttJobStoreProvider).load(_user);
    if (!ref.mounted || gen != _gen || saved.isEmpty) return;
    final placeholders = <WsTranscript>[];
    for (final job in saved) {
      if (_jobs.containsKey(job.fileId)) continue;
      _jobs[job.fileId] = job;
      if (!state.items.containsKey(job.fileId)) {
        placeholders.add(
          WsTranscript(
            fileId: job.fileId,
            status: WsSttStatus.queued,
            jobId: job.jobId,
            language: job.language,
            requestedAt: job.requestedAt,
          ),
        );
      }
    }
    if (placeholders.isNotEmpty) {
      state = state.copyWith(items: {...state.items, for (final t in placeholders) t.fileId: t});
    }
    await _refreshIds(saved.map((j) => j.fileId));
  }

  /// Qayta ulanish yoki fondan qaytish: saqlangan va ko'rinib turgan faol ishlar.
  Future<void> _refreshActive() => _refreshIds({..._jobs.keys, ..._activeVisible()});

  Future<WsSttOutcome> _send(List<String> ids, WsSttLanguage language, {int skipped = 0, bool again = false}) async {
    final gen = _gen;
    for (final id in ids) {
      _epoch[id] = (_epoch[id] ?? 0) + 1;
    }
    state = state.copyWith(sending: {...state.sending, ...ids});
    try {
      final r = await _repo.transcribe(ids, language);
      if (!ref.mounted || gen != _gen) return const WsSttOutcome();
      _store(r.items);
      _schedule();
      var queued = 0, ready = 0, failed = 0;
      for (final t in r.items) {
        if (t.active) queued++;
        if (t.ready) ready++;
        if (t.failed) failed++;
      }
      return WsSttOutcome(queued: queued, ready: ready, failed: failed, notAudio: skipped);
    } on ApiError catch (e) {
      if (!ref.mounted || gen != _gen) return WsSttOutcome(error: e);
      if (e.status == 415) {
        final detail = dict(e.data['detail']);
        final bad = {...strList(detail['file_ids']), ...strList(e.data['file_ids'])}.where(ids.contains).toSet();
        if (bad.isEmpty) return WsSttOutcome(error: e, notAudio: skipped);
        state = state.copyWith(notAudio: {...state.notAudio, ...bad});
        final rest = [
          for (final id in ids)
            if (!bad.contains(id)) id,
        ];
        // Hammasi rad etildi — qolganlari bir marta qayta yuboriladi.
        if (again && rest.isNotEmpty) return _send(rest, language, skipped: skipped + bad.length);
        return WsSttOutcome(notAudio: skipped + bad.length);
      }
      if (e.status == 429) {
        final until = DateTime.now().add(Duration(seconds: e.retryAfterSec(limitFallback.inSeconds)));
        state = state.copyWith(limitedUntil: until);
        return WsSttOutcome(limitedUntil: until, notAudio: skipped);
      }
      return WsSttOutcome(error: e, notAudio: skipped);
    } catch (e) {
      return WsSttOutcome(error: e, notAudio: skipped);
    } finally {
      if (ref.mounted && gen == _gen) {
        final left = state.sending.difference(ids.toSet());
        if (!setEquals(left, state.sending)) state = state.copyWith(sending: left);
      }
    }
  }

  void _onEvent(Map<String, dynamic> frame) {
    // Maydonlar tepada (§5); ba'zi kadrlarda `data`/`payload` ichida.
    final m = frame['file_id'] != null ? frame : (frame['data'] is Map ? dict(frame['data']) : dict(frame['payload']));
    final t = WsTranscript.fromJson(m);
    if (t.fileId.isEmpty || t.status == WsSttStatus.notRequested) return;
    final cur = state.items[t.fileId];
    if (cur != null && identical(WsTranscript.newer(cur, t), cur)) return;
    _store([t]);
    _schedule();
  }

  /// `notification.created` → `transcription.ready|failed` (`source_type:
  /// workspace_file`): bildirishnoma `notification`, `data` yoki `payload`
  /// ichida; hodisa nomi va id'lar uning `data`/`meta` sida.
  void _onNotice(Map<String, dynamic> frame) {
    final payload = dict(frame['data']).isNotEmpty ? dict(frame['data']) : dict(frame['payload']);
    var n = dict(frame['notification']);
    if (n.isEmpty) n = dict(payload['notification']);
    if (n.isEmpty) n = payload.isNotEmpty ? payload : frame;
    final data = {...dict(n['meta']), ...dict(n['metadata']), ...dict(n['data'])};
    final event = str(pick(data, const ['event']) ?? pick(n, const ['event', 'event_type', 'type'])).trim();
    if (event != 'transcription.ready' && event != 'transcription.failed') return;
    if (str(data['source_type'] ?? n['source_type']).trim() != 'workspace_file') return;
    final id = str(data['file_id'] ?? n['file_id']).trim();
    if (id.isNotEmpty) unawaited(_refreshIds([id]));
  }

  /// Holatlarni yozadi va saqlangan ishlarni yangilaydi (faol — qo'shiladi, yakunlangan — o'chiriladi).
  void _store(Iterable<WsTranscript> list) {
    final items = {...state.items};
    var changed = false;
    var jobsChanged = false;
    for (final t in list) {
      if (t.fileId.isEmpty) continue;
      if (items[t.fileId] != t) {
        items[t.fileId] = t;
        changed = true;
      }
      if (t.active) {
        final prev = _jobs[t.fileId];
        if (prev == null || prev.jobId != t.jobId) {
          _jobs[t.fileId] = WsSttJob(
            fileId: t.fileId,
            jobId: t.jobId,
            language: t.language,
            requestedAt: t.requestedAt ?? prev?.requestedAt ?? DateTime.now().toUtc(),
          );
          jobsChanged = true;
        }
      } else if (_jobs.remove(t.fileId) != null) {
        jobsChanged = true;
      }
    }
    if (changed) state = state.copyWith(items: items);
    if (jobsChanged) unawaited(ref.read(wsSttJobStoreProvider).save(_user, _jobs.values.toList()));
  }

  /// Fayl endi yo'q yoki ruxsat yo'q (404/403): kuzatuvdan chiqadi.
  void _forget(String id) {
    if (_jobs.remove(id) != null) unawaited(ref.read(wsSttJobStoreProvider).save(_user, _jobs.values.toList()));
    final cur = state.items[id];
    if (cur != null && cur.active) {
      state = state.copyWith(items: {...state.items}..remove(id));
    }
  }

  Future<void> _refreshIds(Iterable<String> ids) async {
    final queue = [
      for (final id in {...ids})
        if (!_fetching.contains(id)) id,
    ];
    if (queue.isEmpty) return;
    var next = 0;
    Future<void> worker() async {
      while (next < queue.length && ref.mounted && _running) {
        await _fetchQuiet(queue[next++]);
      }
    }

    await Future.wait([for (var i = 0; i < math.min(maxPerTick, queue.length); i++) worker()]);
    if (ref.mounted) _schedule();
  }

  /// Bitta faylni jimgina qayta o'qiydi (xato — keyingi tikda yana).
  Future<void> _fetchQuiet(String id) async {
    if (!_fetching.add(id)) return;
    final gen = _gen;
    final epoch = _epoch[id] ?? 0;
    try {
      final t = await _repo.transcript(id);
      if (!ref.mounted || gen != _gen || (_epoch[id] ?? 0) != epoch) return;
      _store([t]);
    } on ApiError catch (e) {
      if (!ref.mounted || gen != _gen) return;
      if (e.status == 404 || e.status == 403) _forget(id);
    } catch (_) {
      // Keyingi tikda yana urinadi.
    } finally {
      if (gen == _gen) _fetching.remove(id);
    }
  }

  /// Ko'rinib turgan, navbatdagi yoki o'girilayotgan fayllar (yuborilayotgani — yo'q).
  List<String> _activeVisible() {
    final out = <String>{};
    for (final files in _watched.values) {
      for (final e in files.entries) {
        if (state.sending.contains(e.key)) continue;
        final t = WsTranscript.newer(state.items[e.key], e.value);
        if (t != null && t.active) out.add(e.key);
      }
    }
    return out.toList();
  }

  void _schedule() {
    if (!_running || !_foreground) {
      _cancelTimer();
      return;
    }
    if (_ticking) return;
    if (_activeVisible().isEmpty) {
      _cancelTimer();
      return;
    }
    _timer ??= Timer(pollEvery, () => unawaited(_tick()));
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    _timer = null;
    if (!ref.mounted || !_running || !_foreground) return;
    final active = _activeVisible()..sort();
    if (active.isEmpty) return;
    final processing = [
      for (final id in active)
        if (_statusOf(id) == WsSttStatus.processing) id,
    ];
    final queued = [
      for (final id in active)
        if (!processing.contains(id)) id,
    ];
    final pick = processing.take(maxPerTick).toList();
    if (pick.length < maxPerTick && queued.isNotEmpty) {
      final room = math.min(maxPerTick - pick.length, queued.length);
      for (var i = 0; i < room; i++) {
        pick.add(queued[(_turn + i) % queued.length]);
      }
      _turn = (_turn + room) % queued.length;
    }
    _ticking = true;
    try {
      await Future.wait([for (final id in pick) _fetchQuiet(id)]);
    } finally {
      _ticking = false;
      if (ref.mounted) _schedule();
    }
  }

  WsSttStatus _statusOf(String id) {
    WsTranscript? remote;
    for (final files in _watched.values) {
      remote ??= files[id];
    }
    return WsTranscript.newer(state.items[id], remote)?.status ?? WsSttStatus.notRequested;
  }
}
