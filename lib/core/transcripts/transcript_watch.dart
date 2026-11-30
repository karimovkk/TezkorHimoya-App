import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'transcript_api.dart';
import 'transcript_events.dart';
import 'transcript_jobs.dart';

/// Ilova bo'yi tirik turadi (`app.dart`): saqlangan qo'ng'iroq ishlarini
/// tiklaydi (§6 "Resume or reconnect"). Ilova ochilganda va socket qayta
/// ulanganda har biri `GET` bilan tekshiriladi; `transcription.*`
/// bildirishnomasi yoki to'liq `call.recording_transcript_updated` kelganda
/// ham. Ish tugagan (`ready` / `failed`) yoki endi so'rab bo'lmaydigan
/// (403/404/409) bo'lsa — yozuv o'chiriladi. Fonda hech narsa so'ralmaydi.
///
/// Ovozli xabar ishlarini ularning panellari o'zi tiklaydi (chat ochilganda).
final transcriptWatchProvider = Provider<void>((ref) {
  final owner = ref.watch(transcriptOwnerProvider);
  if (owner == null || owner.isEmpty) return;
  final checking = <String>{};
  var disposed = false;

  Future<void> check(TranscriptJobRecord r) async {
    if (disposed || !checking.add(r.key)) return;
    try {
      final t = await ref.read(transcriptApiProvider).fetchCall(r.roomId, r.itemId);
      if (!disposed && !t.active) ref.read(transcriptJobsProvider.notifier).drop(r.key);
    } on ApiError catch (e) {
      if (!disposed && (e.isForbidden || e.isNotFound || e.isConflict)) {
        ref.read(transcriptJobsProvider.notifier).drop(r.key);
      }
    } catch (_) {
      // Keyingi ulanishda yana tekshiriladi.
    } finally {
      checking.remove(r.key);
    }
  }

  void checkAll() {
    if (disposed) return;
    for (final r in ref.read(transcriptJobsProvider).values.toList()) {
      if (r.source == TranscriptSource.callRecording) unawaited(check(r));
    }
  }

  TranscriptJobRecord? callRecord(String roomId, String callId) {
    for (final r in ref.read(transcriptJobsProvider).values) {
      if (r.source == TranscriptSource.callRecording && r.itemId == callId && (roomId.isEmpty || r.roomId == roomId)) {
        return r;
      }
    }
    return null;
  }

  final frames = ref.watch(transcriptFramesProvider).listen((frame) {
    switch (TranscriptEvent.parse(frame)) {
      case CallTranscriptEvent(:final roomId, :final callId, :final transcript):
        final r = callRecord(roomId, callId);
        if (r == null) return;
        if (transcript != null && !transcript.active) {
          ref.read(transcriptJobsProvider.notifier).drop(r.key);
        } else {
          unawaited(check(r));
        }
      case TranscriptNotice(:final isCall, :final roomId, :final callId) when isCall:
        final r = callRecord(roomId, callId);
        if (r != null) unawaited(check(r));
      default:
        return;
    }
  }, onError: (Object _) {});
  final reconnects = ref.watch(transcriptReconnectsProvider).listen((_) => checkAll(), onError: (Object _) {});
  ref.onDispose(() {
    disposed = true;
    unawaited(frames.cancel());
    unawaited(reconnects.cancel());
  });
  // Ilova ochildi (yoki hisobga kirildi): saqlangan ishlar.
  scheduleMicrotask(checkAll);
});
