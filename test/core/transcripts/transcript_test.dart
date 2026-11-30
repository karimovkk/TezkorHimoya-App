import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_recording_tag.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_events.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_poller.dart';

// Matnga o'girish yadrosi (backend STT 2026-11-23): javob shakli (§4.1),
// hodisalar (§5), sabablar (§4.7), qo'ng'iroq yozuvi turi, saqlanadigan ishlar
// (§6 — faqat id'lar) va bitta umumiy so'rovchi. Tarmoq yo'q.

class _Owner extends Notifier<String?> {
  @override
  String? build() => 'u1';

  void set(String? v) => state = v;
}

final _owner = NotifierProvider<_Owner, String?>(_Owner.new);

void main() {
  group('Transcript (§4.1)', () {
    test('the documented ready object', () {
      final t = Transcript.fromJson({
        'status': 'ready',
        'text': 'Assalomu alaykum, shartnoma tayyor',
        'lang': 'uz_latn',
        'confidence': 0.97,
        'duration_seconds': 12.5,
        'segments': [
          {'start': 0.0, 'end': 4.2, 'text': 'Assalomu alaykum'},
          {'start': 4.2, 'end': 12.5, 'text': 'shartnoma tayyor'},
          {'start': 13, 'end': 14, 'text': '  '},
        ],
        'job_id': 'b6f1',
        'error_code': '',
        'completed_at': '2026-11-23T10:15:02.123456+00:00',
        'retry_after': null,
      });
      expect(t.ready, isTrue);
      expect(t.active, isFalse);
      expect(t.text, 'Assalomu alaykum, shartnoma tayyor');
      expect(t.lang, 'uz_latn');
      expect(t.confidence, 0.97);
      expect(t.durationSeconds, 12.5);
      expect(t.segments, const [
        TranscriptSegment(start: 0, end: 4.2, text: 'Assalomu alaykum'),
        TranscriptSegment(start: 4.2, end: 12.5, text: 'shartnoma tayyor'),
      ]);
      expect(t.jobId, 'b6f1');
      expect(t.completedAt, DateTime.utc(2026, 11, 23, 10, 15, 2, 123, 456));
      expect(t.retryAfter, isNull);
      expect(t.noSpeech, isFalse);
      expect(t.toString(), isNot(contains('shartnoma')), reason: 'matn logga chiqmasin');
    });

    test('job fields (202), failed, empty, no_requested, workspace nesting and odd values', () {
      final q = Transcript.fromJson({'job_id': 'j1', 'status': 'queued', 'retry_after': 5, 'language': 'auto'});
      expect(q.status, TranscriptStatus.queued);
      expect(q.active, isTrue);
      expect(q.retryAfter, 5);
      expect(Transcript.fromJson({'status': 'processing'}).active, isTrue);
      final f = Transcript.fromJson({'status': 'failed', 'error_code': 'stt_busy'});
      expect(f.failed, isTrue);
      expect(TranscriptFailure.of(f.errorCode), TranscriptFailure.busy);
      expect(Transcript.fromJson({'status': 'ready', 'text': ''}).noSpeech, isTrue);
      expect(Transcript.fromJson({'status': 'not_requested'}).status, TranscriptStatus.notRequested);
      expect(Transcript.fromJson(null), Transcript.none);
      expect(Transcript.fromJson({'status': 'mystery'}).status, TranscriptStatus.notRequested);
      expect(Transcript.fromJson({'text': 'Salom'}).ready, isTrue, reason: 'holatsiz matn — tayyor');
      final ws = Transcript.fromJson({
        'id': 'f1',
        'transcribable': true,
        'transcript': {'status': 'ready', 'text': 'Fayl matni'},
      });
      expect(ws.text, 'Fayl matni');
      final odd = Transcript.fromJson({'status': 'ready', 'text': 'x', 'confidence': 7, 'duration_seconds': -3});
      expect(odd.confidence, 1);
      expect(odd.durationSeconds, isNull);
    });

    test('failure codes (§4.7)', () {
      expect(TranscriptFailure.of('stt_audio_unreadable'), TranscriptFailure.unreadable);
      expect(TranscriptFailure.of('stt_audio_too_long'), TranscriptFailure.tooLong);
      expect(TranscriptFailure.of('stt_media_not_found'), TranscriptFailure.missing);
      expect(TranscriptFailure.of('file_storage_missing'), TranscriptFailure.missing);
      expect(TranscriptFailure.of('stt_stale'), TranscriptFailure.stale);
      expect(TranscriptFailure.of('stt_busy'), TranscriptFailure.busy);
      for (final c in ['stt_unavailable', 'stt_invalid_response', 'stt_failed', 'stt_new_thing', '']) {
        expect(TranscriptFailure.of(c), TranscriptFailure.failed, reason: c);
      }
    });
  });

  group('events (§5)', () {
    test('secure_chat.message.transcript', () {
      final e = TranscriptEvent.parse({
        'event': 'secure_chat.message.transcript',
        'room_id': 'r1',
        'message_id': 'm1',
        'status': 'ready',
        'text': 'Матн',
        'lang': 'uz_cyrl',
        'segments': [],
        'job_id': 'j3',
      });
      expect(e, isA<VoiceTranscriptEvent>());
      final v = e! as VoiceTranscriptEvent;
      expect((v.roomId, v.messageId), ('r1', 'm1'));
      expect(v.transcript.text, 'Матн');
      expect(TranscriptEvent.parse({'event': 'secure_chat.message.transcript', 'room_id': 'r1'}), isNull);
    });

    test('call.recording_transcript_updated: full (requester) vs summary (room / call channel)', () {
      final full = TranscriptEvent.parse({
        'event': 'call.recording_transcript_updated',
        'room_id': 'r1',
        'call_id': 'c1',
        'status': 'ready',
        'text': 'Matn',
        'segments': [],
      })!;
      expect((full as CallTranscriptEvent).transcript?.text, 'Matn');
      final summary = TranscriptEvent.parse({
        'event': 'call.recording_transcript_updated',
        'room_id': 'r1',
        'call_id': 'c1',
        'status': 'ready',
        'job_id': 'j2',
        'error_code': '',
        'retry_after': null,
      })!;
      expect((summary as CallTranscriptEvent).transcript, isNull, reason: 'matnsiz — GET kerak');
      expect(summary.status, TranscriptStatus.ready);
    });

    test('notification.created with transcription.ready / .failed (no text in it)', () {
      final ready = TranscriptEvent.parse({
        'event': 'notification.created',
        'notification': {
          'id': 'n1',
          'data': {
            'event': 'transcription.ready',
            'source_type': 'call_recording',
            'call_id': 'c1',
            'room_id': 'r1',
            'job_id': 'j2',
            'status': 'ready',
          },
        },
      });
      expect(ready, isA<TranscriptNotice>());
      final n = ready! as TranscriptNotice;
      expect(n.ready, isTrue);
      expect(n.isCall, isTrue);
      expect((n.roomId, n.callId, n.jobId), ('r1', 'c1', 'j2'));
      final file =
          TranscriptEvent.parse({
                'event': 'notification.created',
                'data': {
                  'notification': {
                    'meta': {'event': 'transcription.failed', 'source_type': 'workspace_file', 'file_id': 'f1'},
                  },
                },
              })!
              as TranscriptNotice;
      expect(file.ready, isFalse);
      expect(file.isCall, isFalse);
      expect(file.fileId, 'f1');
      expect(
        TranscriptEvent.parse({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'order_completed'},
          },
        }),
        isNull,
      );
    });
  });

  test('call recording tag: server copy and stopped → transcribable; local_audio never', () {
    expect(
      CallRecordingTag.fromJson(const {'recording_mode': 'server', 'recording_status': 'stopped'}).transcribable(),
      isTrue,
    );
    expect(
      CallRecordingTag.fromJson(const {'recording_mode': 'server', 'recording_status': 'recording'}).transcribable(),
      isFalse,
      reason: 'hali yozilmoqda',
    );
    expect(
      CallRecordingTag.fromJson(const {'recording_mode': 'server', 'recording_status': 'recording'})
          .transcribable(callOver: true),
      isTrue,
      reason: 'qo\'ng\'iroq tugagan',
    );
    expect(
      CallRecordingTag.fromJson(const {'recording_mode': 'local_audio', 'recording_status': 'stopped'}).transcribable(),
      isFalse,
    );
    expect(
      CallRecordingTag.fromJson(const {'recording_download_url': '/x', 'recording_status': 'ready'}).transcribable(),
      isTrue,
      reason: 'turi aytilmagan, lekin nusxa bor',
    );
    expect(CallRecordingTag.fromJson(const {'recording_status': 'off'}).transcribable(callOver: true), isFalse);
    expect(CallRecordingTag.fromJson(const {}), CallRecordingTag.none);
    final merged = CallRecordingTag.merge(CallRecordingTag.fromJson(const {'recording_mode': 'server'}), const {
      'recording_status': 'ready',
    });
    expect((merged.mode, merged.status), ('server', 'ready'));
  });

  group('saved jobs (§6: ids only)', () {
    late SharedPreferences prefs;
    late ProviderContainer c;
    var now = DateTime(2026, 11, 23, 12);

    Future<void> make([Map<String, Object> seed = const {}]) async {
      SharedPreferences.setMockInitialValues(seed);
      prefs = await SharedPreferences.getInstance();
      c = ProviderContainer.test(
        overrides: [
          prefsProvider.overrideWithValue(Prefs(prefs)),
          transcriptOwnerProvider.overrideWith((ref) => ref.watch(_owner)),
          transcriptClockProvider.overrideWithValue(() => now),
        ],
      );
    }

    TranscriptJobRecord call(String id, {DateTime? at}) => TranscriptJobRecord(
      source: TranscriptSource.callRecording,
      roomId: 'r1',
      itemId: id,
      jobId: 'j-$id',
      lang: 'auto',
      requestedAt: at ?? now,
    );

    test('put / drop are saved with the owner; another account does not see them', () async {
      await make();
      c.read(transcriptJobsProvider.notifier).put(call('c1'));
      c
          .read(transcriptJobsProvider.notifier)
          .put(
            TranscriptJobRecord(
              source: TranscriptSource.voiceMessage,
              roomId: 'r1',
              itemId: 'm1',
              lang: 'uz_cyrl',
              requestedAt: now,
            ),
          );
      await pumpEventQueue();
      final raw = jsonDecode(prefs.getString('stt_jobs')!) as Map;
      expect(raw['u'], 'u1');
      expect((raw['jobs'] as List).length, 2);
      expect(jsonEncode(raw), isNot(contains('text')));
      // Qayta ochildi — tiklanadi.
      final again = ProviderContainer.test(
        overrides: [
          prefsProvider.overrideWithValue(Prefs(prefs)),
          transcriptOwnerProvider.overrideWithValue('u1'),
          transcriptClockProvider.overrideWithValue(() => now),
        ],
      );
      expect(again.read(transcriptJobsProvider).keys, {'call_recording:r1/c1', 'voice_message:r1/m1'});
      expect(
        again.read(transcriptJobsProvider.notifier).of(TranscriptSource.voiceMessage, 'r1', 'm1')?.lang,
        'uz_cyrl',
      );
      // Boshqa hisob.
      c.read(_owner.notifier).set('u2');
      expect(c.read(transcriptJobsProvider), isEmpty);
      c.read(_owner.notifier).set(null);
      expect(c.read(transcriptJobsProvider), isEmpty);
      // Chiqish yozuvni o'chirmaydi (keyingi kirishda tiklanadi).
      c.read(_owner.notifier).set('u1');
      expect(c.read(transcriptJobsProvider), hasLength(2));
      c.read(transcriptJobsProvider.notifier).drop('call_recording:r1/c1');
      c.read(transcriptJobsProvider.notifier).drop('voice_message:r1/m1');
      await pumpEventQueue();
      expect(prefs.getString('stt_jobs'), isNull);
    });

    test('stale (> 24 h), broken and foreign records are ignored', () async {
      await make({
        'stt_jobs': jsonEncode({
          'u': 'u1',
          'jobs': [
            call('old', at: now.subtract(const Duration(hours: 25))).toJson(),
            call('fresh').toJson(),
            {'source_type': 'mystery', 'room_id': 'r1'},
            'nonsense',
          ],
        }),
      });
      expect(c.read(transcriptJobsProvider).keys, ['call_recording:r1/fresh']);
      await make({'stt_jobs': '{broken'});
      expect(c.read(transcriptJobsProvider), isEmpty);
    });

    test('without storage the jobs live in memory only (no crash)', () {
      final c2 = ProviderContainer.test(overrides: [transcriptOwnerProvider.overrideWithValue('u1')]);
      c2.read(transcriptJobsProvider.notifier).put(call('c9'));
      expect(c2.read(transcriptJobsProvider), hasLength(1));
    });
  });

  group('the shared poller', () {
    test('one clock for all, only while something is watched and in the foreground', () {
      fakeAsync((fa) {
        final p = TranscriptPoller();
        var a = 0;
        var b = 0;
        expect(p.running, isFalse);
        p.watch('a', () async => a++);
        p.watch('b', () async => b++);
        expect(p.running, isTrue);
        fa.elapse(const Duration(seconds: 5));
        expect((a, b), (1, 1));
        fa.elapse(const Duration(seconds: 10));
        expect((a, b), (3, 3));
        // Fonda — so'ramaydi; qaytganda — darhol.
        p.setForeground(false);
        expect(p.running, isFalse);
        fa.elapse(const Duration(seconds: 30));
        expect((a, b), (3, 3));
        p.setForeground(true);
        fa.flushMicrotasks();
        expect((a, b), (4, 4));
        p.unwatch('a');
        p.unwatch('b');
        expect(p.running, isFalse, reason: 'tinch turganda soat yo\'q');
        fa.elapse(const Duration(seconds: 20));
        expect((a, b), (4, 4));
        p.dispose();
      });
    });

    test('a slow GET is not stacked: the next tick is skipped while it runs', () {
      fakeAsync((fa) {
        final p = TranscriptPoller();
        var started = 0;
        final gate = Completer<void>();
        p.watch('slow', () {
          started++;
          return gate.future;
        });
        fa.elapse(const Duration(seconds: 16));
        expect(started, 1);
        gate.complete();
        fa.flushMicrotasks();
        fa.elapse(const Duration(seconds: 5));
        expect(started, 2);
        p.dispose();
      });
    });

    test('a failing tick does not stop the clock', () {
      fakeAsync((fa) {
        final p = TranscriptPoller();
        var n = 0;
        p.watch('x', () async {
          n++;
          throw StateError('network');
        });
        fa.elapse(const Duration(seconds: 15));
        expect(n, 3);
        p.dispose();
      });
    });
  });
}
