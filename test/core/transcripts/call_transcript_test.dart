import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_poller.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_watch.dart';

// Qo'ng'iroq yozuvi matni (backend STT 2026-11-23, §4.5, §5, §6): `GET`,
// `POST` (200 / 202), umumiy so'rovchi, to'liq va qisqa hodisa,
// bildirishnoma, 409/403/404/429, saqlangan ishni tiklash va ilova bo'yi
// kuzatuvchi. Tarmoq yo'q.

class _Api extends TranscriptApi {
  _Api() : super(ApiClient(tokens: SecureStore()));

  Future<Transcript> Function() onGet = () async => Transcript.none;
  Future<Transcript> Function(String language) onPost = (_) async =>
      const Transcript(status: TranscriptStatus.queued, jobId: 'j1', retryAfter: 5);
  final log = <String>[];

  @override
  Future<Transcript> fetchCall(String roomId, String callId) {
    log.add('GET $roomId/$callId');
    return onGet();
  }

  @override
  Future<Transcript> requestCall(String roomId, String callId, {String language = 'auto'}) {
    log.add('POST $roomId/$callId $language');
    return onPost(language);
  }

  int get gets => log.where((l) => l.startsWith('GET')).length;
  int get posts => log.where((l) => l.startsWith('POST')).length;
}

class _H {
  _H(this.c, this.api, this.frames, this.reconnects, this.poller, this.prefs);

  final ProviderContainer c;
  final _Api api;
  final StreamController<Map<String, dynamic>> frames;
  final StreamController<void> reconnects;
  final TranscriptPoller poller;
  final SharedPreferences prefs;

  static const ref = (roomId: 'r1', callId: 'c1');

  static DateTime now = DateTime(2026, 11, 23, 12);

  static Future<_H> make({Map<String, Object> seed = const {}, _Api? api}) async {
    SharedPreferences.setMockInitialValues(seed);
    final prefs = await SharedPreferences.getInstance();
    final frames = StreamController<Map<String, dynamic>>.broadcast();
    final reconnects = StreamController<void>.broadcast();
    final poller = TranscriptPoller(every: const Duration(milliseconds: 20));
    final a = api ?? _Api();
    final c = ProviderContainer.test(
      overrides: [
        prefsProvider.overrideWithValue(Prefs(prefs)),
        transcriptOwnerProvider.overrideWithValue('u1'),
        transcriptClockProvider.overrideWithValue(() => now),
        transcriptFramesProvider.overrideWithValue(frames.stream),
        transcriptReconnectsProvider.overrideWithValue(reconnects.stream),
        transcriptPollerProvider.overrideWithValue(poller),
        transcriptApiProvider.overrideWithValue(a),
      ],
    );
    addTearDown(() {
      poller.dispose();
      unawaited(frames.close());
      unawaited(reconnects.close());
    });
    return _H(c, a, frames, reconnects, poller, prefs);
  }

  CallTranscriptState get state => c.read(callTranscriptProvider(ref));
  CallTranscriptController get ctrl => c.read(callTranscriptProvider(ref).notifier);

  /// Ekran kabi tinglaydi.
  ProviderSubscription<CallTranscriptState> listen() => c.listen(callTranscriptProvider(ref), (_, _) {});

  Map<String, TranscriptJobRecord> get jobs => c.read(transcriptJobsProvider);

  Future<void> until(bool Function(CallTranscriptState s) test) async {
    for (var i = 0; i < 400; i++) {
      if (test(state)) return;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    fail('state did not arrive; last: ${state.transcript} ${state.block} ${state.error}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GET first; POST 202 → saved job → the full event (user channel) brings the text', () async {
    final h = await _H.make();
    h.listen();
    await h.until((s) => s.loaded);
    expect(h.state.transcript.status, TranscriptStatus.notRequested);
    expect(h.api.gets, 1);
    await h.ctrl.request(CallTranscriptLang.ru);
    expect(h.api.log.last, 'POST r1/c1 ru');
    expect(h.state.transcript.status, TranscriptStatus.queued);
    expect(h.state.waiting, isTrue);
    expect(h.state.lang, CallTranscriptLang.ru);
    final record = h.jobs['call_recording:r1/c1']!;
    expect((record.jobId, record.lang), ('j1', 'ru'));
    expect(h.prefs.getString('stt_jobs'), isNot(contains('text')));
    expect(h.poller.watching, 1, reason: 'ko\'rinib turibdi — zaxira so\'rovchi');
    h.frames.add({
      'event': 'call.recording_transcript_updated',
      'room_id': 'r1',
      'call_id': 'c1',
      'status': 'ready',
      'text': 'Assalomu alaykum',
      'lang': 'uz_latn',
      'segments': [
        {'start': 0, 'end': 2, 'text': 'Assalomu alaykum'},
      ],
      'job_id': 'j1',
    });
    await h.until((s) => s.transcript.ready);
    expect(h.state.transcript.segments, hasLength(1));
    expect(h.jobs, isEmpty);
    expect(h.poller.watching, 0);
    // Tayyor — qayta so'ralmaydi.
    await h.ctrl.request(CallTranscriptLang.auto);
    expect(h.api.posts, 1);
  });

  test('the summary event (room / call channel) and the notification → GET', () async {
    final h = await _H.make();
    h.listen();
    await h.until((s) => s.loaded);
    await h.ctrl.request(CallTranscriptLang.auto);
    final before = h.api.gets;
    h.api.onGet = () async => const Transcript(status: TranscriptStatus.processing);
    h.frames.add({
      'event': 'call.recording_transcript_updated',
      'room_id': 'r1',
      'call_id': 'c1',
      'status': 'ready',
      'job_id': 'j1',
    });
    await h.until((_) => h.api.gets > before);
    h.api.onGet = () async => const Transcript(status: TranscriptStatus.ready, text: 'Tayyor');
    h.frames.add({
      'event': 'notification.created',
      'notification': {
        'data': {'event': 'transcription.ready', 'source_type': 'call_recording', 'call_id': 'c1', 'room_id': 'r1'},
      },
    });
    await h.until((s) => s.transcript.ready);
    expect(h.state.transcript.text, 'Tayyor');
    // Boshqa qo'ng'iroq hodisasi — e'tiborsiz.
    final n = h.api.gets;
    h.frames.add({'event': 'call.recording_transcript_updated', 'room_id': 'r1', 'call_id': 'c2', 'status': 'ready'});
    await pumpEventQueue();
    expect(h.api.gets, n);
  });

  test('the shared poller asks GET while the page is open; stops when it closes', () async {
    final h = await _H.make();
    final sub = h.listen();
    await h.until((s) => s.loaded);
    h.api.onGet = () async => const Transcript(status: TranscriptStatus.processing);
    await h.ctrl.request(CallTranscriptLang.auto);
    await h.until((s) => s.transcript.status == TranscriptStatus.processing);
    expect(h.poller.watching, 1);
    sub.close();
    await pumpEventQueue();
    expect(h.poller.watching, 0, reason: 'sahifa yopildi');
  });

  test('POST 200 ready: no saved job; failed → the reason, Retry posts again with the same language', () async {
    final h = await _H.make();
    h.listen();
    await h.until((s) => s.loaded);
    h.api.onPost = (_) async => const Transcript(status: TranscriptStatus.failed, errorCode: 'stt_audio_unreadable');
    await h.ctrl.request(CallTranscriptLang.uz);
    expect(h.state.transcript.failed, isTrue);
    expect(h.jobs, isEmpty);
    h.api.onPost = (_) async => const Transcript(status: TranscriptStatus.ready, text: 'Matn');
    await h.ctrl.request(h.state.lang);
    expect(h.api.log.where((l) => l.startsWith('POST')), ['POST r1/c1 uz', 'POST r1/c1 uz']);
    expect(h.state.transcript.text, 'Matn');
    expect(h.jobs, isEmpty);
  });

  test('409 / 403 / 404 → a state with its reason; 429 → countdown; offline → error', () async {
    Future<CallTranscriptState> post(ApiError e) async {
      final h = await _H.make();
      h.listen();
      await h.until((s) => s.loaded);
      h.api.onPost = (_) async => throw e;
      await h.ctrl.request(CallTranscriptLang.auto);
      return h.state;
    }

    ApiError err(int status, String code) => ApiError.fromResponse(status, {
      'detail': {'code': code},
    });

    expect((await post(err(409, 'recording_in_progress'))).block, CallTranscriptBlock.recordingInProgress);
    expect((await post(err(409, 'recording_not_on_server'))).block, CallTranscriptBlock.notStored);
    expect((await post(err(403, 'recording_transcript_forbidden'))).block, CallTranscriptBlock.forbidden);
    expect((await post(err(403, 'not_participant'))).block, CallTranscriptBlock.notParticipant);
    expect((await post(err(404, 'call_not_found'))).block, CallTranscriptBlock.notFound);
    final offline = await post(ApiError.network());
    expect(offline.block, isNull);
    expect(offline.error, isA<ApiError>());
    expect(offline.sending, isFalse);

    final h = await _H.make();
    h.listen();
    await h.until((s) => s.loaded);
    h.api.onPost = (_) async => throw ApiError.fromResponse(429, const {
      'detail': {'code': 'transcription_rate_limit', 'retry_after': 300, 'limit_per_hour': 60},
    }, retryAfterHeader: '300');
    await h.ctrl.request(CallTranscriptLang.auto);
    expect(h.state.retryAt, _H.now.add(const Duration(seconds: 300)));
    await h.ctrl.request(CallTranscriptLang.auto);
    expect(h.api.posts, 1, reason: 'sanoq tugaguncha so\'ralmaydi');
    _H.now = _H.now.add(const Duration(seconds: 301));
    addTearDown(() => _H.now = DateTime(2026, 11, 23, 12));
    h.api.onPost = (_) async => const Transcript(status: TranscriptStatus.queued);
    await h.ctrl.request(CallTranscriptLang.auto);
    expect(h.api.posts, 2);
    expect(h.state.retryAt, isNull);
  });

  test('GET fails at first → loadError; a later GET clears it', () async {
    final api = _Api()..onGet = () async => throw ApiError.network();
    final h = await _H.make(api: api);
    h.listen();
    await h.until((s) => s.loaded);
    expect(h.state.loadError, isA<ApiError>());
    api.onGet = () async => Transcript.none;
    await h.ctrl.refresh();
    expect(h.state.loadError, isNull);
  });

  test('a saved job is restored on open (waiting at once), then GET finishes it', () async {
    final api = _Api()..onGet = () async => const Transcript(status: TranscriptStatus.processing);
    final record = TranscriptJobRecord(
      source: TranscriptSource.callRecording,
      roomId: 'r1',
      itemId: 'c1',
      jobId: 'j7',
      lang: 'ru',
      requestedAt: _H.now,
    );
    final h = await _H.make(
      api: api,
      seed: {
        'stt_jobs':
            '{"u":"u1","jobs":[{"source_type":"call_recording","room_id":"r1","call_id":"c1","job_id":"j7","lang":"ru",'
            '"requested_at":${record.requestedAt.millisecondsSinceEpoch}}]}',
      },
    );
    h.listen();
    expect(h.state.waiting, isTrue);
    expect(h.state.lang, CallTranscriptLang.ru);
    await h.until((s) => s.transcript.status == TranscriptStatus.processing);
    expect(h.jobs, contains('call_recording:r1/c1'));
    api.onGet = () async => const Transcript(status: TranscriptStatus.failed, errorCode: 'stt_stale');
    await h.until((s) => s.transcript.failed);
    expect(h.jobs, isEmpty);
  });

  group('the app-wide watcher', () {
    Map<String, Object> seed(List<String> callIds) => {
      'stt_jobs':
          '{"u":"u1","jobs":[${callIds.map((id) => '{"source_type":"call_recording","room_id":"r1","call_id":"$id",'
              '"requested_at":${_H.now.millisecondsSinceEpoch}}').join(',')},'
          '{"source_type":"voice_message","room_id":"r1","message_id":"m1","requested_at":${_H.now.millisecondsSinceEpoch}}]}',
    };

    test('on start: finished call jobs are dropped, running ones stay; voice jobs are left to their panels', () async {
      final api = _Api()..onGet = () async => const Transcript(status: TranscriptStatus.ready, text: 'x');
      final h = await _H.make(api: api, seed: seed(['c1']));
      h.c.listen(transcriptWatchProvider, (_, _) {});
      await pumpEventQueue();
      expect(api.gets, 1);
      expect(h.jobs.keys, ['voice_message:r1/m1']);
    });

    test('socket reconnect and transcription notices re-check; full events drop at once', () async {
      final api = _Api()..onGet = () async => const Transcript(status: TranscriptStatus.processing);
      final h = await _H.make(api: api, seed: seed(['c1', 'c2']));
      h.c.listen(transcriptWatchProvider, (_, _) {});
      await pumpEventQueue();
      expect(api.gets, 2);
      expect(h.jobs, hasLength(3));
      h.reconnects.add(null);
      await pumpEventQueue();
      expect(api.gets, 4);
      api.onGet = () async => const Transcript(status: TranscriptStatus.failed);
      h.frames.add({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'transcription.failed', 'source_type': 'call_recording', 'call_id': 'c1', 'room_id': 'r1'},
        },
      });
      await pumpEventQueue();
      expect(h.jobs.keys, isNot(contains('call_recording:r1/c1')));
      h.frames.add({
        'event': 'call.recording_transcript_updated',
        'room_id': 'r1',
        'call_id': 'c2',
        'status': 'ready',
        'text': 'Matn',
      });
      await pumpEventQueue();
      expect(h.jobs.keys, ['voice_message:r1/m1']);
    });
  });
}
