import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

/// Matn manbasi (`source_type`).
enum TranscriptSource {
  /// Chatdagi ovozli xabar.
  voiceMessage('voice_message'),

  /// Qo'ng'iroqning Tezkor Himoya'dagi yozuvi.
  callRecording('call_recording');

  const TranscriptSource(this.code);

  final String code;

  static TranscriptSource? of(String code) {
    for (final s in values) {
      if (s.code == code) return s;
    }
    return null;
  }
}

/// Ketayotgan bitta ish (§6 "Persist active jobs"): manba, id'lar, til va
/// so'ralgan vaqt. Matn hech qachon yozilmaydi.
@immutable
class TranscriptJobRecord {
  const TranscriptJobRecord({
    required this.source,
    required this.roomId,
    required this.itemId,
    required this.requestedAt,
    this.jobId = '',
    this.lang = '',
  });

  final TranscriptSource source;
  final String roomId;

  /// Ovozli xabarda — `message_id`, qo'ng'iroqda — `call_id`.
  final String itemId;
  final String jobId;

  /// So'ralgan til (`uz`, `uz_cyrl`, `ru`, `auto`).
  final String lang;
  final DateTime requestedAt;

  String get key => keyOf(source, roomId, itemId);

  static String keyOf(TranscriptSource source, String roomId, String itemId) => '${source.code}:$roomId/$itemId';

  Map<String, Object?> toJson() => {
    'source_type': source.code,
    'room_id': roomId,
    if (source == TranscriptSource.voiceMessage) 'message_id': itemId else 'call_id': itemId,
    if (jobId.isNotEmpty) 'job_id': jobId,
    if (lang.isNotEmpty) 'lang': lang,
    'requested_at': requestedAt.millisecondsSinceEpoch,
  };

  static TranscriptJobRecord? fromJson(Object? raw) {
    final d = dict(raw);
    final source = TranscriptSource.of(str(d['source_type']));
    if (source == null) return null;
    final room = str(d['room_id']).trim();
    final item = str(source == TranscriptSource.voiceMessage ? d['message_id'] : d['call_id']).trim();
    final at = intOrNull(d['requested_at']);
    if (room.isEmpty || item.isEmpty || at == null) return null;
    return TranscriptJobRecord(
      source: source,
      roomId: room,
      itemId: item,
      jobId: str(d['job_id']).trim(),
      lang: str(d['lang']).trim(),
      requestedAt: DateTime.fromMillisecondsSinceEpoch(at),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TranscriptJobRecord &&
      other.source == source &&
      other.roomId == roomId &&
      other.itemId == itemId &&
      other.jobId == jobId &&
      other.lang == lang &&
      other.requestedAt == requestedAt;

  @override
  int get hashCode => Object.hash(source, roomId, itemId, jobId, lang, requestedAt);
}

/// Joriy hisob (chiqishda — null): ishlar shu hisobniki.
final transcriptOwnerProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null)),
);

/// Hozirgi vaqt (testlarda — soxta soat).
final transcriptClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// `/ws/users/me` kadrlari (testlarda — soxta oqim).
final transcriptFramesProvider = Provider<Stream<Map<String, dynamic>>>((ref) => ref.watch(userSocketProvider).events);

/// Socket qayta ulandi (o'tkazib yuborilgan hodisalar `GET` bilan tiklanadi).
final transcriptReconnectsProvider = Provider<Stream<void>>((ref) => ref.watch(userSocketProvider).reconnected);

/// Ketayotgan ishlar: kalit ([TranscriptJobRecord.key]) → yozuv. `Prefs` da
/// (`stt_jobs`) egasining id'si bilan saqlanadi. Ilova qayta ochilganda va
/// socket qayta ulanganda har biri `GET` bilan tekshiriladi
/// (`transcriptWatchProvider`). `ready` yoki `failed` bo'lgach — o'chiriladi.
final transcriptJobsProvider = NotifierProvider<TranscriptJobs, Map<String, TranscriptJobRecord>>(TranscriptJobs.new);

class TranscriptJobs extends Notifier<Map<String, TranscriptJobRecord>> {
  /// Bundan eski yozuv — eskirgan (backend ishni o'zi `stt_stale` bilan yopadi).
  static const maxAge = Duration(hours: 24);

  /// Ko'pi bilan shuncha yozuv (eng eskisi chiqadi).
  static const maxJobs = 40;

  String? _owner;

  @override
  Map<String, TranscriptJobRecord> build() {
    final owner = _owner = ref.watch(transcriptOwnerProvider);
    if (owner == null || owner.isEmpty) return const {};
    return _read(owner);
  }

  /// Xotira (o'qib bo'lmasa — null: ishlar faqat shu ochilishda esda).
  Prefs? _prefs() {
    try {
      return ref.read(prefsProvider);
    } catch (_) {
      return null;
    }
  }

  Map<String, TranscriptJobRecord> _read(String owner) {
    final raw = _prefs()?.sttJobs;
    if (raw == null || raw.isEmpty) return const {};
    try {
      final j = dict(jsonDecode(raw));
      if (str(j['u']) != owner) return const {};
      final now = ref.read(transcriptClockProvider)();
      final out = <String, TranscriptJobRecord>{};
      for (final item in listOf(j['jobs'])) {
        final r = TranscriptJobRecord.fromJson(item);
        if (r == null || now.difference(r.requestedAt) > maxAge) continue;
        out[r.key] = r;
      }
      return out;
    } on FormatException {
      return const {};
    }
  }

  TranscriptJobRecord? of(TranscriptSource source, String roomId, String itemId) =>
      state[TranscriptJobRecord.keyOf(source, roomId, itemId)];

  void put(TranscriptJobRecord record) {
    if ((_owner ?? '').isEmpty) return;
    final next = Map<String, TranscriptJobRecord>.of(state)
      ..remove(record.key)
      ..[record.key] = record;
    while (next.length > maxJobs) {
      next.remove(next.keys.first);
    }
    state = next;
    _save();
  }

  void drop(String key) {
    if (!state.containsKey(key)) return;
    state = Map<String, TranscriptJobRecord>.of(state)..remove(key);
    _save();
  }

  void _save() {
    final owner = _owner;
    if (owner == null || owner.isEmpty) return;
    final prefs = _prefs();
    if (prefs == null) return;
    final json = state.isEmpty
        ? null
        : jsonEncode({
            'u': owner,
            'jobs': [for (final r in state.values) r.toJson()],
          });
    unawaited(prefs.setSttJobs(json).then<void>((_) {}, onError: (Object _) {}));
  }
}
