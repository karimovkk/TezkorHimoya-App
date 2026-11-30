import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'transcript.dart';
import 'transcript_api.dart';
import 'transcript_events.dart';
import 'transcript_jobs.dart';
import 'transcript_poller.dart';

/// Qo'ng'iroq: xona va qo'ng'iroq id'si.
typedef CallTranscriptRef = ({String roomId, String callId});

/// Qo'ng'iroq yozuvi matnining tili (§4.3): avtomatik (standart), o'zbekcha
/// yoki ruscha. Natija o'zbekchada doim lotinda.
enum CallTranscriptLang {
  auto('auto'),
  uz('uz'),
  ru('ru');

  const CallTranscriptLang(this.code);

  final String code;

  static CallTranscriptLang of(String code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return auto;
  }
}

/// Nega matn so'rab bo'lmaydi (xato emas — holat).
enum CallTranscriptBlock {
  /// 409 `recording_in_progress`: yozuv hali davom etmoqda.
  recordingInProgress,

  /// 409 `recording_not_on_server`: yozuv faqat telefonda (`local_audio`)
  /// yoki fayl hali yozilmagan.
  notStored,

  /// 403 `recording_transcript_forbidden`: mijoz roli.
  forbidden,

  /// 403 `not_participant`.
  notParticipant,

  /// 404 `call_not_found`.
  notFound,
}

/// Qo'ng'iroq matni ekrani holati.
@immutable
class CallTranscriptState {
  const CallTranscriptState({
    this.transcript = Transcript.none,
    this.loaded = false,
    this.sending = false,
    this.block,
    this.error,
    this.loadError,
    this.retryAt,
    this.lang = CallTranscriptLang.auto,
  });

  final Transcript transcript;

  /// Birinchi `GET` tugadi (holat ma'lum).
  final bool loaded;

  /// `POST` ketmoqda.
  final bool sending;
  final CallTranscriptBlock? block;

  /// Oxirgi `POST` xatosi (internet, 5xx, 422, 429): sababi va "Qayta urinish".
  final Object? error;

  /// Holatni o'qib bo'lmadi (`GET` xatosi): sahifa xato holatida.
  final Object? loadError;

  /// 429: shu paytgacha yangi so'rov yo'q.
  final DateTime? retryAt;

  /// Oxirgi tanlangan til ("Qayta urinish" shu til bilan).
  final CallTranscriptLang lang;

  /// Javob kutilmoqda (so'rov ketmoqda yoki ish navbatda / o'girilmoqda).
  bool get waiting => sending || transcript.active;

  CallTranscriptState copyWith({
    Transcript? transcript,
    bool? loaded,
    bool? sending,
    CallTranscriptBlock? block,
    bool clearBlock = false,
    Object? error,
    bool clearError = false,
    Object? loadError,
    bool clearLoadError = false,
    DateTime? retryAt,
    bool clearRetry = false,
    CallTranscriptLang? lang,
  }) => CallTranscriptState(
    transcript: transcript ?? this.transcript,
    loaded: loaded ?? this.loaded,
    sending: sending ?? this.sending,
    block: clearBlock ? null : (block ?? this.block),
    error: clearError ? null : (error ?? this.error),
    loadError: clearLoadError ? null : (loadError ?? this.loadError),
    retryAt: clearRetry ? null : (retryAt ?? this.retryAt),
    lang: lang ?? this.lang,
  );

  @override
  bool operator ==(Object other) =>
      other is CallTranscriptState &&
      other.transcript == transcript &&
      other.loaded == loaded &&
      other.sending == sending &&
      other.block == block &&
      other.error == error &&
      other.loadError == loadError &&
      other.retryAt == retryAt &&
      other.lang == lang;

  @override
  int get hashCode => Object.hash(transcript, loaded, sending, block, error, loadError, retryAt, lang);
}

/// 429 da `Retry-After` bo'lmasa — shuncha soniya.
const callTranscriptRetryFallbackSec = 60;

/// Bitta qo'ng'iroq yozuvining matni (faqat advokat va yurist ko'radi).
///
/// - Ochilganda `GET` (holat va tayyor matn).
/// - "Matnga o'girish" → [request] (`POST`): 200 — matn, 202 — navbatda;
///   ish `Prefs` ga yoziladi ([transcriptJobsProvider]).
/// - Ish ketayotganda: `call.recording_transcript_updated` (to'liq — darhol;
///   qisqasi — `GET`), `transcription.*` bildirishnomasi — `GET`, va ekranda
///   ko'rinib tursa — umumiy so'rovchi ([transcriptPollerProvider]) har 5 s.
/// - `ready` yoki `failed` — yozuv o'chiriladi.
final callTranscriptProvider = NotifierProvider.autoDispose
    .family<CallTranscriptController, CallTranscriptState, CallTranscriptRef>(CallTranscriptController.new);

class CallTranscriptController extends Notifier<CallTranscriptState> {
  CallTranscriptController(this.target);

  final CallTranscriptRef target;

  StreamSubscription<Map<String, dynamic>>? _frames;
  late TranscriptPoller _poller;
  bool _listened = true;
  bool _fetching = false;
  bool _fetchAgain = false;

  /// Har [request] da oshadi: eski javob yangisi ustidan yozilmaydi.
  int _gen = 0;

  String get _key => TranscriptJobRecord.keyOf(TranscriptSource.callRecording, target.roomId, target.callId);

  @override
  CallTranscriptState build() {
    _poller = ref.read(transcriptPollerProvider);
    _frames = ref.watch(transcriptFramesProvider).listen(_onFrame, onError: (Object _) {});
    ref.onCancel(() {
      _listened = false;
      _syncPoll();
    });
    ref.onResume(() {
      _listened = true;
      _syncPoll();
    });
    ref.onDispose(() {
      unawaited(_frames?.cancel());
      _frames = null;
      _poller.unwatch(this);
    });
    final record = ref.read(transcriptJobsProvider)[_key];
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(refresh());
    });
    return CallTranscriptState(
      transcript: record == null ? Transcript.none : const Transcript(status: TranscriptStatus.queued),
      lang: CallTranscriptLang.of(record?.lang ?? ''),
    );
  }

  /// Holatni qayta o'qiydi (`GET`). Bir vaqtda bitta; ketayotganida yana
  /// chaqirilsa — tugagach yana bir marta.
  Future<void> refresh() async {
    if (_fetching) {
      _fetchAgain = true;
      return;
    }
    _fetching = true;
    try {
      do {
        _fetchAgain = false;
        await _fetchOnce();
      } while (_fetchAgain && ref.mounted);
    } finally {
      _fetching = false;
    }
  }

  Future<void> _fetchOnce() async {
    final gen = _gen;
    try {
      final t = await ref.read(transcriptApiProvider).fetchCall(target.roomId, target.callId);
      if (!ref.mounted || gen != _gen || state.sending) return;
      _apply(t);
    } on ApiError catch (e) {
      if (!ref.mounted || gen != _gen || state.sending) return;
      final block = _blockOf(e);
      if (block != null) {
        _dropJob();
        state = state.copyWith(loaded: true, block: block, clearError: true, clearLoadError: true);
        _syncPoll();
        return;
      }
      // Ish ketayotgan bo'lsa — keyingi navbatda yana so'raladi, xato ko'rsatilmaydi.
      if (state.transcript.active) return;
      state = state.copyWith(loaded: true, loadError: e);
    } catch (e) {
      if (!ref.mounted || gen != _gen || state.sending || state.transcript.active) return;
      state = state.copyWith(loaded: true, loadError: e);
    }
  }

  /// "Matnga o'girish" (yoki "Qayta urinish"): `POST` [lang] bilan.
  Future<void> request(CallTranscriptLang lang) async {
    if (state.sending || state.transcript.active || state.transcript.ready) return;
    final at = state.retryAt;
    final now = ref.read(transcriptClockProvider)();
    if (at != null && now.isBefore(at)) return;
    final gen = ++_gen;
    state = state.copyWith(
      sending: true,
      lang: lang,
      clearError: true,
      clearLoadError: true,
      clearBlock: true,
      clearRetry: true,
    );
    try {
      final t = await ref.read(transcriptApiProvider).requestCall(target.roomId, target.callId, language: lang.code);
      if (!ref.mounted || gen != _gen) return;
      state = state.copyWith(sending: false);
      if (t.active) {
        ref
            .read(transcriptJobsProvider.notifier)
            .put(
              TranscriptJobRecord(
                source: TranscriptSource.callRecording,
                roomId: target.roomId,
                itemId: target.callId,
                jobId: t.jobId,
                lang: lang.code,
                requestedAt: now,
              ),
            );
      }
      _apply(t);
    } on ApiError catch (e) {
      if (!ref.mounted || gen != _gen) return;
      final block = _blockOf(e);
      if (block != null) {
        state = state.copyWith(sending: false, loaded: true, block: block);
      } else if (e.isRateLimited) {
        final wait = Duration(seconds: e.retryAfterSec(callTranscriptRetryFallbackSec));
        state = state.copyWith(sending: false, loaded: true, error: e, retryAt: now.add(wait));
      } else {
        state = state.copyWith(sending: false, loaded: true, error: e);
      }
    } catch (e) {
      if (!ref.mounted || gen != _gen) return;
      state = state.copyWith(sending: false, loaded: true, error: e);
    }
  }

  /// Yangi holat: tugagan bo'lsa yozuv o'chadi, ketayotgan bo'lsa — kuzatiladi.
  void _apply(Transcript t) {
    if (!t.active) _dropJob();
    state = state.copyWith(transcript: t, loaded: true, clearError: true, clearLoadError: true, clearBlock: true);
    _syncPoll();
  }

  void _dropJob() => ref.read(transcriptJobsProvider.notifier).drop(_key);

  /// Ekranda ko'rinib tursa va ish ketayotgan bo'lsa — umumiy so'rovchida.
  void _syncPoll() {
    if (_listened && state.transcript.active && !state.sending) {
      _poller.watch(this, refresh);
    } else {
      _poller.unwatch(this);
    }
  }

  void _onFrame(Map<String, dynamic> frame) {
    final e = TranscriptEvent.parse(frame);
    switch (e) {
      case CallTranscriptEvent(:final roomId, :final callId, :final transcript)
          when roomId == target.roomId && callId == target.callId:
        if (state.sending) return;
        if (transcript != null && !transcript.active) {
          _apply(transcript);
        } else {
          unawaited(refresh());
        }
      case TranscriptNotice(:final isCall, :final roomId, :final callId)
          when isCall && callId == target.callId && (roomId.isEmpty || roomId == target.roomId):
        unawaited(refresh());
      default:
        return;
    }
  }

  /// 409 / 403 / 404 → holat (null — oddiy xato).
  static CallTranscriptBlock? _blockOf(ApiError e) {
    final code = e.errorCode.isNotEmpty ? e.errorCode : str(e.data['code']).trim();
    if (e.isConflict) {
      if (code == 'recording_in_progress') return CallTranscriptBlock.recordingInProgress;
      return CallTranscriptBlock.notStored;
    }
    if (e.isForbidden) {
      return code == 'not_participant' ? CallTranscriptBlock.notParticipant : CallTranscriptBlock.forbidden;
    }
    if (e.isNotFound) return CallTranscriptBlock.notFound;
    return null;
  }
}
