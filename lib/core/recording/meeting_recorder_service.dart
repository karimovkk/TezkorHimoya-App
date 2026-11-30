import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_mixer.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/core/recording/recorder_clock.dart';
import 'package:tezkor_himoya_app/core/recording/recorder_events.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

export 'package:tezkor_himoya_app/core/recording/recorder_events.dart';

/// Ovoz faylini ochuvchi (standart — [WavWriter.create]; testlarda soxtasi).
typedef PcmSinkFactory = Future<PcmSink> Function(File file);

final pcmSinkFactoryProvider = Provider<PcmSinkFactory>((ref) => WavWriter.create);

/// Yozuvchi (qo'ng'iroq mantig'i shu interfeys orqali ishlatadi; testlarda soxtasi).
abstract interface class MeetingRecorder {
  /// Hozir yozilmoqda (to'xtatilayotgani emas).
  bool get isRecording;

  /// Yozilayotgan yoki to'xtatilayotgan yozuv id'si.
  String? get activeId;

  Stream<RecorderEvent> get events;

  /// Oldingi yozuv saqlanib bo'lguncha (bo'sh bo'lsa — darhol).
  Future<void> get idle;

  /// Yangi yozuv. Xato — [RecorderStartException].
  Future<RecordingDraft> start({
    required String userId,
    String title = '',
    String? roomId,
    String? callId,
    RecorderRole role = RecorderRole.seller,
    List<String> consentBy = const [],
    List<String> notified = const [],
    List<String> consentIds = const [],
    List<String> notifiedIds = const [],
  });

  /// Hozirgi ovoz manbalari (kalit → manba). Yo'qolgan yoki almashgan
  /// manbaning kadrlari darhol tashlanadi; qayta ulash ketma-ket.
  void setSources(Map<String, PcmSource> sources);

  /// Yozuv davomida kelgan kech rozilik (yon faylga yoziladi; ismlar va
  /// hisob id'lari).
  void updateConsent({
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  });

  /// To'xtatadi. Saqlangan yozuv yoki null (juda qisqa yoki [discard]).
  /// To'xtatish ketayotganda `discard: true` kelsa — o'sha to'xtatish
  /// o'chirishga aylanadi (fayl saqlanib ulgurgan bo'lsa ham o'chadi).
  Future<MeetingRecording?> stop({bool discard = false});

  /// Saqlangan yozuvni o'chiradi (masalan, ilovadagi mijoz yozuv tugagach
  /// kech rad etdi). O'chirilsa — true va [RecorderDiscarded] hodisasi.
  Future<bool> deleteSaved(String userId, String id);
}

/// Uchrashuvni telefonda yozuvchi — ilova yopilguncha tirik (keepAlive):
/// qo'ng'iroq ekrani va uning controlleri yopilsa ham yozuv oxirigacha
/// saqlanadi.
///
/// Har [RecordingFormat.tick] da aralashtirgichdan ([PcmMixer]) devor soati
/// bo'yicha kerakli namunalar faylga ([WavWriter]) yoziladi; 4 soat, xotira
/// to'lishi, boshidagi 6 soniya ovozsizlik va yozish xatosi — o'zi to'xtaydi
/// ([events]).
///
/// Manbalar ([setSources]) diff bo'yicha: yo'qolgan yoki trek/media trek
/// almashgan manba AVVAL uziladi (kutiladi), KEYIN yangisi ulanadi — LiveKit
/// bekor qilish funksiyasi yangi guruhni yetim qoldirmasin ([LiveKitPcmTap]).
/// Ovoz, ismlar va yo'llar log qilinmaydi.
class MeetingRecorderService extends Notifier<RecorderStatus> implements MeetingRecorder {
  final _events = StreamController<RecorderEvent>.broadcast();
  _Session? _s;
  bool _starting = false;
  Future<MeetingRecording?>? _stopping;

  @override
  RecorderStatus build() {
    ref.onDispose(_dispose);
    return const RecorderIdle();
  }

  RecordingsStore get _store => ref.read(recordingsStoreProvider);
  RecorderClock get _clock => ref.read(recorderClockProvider);

  @override
  bool get isRecording => _s != null && _stopping == null;

  @override
  String? get activeId => _s?.draft.id;

  @override
  Stream<RecorderEvent> get events => _events.stream;

  @override
  Future<void> get idle => _stopping?.then<void>((_) {}, onError: (Object _) {}) ?? Future<void>.value();

  /// Yozuv boshidan o'tgan vaqt (yozilmayotgan bo'lsa — nol).
  Duration get elapsed => _s?.elapsed() ?? Duration.zero;

  @override
  Future<RecordingDraft> start({
    required String userId,
    String title = '',
    String? roomId,
    String? callId,
    RecorderRole role = RecorderRole.seller,
    List<String> consentBy = const [],
    List<String> notified = const [],
    List<String> consentIds = const [],
    List<String> notifiedIds = const [],
  }) async {
    if (_s != null || _starting || userId.isEmpty) {
      throw RecorderStartException(userId.isEmpty ? RecorderStartFailure.io : RecorderStartFailure.busy);
    }
    _starting = true;
    try {
      final RecordingDraft draft;
      try {
        draft = await _store.create(
          userId: userId,
          title: title,
          roomId: roomId,
          callId: callId,
          role: role,
          consentBy: consentBy,
          notified: notified,
          consentIds: consentIds,
          notifiedIds: notifiedIds,
        );
      } catch (_) {
        throw const RecorderStartException(RecorderStartFailure.io);
      }
      final PcmSink writer;
      try {
        writer = await ref.read(pcmSinkFactoryProvider)(draft.audio);
      } catch (e) {
        await _store.discard(draft);
        throw RecorderStartException(
          e is WavWriteException && e.kind == WavWriteFailure.diskFull
              ? RecorderStartFailure.diskFull
              : RecorderStartFailure.io,
        );
      }
      final s = _Session(draft: draft, writer: writer, elapsed: _clock.startWatch())
        ..consentBy = List.of(consentBy)
        ..notified = List.of(notified)
        ..consentIds = List.of(consentIds)
        ..notifiedIds = List.of(notifiedIds);
      _s = s;
      s.timer = Timer.periodic(RecordingFormat.tick, (_) => _tick(s));
      if (ref.mounted) state = RecorderActive(id: draft.id, callId: callId, startedAt: _clock.now());
      return draft;
    } finally {
      _starting = false;
    }
  }

  void _tick(_Session s) {
    if (!identical(_s, s) || s.closing) return;
    final e = s.elapsed();
    final n = s.mixer.due(e);
    if (n > 0) s.writer.add(s.mixer.pull(n));
    final error = s.writer.error;
    if (error != null) {
      unawaited(_auto(s, error.kind == WavWriteFailure.diskFull ? _Auto.diskFull : _Auto.failed));
    } else if (e >= RecordingFormat.maxLength) {
      unawaited(_auto(s, _Auto.limit));
    } else if (!s.gotFrame && e >= RecordingFormat.noAudioAbortAfter) {
      unawaited(_auto(s, _Auto.noAudio));
    }
  }

  @override
  void setSources(Map<String, PcmSource> sources) {
    final s = _s;
    if (s == null || s.closing) return;
    // Darhol (navbatni kutmasdan): yo'qolgan yoki almashgan manba kadrlari
    // tashlanadi — mikrofon o'chirilgan paytdagi ovoz yozilmaydi.
    for (final e in s.attached.entries) {
      final want = sources[e.key];
      if (want == null || !want.sameTrack(e.value.source)) e.value.gated = true;
    }
    s.desired = Map.of(sources);
    s.pump ??= _pump(s);
  }

  Future<void> _pump(_Session s) async {
    try {
      while (s.desired != null && identical(_s, s) && !s.closing) {
        final want = s.desired!;
        s.desired = null;
        await _reconcile(s, want);
      }
    } finally {
      s.pump = null;
    }
  }

  Future<void> _reconcile(_Session s, Map<String, PcmSource> want) async {
    // 1. Avval uzish — har biri kutiladi.
    for (final key in s.attached.keys.toList()) {
      final cur = s.attached[key]!;
      final next = want[key];
      if (next != null && next.sameTrack(cur.source)) continue;
      s.attached.remove(key);
      cur.gated = true;
      await _detach(cur.tap);
      if (next == null) s.mixer.end(key);
    }
    if (!identical(_s, s) || s.closing) return;
    // 2. Keyin ulash.
    for (final e in want.entries) {
      if (s.attached.containsKey(e.key)) continue;
      final PcmTap tap;
      try {
        tap = e.value.createTap();
      } catch (_) {
        continue;
      }
      final a = _Attached(e.value, tap);
      s.attached[e.key] = a;
      final key = e.key;
      try {
        tap.attach((pcm) {
          if (a.gated || !identical(_s, s) || s.closing) return;
          s.gotFrame = true;
          s.mixer.push(key, pcm);
        });
      } catch (_) {
        s.attached.remove(key);
      }
    }
  }

  static Future<void> _detach(PcmTap tap) async {
    try {
      await tap.detach();
    } catch (_) {
      // Trek allaqachon to'xtagan.
    }
  }

  @override
  void updateConsent({
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  }) {
    final s = _s;
    if (s == null) return;
    if (consentBy != null) s.consentBy = List.of(consentBy);
    if (notified != null) s.notified = List.of(notified);
    if (consentIds != null) s.consentIds = List.of(consentIds);
    if (notifiedIds != null) s.notifiedIds = List.of(notifiedIds);
  }

  @override
  Future<MeetingRecording?> stop({bool discard = false}) {
    final s = _s;
    if (s == null) return Future<MeetingRecording?>.value(null);
    // Ketayotgan oddiy to'xtatish ham o'chirishga aylanadi (kech rad etish).
    if (discard) s.discard = true;
    return _stopping ??= _finish(s);
  }

  @override
  Future<bool> deleteSaved(String userId, String id) async {
    if (userId.isEmpty || id.isEmpty || id == activeId) return false;
    try {
      await _store.delete(userId, id);
    } catch (_) {
      return false;
    }
    _emit(RecorderDiscarded(id));
    return true;
  }

  Future<void> _auto(_Session s, _Auto reason) async {
    if (!identical(_s, s) || _stopping != null) return;
    if (reason == _Auto.noAudio) s.discard = true;
    await (_stopping = _finish(s, reason: reason));
  }

  /// [_Session.discard] oxirigacha tekshiriladi: to'xtatish paytida kelgan
  /// o'chirish so'rovi ham bajariladi (saqlangan bo'lsa — fayllar o'chadi).
  Future<MeetingRecording?> _finish(_Session s, {_Auto? reason}) async {
    s.closing = true;
    s.timer?.cancel();
    final elapsed = s.elapsed();
    final id = s.draft.id;
    if (ref.mounted) state = RecorderFinishing(id: id, callId: s.draft.recording.callId);
    MeetingRecording? rec;
    try {
      try {
        await s.pump;
      } catch (_) {}
      for (final a in s.attached.values) {
        a.gated = true;
      }
      // Avval ovoz to'xtaydi, keyin fayl yopiladi.
      for (final a in s.attached.values.toList()) {
        await _detach(a.tap);
      }
      s.attached.clear();
      s.writer.add(s.mixer.drain(elapsed));
      final bytes = await s.writer.close();
      final keep = !s.discard && bytes >= RecordingsStore.minBytes;
      try {
        if (keep) {
          rec = await _store.finalize(
            s.draft,
            dataBytes: bytes,
            consentBy: s.consentBy,
            notified: s.notified,
            consentIds: s.consentIds,
            notifiedIds: s.notifiedIds,
          );
        }
        if (!keep || s.discard) {
          // O'chirish so'rovi saqlash paytida kelgan bo'lsa ham.
          await _store.discard(s.draft);
          rec = null;
        }
      } catch (_) {
        // Yon fayl yozilmadi: ovoz qoladi, ro'yxat uni "Tiklangan" qiladi.
        rec = null;
      }
      final discard = s.discard;
      _emit(switch (reason) {
        null when discard => RecorderDiscarded(id),
        null => rec != null ? RecorderSaved(id, rec) : RecorderTooShort(id),
        _Auto.limit => RecorderLimit(id, rec),
        _Auto.diskFull => RecorderDiskFull(id, rec),
        _Auto.noAudio => RecorderNoAudio(id),
        _Auto.failed => RecorderFailed(id, rec),
      });
      return rec;
    } finally {
      if (identical(_s, s)) _s = null;
      _stopping = null;
      if (ref.mounted) state = const RecorderIdle();
    }
  }

  void _emit(RecorderEvent e) {
    if (!_events.isClosed) _events.add(e);
  }

  void _dispose() {
    final s = _s;
    _s = null;
    if (s != null) {
      s.closing = true;
      s.timer?.cancel();
      for (final a in s.attached.values) {
        a.gated = true;
        unawaited(_detach(a.tap));
      }
      unawaited(s.writer.close());
    }
    unawaited(_events.close());
  }
}

enum _Auto { limit, diskFull, noAudio, failed }

class _Session {
  _Session({required this.draft, required this.writer, required this.elapsed});

  final RecordingDraft draft;
  final PcmSink writer;
  final Duration Function() elapsed;
  final mixer = PcmMixer();
  final attached = <String, _Attached>{};
  Map<String, PcmSource>? desired;
  Future<void>? pump;
  Timer? timer;
  bool gotFrame = false;
  bool closing = false;

  /// Yozuv saqlanmaydi (bekor, ovozsiz yoki kech rad etish).
  bool discard = false;
  List<String> consentBy = const [];
  List<String> notified = const [];
  List<String> consentIds = const [];
  List<String> notifiedIds = const [];
}

class _Attached {
  _Attached(this.source, this.tap);

  final PcmSource source;
  final PcmTap tap;

  /// true — kadrlar tashlanadi (manba uzilmoqda yoki almashgan).
  bool gated = false;
}

/// Yagona yozuvchi (keepAlive — qo'ng'iroq yopilsa ham yozuv saqlanadi).
final meetingRecorderProvider = NotifierProvider<MeetingRecorderService, RecorderStatus>(MeetingRecorderService.new);
