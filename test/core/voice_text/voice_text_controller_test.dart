import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_poller.dart';
import 'package:tezkor_himoya_app/core/voice_text/audio_sniff.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_state.dart';

import 'fake_voice_engine.dart';
import 'voice_media.dart';

// Holatlar mashinasi, navbat, xotira va vaqtinchalik fayllar: soxta dvigatel
// va faqat fayl yuklab olishni biladigan ApiClient bilan (boshqa so'rov — xato).

class _Owner extends Notifier<String?> {
  @override
  String? build() => 'user-1';

  void set(String? id) => state = id;
}

final _owner = NotifierProvider<_Owner, String?>(_Owner.new);

const _key = 'room-1/msg-1';
const _path = '/secure-chats/room-1/messages/msg-1/file';

class _Harness {
  _Harness._(this.container, this.engine, this.api, this.temp, this.prefs, this.frames, this.poller);

  final ProviderContainer container;
  final FakeVoiceEngine engine;
  final VoiceRecordingApi api;
  final Directory temp;
  final SharedPreferences prefs;

  /// `/ws/users/me` kadrlari (soxta).
  final StreamController<Map<String, dynamic>> frames;

  /// Umumiy so'rovchi — testda tez (20 ms).
  final TranscriptPoller poller;

  static Future<_Harness> create({
    FakeVoiceEngine? engine,
    Map<String, FutureOr<DownloadedFile> Function()>? files,
    DateTime Function()? clock,
    Map<String, Object> prefsSeed = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefsSeed);
    final prefs = await SharedPreferences.getInstance();
    final frames = StreamController<Map<String, dynamic>>.broadcast();
    final poller = TranscriptPoller(every: const Duration(milliseconds: 20));
    addTearDown(() {
      poller.dispose();
      unawaited(frames.close());
    });
    final temp = await Directory.systemTemp.createTemp('voice_text_test_');
    addTearDown(() => temp.delete(recursive: true));
    final e = engine ?? FakeVoiceEngine();
    final api = VoiceRecordingApi(
      files ?? {_path: () => DownloadedFile(bytes: fixture('ru.webm'), fileName: 'voice-1.webm')},
    );
    final container = ProviderContainer.test(
      overrides: [
        voiceTextEngineProvider.overrideWithValue(e),
        voiceTextOwnerProvider.overrideWith((ref) => ref.watch(_owner)),
        voiceTextTempStoreProvider.overrideWithValue(VoiceTextTempStore(() async => temp)),
        voiceTextRemuxProvider.overrideWithValue((b) async => remuxOpusToCaf(b)),
        apiClientProvider.overrideWithValue(api),
        prefsProvider.overrideWithValue(Prefs(prefs)),
        if (clock != null) voiceTextClockProvider.overrideWithValue(clock),
        if (clock != null) transcriptClockProvider.overrideWithValue(clock),
        transcriptOwnerProvider.overrideWith((ref) => ref.watch(_owner)),
        transcriptFramesProvider.overrideWithValue(frames.stream),
        transcriptReconnectsProvider.overrideWithValue(const Stream<void>.empty()),
        transcriptPollerProvider.overrideWithValue(poller),
      ],
    );
    return _Harness._(container, e, api, temp, prefs, frames, poller);
  }

  /// Saqlangan ishlar.
  List<TranscriptJobRecord> jobs() => container.read(transcriptJobsProvider).values.toList();

  /// Panel kabi: provayderni tinglab turadi, holatlar ketma-ketligini yozadi.
  List<VoiceTextState> watch([String key = _key]) {
    final states = <VoiceTextState>[];
    container.listen(voiceTextJobProvider(key), (_, next) => states.add(next), fireImmediately: true);
    return states;
  }

  VoiceTextJob job([String key = _key]) => container.read(voiceTextJobProvider(key).notifier);

  VoiceTextState state([String key = _key]) => container.read(voiceTextJobProvider(key));

  Future<DownloadedFile> load() => api.download(_path);

  /// Vaqtinchalik papkada qolgan fayllar.
  List<FileSystemEntity> leftovers() {
    final dir = Directory('${temp.path}/voice_text');
    return dir.existsSync() ? dir.listSync(recursive: true) : const [];
  }

  Future<void> until(bool Function(VoiceTextState s) test, {String key = _key}) async {
    for (var i = 0; i < 400; i++) {
      if (test(state(key))) return;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    fail('state did not arrive; last: ${state(key)}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('full run: fetching → model → running (partial) → done; the engine gets the remuxed CAF', () async {
    final h = await _Harness.create(
      engine: FakeVoiceEngine(
        script: (_) => const FakeVoiceScript(
          events: [
            VoiceTextProgress(VoiceTextPhase.model, null),
            VoiceTextProgress(VoiceTextPhase.model, 0.42),
            VoiceTextProgress(VoiceTextPhase.audio, 0.3),
            VoiceTextPartial('Здравствуйте'),
            VoiceTextProgress(VoiceTextPhase.audio, 0.9),
          ],
        ),
      ),
    );
    final states = h.watch();
    await h.job().start(VoiceLang.ru, h.load);
    expect(states, [
      const VoiceTextIdle(),
      const VoiceTextFetching(VoiceLang.ru),
      const VoiceTextRunning(VoiceLang.ru),
      const VoiceTextModel(VoiceLang.ru, null),
      const VoiceTextModel(VoiceLang.ru, 0.42),
      const VoiceTextRunning(VoiceLang.ru, fraction: 0.3),
      const VoiceTextRunning(VoiceLang.ru, partial: 'Здравствуйте', fraction: 0.3),
      const VoiceTextRunning(VoiceLang.ru, partial: 'Здравствуйте', fraction: 0.9),
      const VoiceTextDone(
        VoiceTextResult(
          text: 'Здравствуйте мне нужна помощь с договором аренды',
          lang: VoiceLang.ru,
          confidence: 0.86,
          seconds: 10.6,
        ),
      ),
    ]);
    final call = h.engine.calls.single;
    expect(call.lang, VoiceLang.ru);
    expect(call.path, endsWith('/voice.caf'));
    expect(call.path, startsWith('${h.temp.path}/voice_text/'));
    expect(call.container, AudioContainer.caf);
    expect(call.bytes, fixture('ru_from_webm.caf'), reason: 'the WebM note is remuxed before transcription');
    expect(h.leftovers(), isEmpty, reason: 'temp file deleted after success');
    expect(h.api.requests, ['GET $_path'], reason: 'only the Bearer file download, nothing is posted');
    expect(h.prefs.getKeys(), isEmpty, reason: 'nothing (transcript, language) is written to Prefs');
  });

  test('m4a (Safari) passes through; an unknown container keeps its own extension', () async {
    final h = await _Harness.create(
      files: {
        _path: () => DownloadedFile(bytes: fixture('en.m4a'), fileName: 'voice-1.m4a'),
        '/x': () => DownloadedFile(bytes: Uint8List.fromList(List.filled(64, 7)), fileName: 'voice.opus'),
      },
    );
    await h.job().start(VoiceLang.en, h.load);
    expect(h.engine.calls.single.path, endsWith('/voice.m4a'));
    expect(h.engine.calls.single.bytes, fixture('en.m4a'));
    await h.job('room-1/msg-2').start(VoiceLang.en, () => h.api.download('/x'));
    expect(h.engine.calls.last.path, endsWith('/voice.opus'));
    expect(h.leftovers(), isEmpty);
  });

  test('every native failure → its failed state; cancelled → back to idle; temp always deleted', () async {
    for (final failure in VoiceTextFailure.values) {
      if (failure == VoiceTextFailure.download) continue;
      final h = await _Harness.create(
        engine: FakeVoiceEngine(script: (_) => FakeVoiceScript(failure: failure)),
      );
      h.watch();
      await h.job().start(VoiceLang.ru, h.load);
      final expected = failure == VoiceTextFailure.cancelled
          ? const VoiceTextIdle()
          : VoiceTextFailed(failure, VoiceLang.ru);
      expect(h.state(), expected, reason: failure.code);
      expect(h.leftovers(), isEmpty, reason: '${failure.code}: temp file deleted after a failure');
      h.container.dispose();
    }
  });

  test('download errors: ApiError → download failure with the error; aborted → idle', () async {
    final offline = ApiError.network();
    final h = await _Harness.create(files: {_path: () => throw offline, '/a': () => throw ApiError.aborted()});
    h.watch();
    await h.job().start(VoiceLang.ru, h.load);
    expect(h.state(), VoiceTextFailed(VoiceTextFailure.download, VoiceLang.ru, error: offline));
    h.watch('room-1/msg-2');
    await h.job('room-1/msg-2').start(VoiceLang.ru, () => h.api.download('/a'));
    expect(h.state('room-1/msg-2'), const VoiceTextIdle());
    expect(h.engine.calls, isEmpty);
    expect(h.leftovers(), isEmpty);
  });

  test('a broken WebM → format; longer than 15 minutes → tooLong; empty bytes → format', () async {
    final long = [
      for (var k = 0; k < 7501; k++) Uint8List.fromList([0xFB, 0x06]),
    ];
    final tooLong = Uint8List.fromList([
      ...ebmlHeader,
      ...el(0x18538067, [
        ...el(0x1654AE6B, [...trackEntry(number: 1, type: 2, codec: 'A_OPUS', private: opusHead())]),
        for (var c = 0; c < long.length; c += 500)
          ...el(0x1F43B675, [
            for (var k = c; k < (c + 500).clamp(0, long.length); k++) ...el(0xA3, blockBody(1, k - c, [long[k]])),
          ]),
      ]),
    ]);
    final h = await _Harness.create(
      files: {
        _path: () => DownloadedFile(bytes: Uint8List.fromList([0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3]), fileName: 'v.webm'),
        '/long': () => DownloadedFile(bytes: tooLong, fileName: 'v.webm'),
        '/empty': () => DownloadedFile(bytes: Uint8List(0), fileName: 'v.webm'),
      },
    );
    h
      ..watch()
      ..watch('k/long')
      ..watch('k/empty');
    await h.job().start(VoiceLang.ru, h.load);
    expect(h.state(), const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.ru));
    await h.job('k/long').start(VoiceLang.ru, () => h.api.download('/long'));
    expect(h.state('k/long'), const VoiceTextFailed(VoiceTextFailure.tooLong, VoiceLang.ru));
    await h.job('k/empty').start(VoiceLang.ru, () => h.api.download('/empty'));
    expect(h.state('k/empty'), const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.ru));
    expect(h.engine.calls, isEmpty, reason: 'nothing unreadable reaches the native side');
  });

  test('cache: a new panel shows the result without running again; same language → no re-run', () async {
    final h = await _Harness.create();
    final sub = h.container.listen(voiceTextJobProvider(_key), (_, _) {});
    await h.job().start(VoiceLang.ru, h.load);
    sub.close();
    await Future<void>.delayed(Duration.zero); // autoDispose
    h.watch();
    expect(h.state(), isA<VoiceTextDone>(), reason: 'rebuilt from the in-memory results');
    await h.job().start(VoiceLang.ru, h.load);
    expect(h.engine.calls, hasLength(1));
    expect(h.api.requests, hasLength(1));
  });

  test('language switch re-runs offline from the bytes cache — one entry per message (ru → en → ru)', () async {
    final h = await _Harness.create();
    h.watch();
    await h.job().start(VoiceLang.ru, h.load);
    await h.job().start(VoiceLang.en, h.load);
    expect((h.state() as VoiceTextDone).result.lang, VoiceLang.en);
    await h.job().start(VoiceLang.ru, h.load);
    expect(h.engine.calls.map((c) => c.lang), [VoiceLang.ru, VoiceLang.en, VoiceLang.ru]);
    expect(h.api.requests, ['GET $_path'], reason: 'downloaded once; switching works without the internet');
    expect(h.container.read(voiceTextResultsProvider).keys, [_key]);
    expect(h.leftovers(), isEmpty);
  });

  test('hide / show is remembered with the result', () async {
    final h = await _Harness.create();
    h.watch();
    await h.job().start(VoiceLang.ru, h.load);
    h.job().setHidden(true);
    expect((h.state() as VoiceTextDone).result.hidden, isTrue);
    expect(h.container.read(voiceTextResultsProvider)[_key]!.hidden, isTrue);
    await h.job().start(VoiceLang.ru, h.load); // shu til — faqat ko'rsatadi
    expect((h.state() as VoiceTextDone).result.hidden, isFalse);
    expect(h.engine.calls, hasLength(1));
  });

  test('single-flight FIFO: one runs, three wait (queued), the fifth is busy; order is kept', () async {
    final h = await _Harness.create(engine: FakeVoiceEngine(script: (_) => const FakeVoiceScript(hold: true)));
    final keys = [for (var i = 1; i <= 5; i++) 'room-1/m$i'];
    for (final k in keys) {
      h.watch(k);
    }
    final runs = [for (final k in keys) h.job(k).start(VoiceLang.ru, h.load)];
    await h.until((s) => s is VoiceTextRunning, key: keys[0]);
    expect(h.engine.calls, hasLength(1));
    for (final k in keys.sublist(1, 4)) {
      expect(h.state(k), const VoiceTextQueued(VoiceLang.ru), reason: k);
    }
    await h.until((s) => s is VoiceTextFailed, key: keys[4]);
    expect(h.state(keys[4]), const VoiceTextFailed(VoiceTextFailure.busy, VoiceLang.ru));
    for (var i = 0; i < 4; i++) {
      await h.until((s) => s is VoiceTextRunning, key: keys[i]);
      expect(h.engine.calls, hasLength(i + 1), reason: 'only one native job at a time');
      h.engine.release(h.engine.calls.last.id);
      await h.until((s) => s is VoiceTextDone, key: keys[i]);
    }
    await Future.wait(runs);
    expect(h.leftovers(), isEmpty);
  });

  test('cancel: running → native cancel, idle; queued → leaves the queue; temp deleted', () async {
    final h = await _Harness.create(engine: FakeVoiceEngine(script: (_) => const FakeVoiceScript(hold: true)));
    h
      ..watch('r/a')
      ..watch('r/b')
      ..watch('r/c');
    final a = h.job('r/a').start(VoiceLang.ru, h.load);
    await h.until((s) => s is VoiceTextRunning, key: 'r/a');
    final b = h.job('r/b').start(VoiceLang.ru, h.load);
    final c = h.job('r/c').start(VoiceLang.ru, h.load);
    await h.until((s) => s is VoiceTextQueued, key: 'r/c');
    h.job('r/b').cancel();
    expect(h.state('r/b'), const VoiceTextIdle());
    h.job('r/a').cancel();
    expect(h.state('r/a'), const VoiceTextIdle());
    expect(h.engine.cancelled, [h.engine.calls.first.id]);
    await h.until((s) => s is VoiceTextRunning, key: 'r/c');
    expect(h.engine.calls.map((x) => x.path).toSet(), hasLength(2), reason: 'b never ran');
    h.engine.release(h.engine.calls.last.id);
    await Future.wait([a, b, c]);
    expect(h.state('r/c'), isA<VoiceTextDone>());
    expect(h.leftovers(), isEmpty, reason: 'temp deleted after cancel too');
  });

  test('cancel while re-running a done note returns to the previous text', () async {
    var hold = false;
    final h = await _Harness.create(
      engine: FakeVoiceEngine(script: (_) => FakeVoiceScript(hold: hold)),
    );
    h.watch();
    await h.job().start(VoiceLang.ru, h.load);
    hold = true;
    final run = h.job().start(VoiceLang.en, h.load);
    await h.until((s) => s is VoiceTextRunning);
    h.job().cancel();
    expect((h.state() as VoiceTextDone).result.lang, VoiceLang.ru);
    await run;
  });

  test('dispose cancels the running native job', () async {
    final h = await _Harness.create(engine: FakeVoiceEngine(script: (_) => const FakeVoiceScript(hold: true)));
    h.watch();
    unawaited(h.job().start(VoiceLang.ru, h.load));
    await h.until((s) => s is VoiceTextRunning);
    final id = h.engine.calls.single.id;
    h.container.dispose();
    expect(h.engine.cancelled, [id]);
  });

  test('sign-out stops the job and clears texts, audio bytes and the remembered language', () async {
    final h = await _Harness.create(
      engine: FakeVoiceEngine(script: (c) => FakeVoiceScript(hold: c.lang == VoiceLang.en)),
    );
    h
      ..watch()
      ..watch('room-2/m');
    h.container.read(voiceTextLangMemoryProvider.notifier).remember('room-1', VoiceLang.ru);
    await h.job().start(VoiceLang.ru, h.load);
    unawaited(h.job('room-2/m').start(VoiceLang.en, h.load));
    await h.until((s) => s is VoiceTextRunning, key: 'room-2/m');
    expect(h.container.read(voiceTextAudioCacheProvider).length, 2, reason: 'both notes are in memory');
    h.container.read(_owner.notifier).set(null);
    await Future<void>.delayed(Duration.zero);
    expect(h.engine.cancelled, [h.engine.calls.last.id]);
    expect(h.state('room-2/m'), const VoiceTextIdle());
    expect(h.state(), const VoiceTextIdle());
    expect(h.container.read(voiceTextResultsProvider), isEmpty);
    expect(h.container.read(voiceTextAudioCacheProvider).length, 0);
    expect(h.container.read(voiceTextLangMemoryProvider).preferred('room-1'), isNull);
  });

  test('retry repeats with the same language and loader', () async {
    var fail = true;
    final h = await _Harness.create(
      engine: FakeVoiceEngine(script: (_) => FakeVoiceScript(failure: fail ? VoiceTextFailure.busy : null)),
    );
    h.watch();
    await h.job().start(VoiceLang.en, h.load);
    expect(h.state(), const VoiceTextFailed(VoiceTextFailure.busy, VoiceLang.en));
    fail = false;
    await h.job().retry();
    expect((h.state() as VoiceTextDone).result.lang, VoiceLang.en);
    h.job().reset();
    expect(h.state(), isA<VoiceTextDone>(), reason: 'reset keeps a ready text');
  });

  group('Tezkor Himoya makes the text (backend STT 2026-11-23, §4.6)', () {
    test('200 ready → done (source: server, segments, script from the answer); no download, no engine', () async {
      final h = await _Harness.create();
      final states = h.watch();
      var loads = 0;
      final answer = Completer<Transcript>();
      final s = _Server(answer: (lang) => answer.future);
      unawaited(
        h.job().start(VoiceLang.uzCyrl, () {
          loads++;
          return h.load();
        }, server: s.server),
      );
      await pumpEventQueue();
      expect(h.state(), const VoiceTextRunning(VoiceLang.uzCyrl));
      answer.complete(
        const Transcript(
          status: TranscriptStatus.ready,
          text: 'Ассалому алайкум, шартнома тайёр',
          lang: 'uz_cyrl',
          confidence: 0.97,
          durationSeconds: 12.5,
          segments: [
            TranscriptSegment(start: 0, end: 4.2, text: 'Ассалому алайкум'),
            TranscriptSegment(start: 4.2, end: 12.5, text: 'шартнома тайёр'),
          ],
        ),
      );
      await h.until((s) => s is VoiceTextDone);
      final r = (h.state() as VoiceTextDone).result;
      expect(r.text, 'Ассалому алайкум, шартнома тайёр');
      expect(r.lang, VoiceLang.uzCyrl);
      expect(r.source, VoiceTextSource.server);
      expect(r.segments, hasLength(2));
      expect(r.seconds, 12.5);
      expect(s.requests, [VoiceLang.uzCyrl]);
      expect(loads, 0, reason: 'ovoz yuklanmaydi — u allaqachon suhbatda');
      expect(h.engine.calls, isEmpty);
      expect(h.api.requests, isEmpty);
      expect(states.whereType<VoiceTextFetching>(), isEmpty);
      expect(h.container.read(voiceTextResultsProvider)[_key], r);
      expect(h.jobs(), isEmpty, reason: 'darhol tayyor — saqlanadigan ish yo\'q');
      // Shu tilda qayta bosilsa — qayta so'ralmaydi.
      await h.job().start(VoiceLang.uzCyrl, h.load, server: s.server);
      expect(s.requests, hasLength(1));
    });

    test('ready but empty → "no speech"; failed with error_code → its reason', () async {
      final h = await _Harness.create();
      h.watch();
      final s = _Server(answer: (_) async => const Transcript(status: TranscriptStatus.ready));
      await h.job().start(VoiceLang.uz, h.load, server: s.server);
      expect(h.state(), const VoiceTextFailed(VoiceTextFailure.empty, VoiceLang.uz));
      for (final (code, failure) in [
        ('stt_audio_unreadable', VoiceTextFailure.sttUnreadable),
        ('stt_audio_too_long', VoiceTextFailure.sttTooLong),
        ('stt_media_not_found', VoiceTextFailure.sttMissing),
        ('file_storage_missing', VoiceTextFailure.sttMissing),
        ('stt_stale', VoiceTextFailure.sttStale),
        ('stt_busy', VoiceTextFailure.sttBusy),
        ('stt_invalid_response', VoiceTextFailure.failed),
      ]) {
        h.job().reset();
        final f = _Server(
          answer: (_) async => Transcript(status: TranscriptStatus.failed, errorCode: code),
        );
        await h.job().start(VoiceLang.uz, h.load, server: f.server);
        expect(h.state(), VoiceTextFailed(failure, VoiceLang.uz), reason: code);
      }
    });

    test('202 queued → waits (job ids saved, never the text) → the realtime event brings the text', () async {
      final h = await _Harness.create(clock: () => DateTime(2026, 11, 23, 10));
      h.watch();
      final s = _Server(
        answer: (_) async => const Transcript(status: TranscriptStatus.queued, jobId: 'j3', retryAfter: 5),
      );
      unawaited(h.job().start(VoiceLang.uz, h.load, server: s.server));
      await h.until((s) => s is VoiceTextServerWait);
      expect(h.state(), const VoiceTextServerWait(VoiceLang.uz, queued: true));
      expect(h.jobs().single, isA<TranscriptJobRecord>().having((r) => r.jobId, 'job', 'j3'));
      final saved = h.prefs.getString('stt_jobs')!;
      expect(saved, contains('"job_id":"j3"'));
      expect(saved, contains('"message_id":"msg-1"'));
      expect(saved, isNot(contains('text')));
      expect(h.poller.watching, 1, reason: 'panel ko\'rinib turibdi — umumiy so\'rovchida');
      // Boshqa xabar hodisasi — e'tiborsiz.
      h.frames.add({
        'event': 'secure_chat.message.transcript',
        'room_id': 'room-1',
        'message_id': 'msg-2',
        'status': 'ready',
        'text': 'Boshqa',
      });
      await pumpEventQueue();
      expect(h.state(), isA<VoiceTextServerWait>());
      h.frames.add({
        'event': 'secure_chat.message.transcript',
        'room_id': 'room-1',
        'message_id': 'msg-1',
        'status': 'ready',
        'text': 'Shartnoma tayyor',
        'lang': 'uz_latn',
        'segments': [],
        'job_id': 'j3',
      });
      await h.until((s) => s is VoiceTextDone);
      expect((h.state() as VoiceTextDone).result.text, 'Shartnoma tayyor');
      expect(h.jobs(), isEmpty);
      expect(h.poller.watching, 0);
      expect(s.fetches, 0, reason: 'hodisa keldi — so\'rash shart emas');
    });

    test('202 → the shared poller asks GET while the panel is visible; stops when nobody listens', () async {
      final h = await _Harness.create();
      final sub = h.container.listen(voiceTextJobProvider(_key), (_, _) {});
      var phase = TranscriptStatus.processing;
      final s = _Server(
        answer: (_) async => const Transcript(status: TranscriptStatus.queued, jobId: 'j4'),
        fetch: () async => phase == TranscriptStatus.ready
            ? const Transcript(status: TranscriptStatus.ready, text: 'Tayyor matn')
            : Transcript(status: phase),
      );
      unawaited(h.job().start(VoiceLang.uz, h.load, server: s.server));
      await h.until((s) => s is VoiceTextServerWait);
      expect(h.poller.watching, 1);
      await h.until((s) => s == const VoiceTextServerWait(VoiceLang.uz));
      expect(s.fetches, greaterThan(0), reason: 'GET: queued → processing');
      // Panel yopildi (pufakcha ekrandan chiqdi) — so'rovchi to'xtaydi, kutish qoladi.
      sub.close();
      await pumpEventQueue();
      expect(h.poller.watching, 0);
      expect(h.state(), isA<VoiceTextServerWait>());
      // Qaytdi — yana so'raydi va matn keladi.
      h.container.listen(voiceTextJobProvider(_key), (_, _) {});
      phase = TranscriptStatus.ready;
      await h.until((s) => s is VoiceTextDone);
      expect((h.state() as VoiceTextDone).result.text, 'Tayyor matn');
    });

    test('409 transcript_in_progress → silent wait with an immediate GET (no error shown)', () async {
      final h = await _Harness.create();
      final states = h.watch();
      final s = _Server(
        answer: (_) async => throw ApiError.fromResponse(409, const {
          'detail': {'code': 'transcript_in_progress', 'retry_after': 5},
        }, retryAfterHeader: '5'),
        fetch: () async => const Transcript(status: TranscriptStatus.ready, text: 'Matn'),
      );
      await h.job().start(VoiceLang.uz, h.load, server: s.server);
      await h.until((s) => s is VoiceTextDone);
      expect(states.whereType<VoiceTextFailed>(), isEmpty);
      expect(s.fetches, greaterThanOrEqualTo(1));
    });

    test('a lost job (GET keeps saying "not requested") ends as a failure with Retry', () async {
      final h = await _Harness.create();
      h.watch();
      final s = _Server(
        answer: (_) async => const Transcript(status: TranscriptStatus.processing),
        fetch: () async => Transcript.none,
      );
      unawaited(h.job().start(VoiceLang.uz, h.load, server: s.server));
      await h.until((s) => s is VoiceTextFailed);
      expect(h.state(), const VoiceTextFailed(VoiceTextFailure.failed, VoiceLang.uz));
      expect(h.jobs(), isEmpty);
    });

    test('cancel while waiting: back to idle at once; the job record is dropped; a late event is ignored', () async {
      final h = await _Harness.create();
      h.watch();
      final s = _Server(
        answer: (_) async => const Transcript(status: TranscriptStatus.queued, jobId: 'j5'),
      );
      unawaited(h.job().start(VoiceLang.uz, h.load, server: s.server));
      await h.until((s) => s is VoiceTextServerWait);
      h.job().cancel();
      expect(h.state(), const VoiceTextIdle());
      await pumpEventQueue();
      expect(h.jobs(), isEmpty);
      h.frames.add({
        'event': 'secure_chat.message.transcript',
        'room_id': 'room-1',
        'message_id': 'msg-1',
        'status': 'ready',
        'text': 'Kech qolgan matn',
      });
      await pumpEventQueue();
      expect(h.state(), const VoiceTextIdle());
      expect(h.container.read(voiceTextResultsProvider), isEmpty);
    });

    test('app restart: a saved job resumes when the panel appears (immediate GET)', () async {
      final h = await _Harness.create(
        prefsSeed: {
          'stt_jobs':
              '{"u":"user-1","jobs":[{"source_type":"voice_message","room_id":"room-1","message_id":"msg-1",'
              '"job_id":"j6","lang":"uz_cyrl","requested_at":${DateTime.now().millisecondsSinceEpoch}}]}',
        },
      );
      h.watch();
      final s = _Server(
        answer: (_) async => fail('no new POST on resume'),
        fetch: () async => const Transcript(status: TranscriptStatus.ready, text: 'Тайёр', lang: 'uz_cyrl'),
      );
      h.job().resume(s.server, h.load);
      await h.until((s) => s is VoiceTextDone);
      expect((h.state() as VoiceTextDone).result.lang, VoiceLang.uzCyrl);
      expect(h.jobs(), isEmpty);
      // Boshqa hisobniki — tiklanmaydi.
      final other = await _Harness.create(
        prefsSeed: {
          'stt_jobs':
              '{"u":"someone-else","jobs":[{"source_type":"voice_message","room_id":"room-1","message_id":"msg-1",'
              '"requested_at":${DateTime.now().millisecondsSinceEpoch}}]}',
        },
      );
      other.watch();
      other.job().resume(s.server, other.load);
      expect(other.state(), const VoiceTextIdle());
    });

    test(
      'errors: 403, 404 and 413 (no retry), 422 (change language), 429 (Retry-After), 503, offline, other',
      () async {
        var now = DateTime(2026, 11, 23, 12);
        final h = await _Harness.create(clock: () => now);
        h.watch();
        Object? error;
        var calls = 0;
        final s = _Server(
          answer: (_) async {
            calls++;
            final e = error;
            if (e != null) throw e;
            return const Transcript(status: TranscriptStatus.ready);
          },
        );

        Future<VoiceTextState> run(Object? e) async {
          error = e;
          h.job().reset();
          await h.job().start(VoiceLang.uz, h.load, server: s.server);
          return h.state();
        }

        // 403 `not_participant` (kod tepada) — qayta urinish yo'q.
        final forbidden = await run(ApiError.fromResponse(403, const {'code': 'not_participant'}));
        expect(forbidden, const VoiceTextFailed(VoiceTextFailure.notParticipant, VoiceLang.uz));
        await h.job().retry();
        expect(calls, 1, reason: 'ishtirokchi emas — qayta so\'ralmaydi');

        final tooLong = await run(
          ApiError.fromResponse(413, const {
            'detail': {'code': 'voice_too_long', 'max_bytes': 10485760, 'max_duration_seconds': 300},
          }),
        );
        expect((tooLong as VoiceTextFailed).failure, VoiceTextFailure.voiceTooLong);
        await h.job().retry();
        expect(calls, 2, reason: 'juda uzun — qayta so\'ralmaydi');

        for (final code in ['room_not_found', 'voice_message_not_found', 'voice_file_not_found']) {
          final missing = await run(
            ApiError.fromResponse(404, {
              'detail': {'code': code},
            }),
          );
          expect(missing, const VoiceTextFailed(VoiceTextFailure.notFound, VoiceLang.uz), reason: code);
        }
        expect(
          await run(
            ApiError.fromResponse(422, const {
              'detail': {'code': 'unsupported_language'},
            }),
          ),
          const VoiceTextFailed(VoiceTextFailure.langRejected, VoiceLang.uz),
        );
        expect(
          await run(
            ApiError.fromResponse(415, const {
              'detail': {'code': 'voice_message_required'},
            }),
          ),
          const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.uz),
        );

        // 429 — `Retry-After: 60`: sanoq tugaguncha retry hech narsa qilmaydi.
        final limited = await run(
          ApiError.fromResponse(429, const {
            'detail': {'code': 'transcription_rate_limit', 'retry_after': 60},
          }, retryAfterHeader: '60'),
        );
        final rl = limited as VoiceTextFailed;
        expect(rl.failure, VoiceTextFailure.rateLimited);
        expect(rl.retryAt, now.add(const Duration(seconds: 60)));
        final before = calls;
        now = now.add(const Duration(seconds: 30));
        await h.job().retry();
        expect(calls, before, reason: 'hali 30 s bor');
        now = now.add(const Duration(seconds: 31));
        error = null;
        await h.job().retry();
        expect(calls, before + 1);
        expect(h.state(), const VoiceTextFailed(VoiceTextFailure.empty, VoiceLang.uz), reason: 'nutq topilmadi');

        // 503 — ish kutish paytida yiqildi: sababi (`detail.code`), qayta urinsa bo'ladi.
        expect(
          await run(
            ApiError.fromResponse(503, const {
              'detail': {'code': 'stt_unavailable', 'job_id': 'j1'},
            }),
          ),
          const VoiceTextFailed(VoiceTextFailure.sttUnavailable, VoiceLang.uz),
        );
        expect(
          await run(
            ApiError.fromResponse(503, const {
              'detail': {'code': 'stt_audio_unreadable', 'job_id': 'j1'},
            }),
          ),
          const VoiceTextFailed(VoiceTextFailure.sttUnreadable, VoiceLang.uz),
        );
        final offline = await run(ApiError.network());
        expect((offline as VoiceTextFailed).failure, VoiceTextFailure.download);
        expect(offline.error, isA<ApiError>().having((e) => e.isNetwork, 'network', isTrue));
        expect(await run(ApiError(500)), const VoiceTextFailed(VoiceTextFailure.failed, VoiceLang.uz));
        expect(await run(StateError('x')), const VoiceTextFailed(VoiceTextFailure.failed, VoiceLang.uz));
        expect(await run(ApiError.aborted()), const VoiceTextIdle(), reason: 'bekor qilingan — xato emas');
      },
    );

    test('another account while waiting: the wait stops, nothing is shown', () async {
      final h = await _Harness.create();
      h.watch();
      final s = _Server(answer: (_) async => const Transcript(status: TranscriptStatus.queued));
      unawaited(h.job().start(VoiceLang.uz, h.load, server: s.server));
      await h.until((s) => s is VoiceTextServerWait);
      h.container.read(_owner.notifier).set('user-2');
      await pumpEventQueue();
      expect(h.state(), const VoiceTextIdle());
      expect(h.poller.watching, 0);
    });

    test('Russian goes to the phone when no server is given', () async {
      final h = await _Harness.create();
      h.watch();
      await h.job().start(VoiceLang.ru, h.load);
      expect((h.state() as VoiceTextDone).result.source, VoiceTextSource.device);
      expect(h.engine.calls.single.lang, VoiceLang.ru);
    });
  });

  test('language memory: per chat, then the last choice', () async {
    final h = await _Harness.create();
    final memory = h.container.read(voiceTextLangMemoryProvider.notifier);
    expect(h.container.read(voiceTextLangMemoryProvider).preferred('room-1'), isNull);
    memory.remember('room-1', VoiceLang.ru);
    memory.remember('room-2', VoiceLang.en);
    final m = h.container.read(voiceTextLangMemoryProvider);
    expect(m.preferred('room-1'), VoiceLang.ru);
    expect(m.preferred('room-2'), VoiceLang.en);
    expect(m.preferred('room-9'), VoiceLang.en, reason: 'falls back to the last choice');
  });

  test('results keep at most 100 entries; audio cache 3 files / 30 MB', () {
    final c = ProviderContainer.test(overrides: [voiceTextOwnerProvider.overrideWithValue('u')]);
    final results = c.read(voiceTextResultsProvider.notifier);
    for (var i = 0; i < 105; i++) {
      results.put('k$i', VoiceTextResult(text: 't$i', lang: VoiceLang.ru));
    }
    final keys = c.read(voiceTextResultsProvider).keys.toList();
    expect(keys, hasLength(100));
    expect(keys.first, 'k5');
    final audio = VoiceAudioCache();
    for (var i = 0; i < 4; i++) {
      audio.put('a$i', VoiceAudio(Uint8List(1000), 'caf'));
    }
    expect(audio.length, 3);
    expect(audio.get('a0'), isNull);
    audio.put('big', VoiceAudio(Uint8List(31 * 1024 * 1024), 'caf'));
    expect(audio.get('big'), isNull, reason: 'a file over 30 MB is not kept');
    audio
      ..put('h1', VoiceAudio(Uint8List(16 * 1024 * 1024), 'caf'))
      ..put('h2', VoiceAudio(Uint8List(16 * 1024 * 1024), 'caf'));
    expect(audio.get('h1'), isNull, reason: 'total stays under 30 MB');
    expect(audio.get('h2'), isNotNull);
  });

  test('capabilities: not supported → none without a native call; an engine error → none', () async {
    final off = FakeVoiceEngine(supported: false);
    final c1 = ProviderContainer.test(overrides: [voiceTextEngineProvider.overrideWithValue(off)]);
    expect(await c1.read(voiceTextCapsProvider.future), VoiceTextCaps.none);
    expect(off.capsReads, 0);
    expect(c1.read(voiceTextVisibleProvider), isFalse);

    final on = FakeVoiceEngine();
    final c2 = ProviderContainer.test(overrides: [voiceTextEngineProvider.overrideWithValue(on)]);
    expect(c2.read(voiceTextVisibleProvider), isTrue, reason: 'optimistic until the languages arrive');
    expect(await c2.read(voiceTextCapsProvider.future), fakeCaps());
    expect(c2.read(voiceTextVisibleProvider), isTrue);

    final none = FakeVoiceEngine(caps: VoiceTextCaps.none);
    final c3 = ProviderContainer.test(overrides: [voiceTextEngineProvider.overrideWithValue(none)]);
    await c3.read(voiceTextCapsProvider.future);
    expect(c3.read(voiceTextVisibleProvider), isFalse, reason: 'iOS below 26 says engine none');
  });

  test('the temp store sweeps leftovers once and deletes its own folder', () async {
    final root = await Directory.systemTemp.createTemp('voice_text_sweep_');
    addTearDown(() => root.delete(recursive: true));
    final stale = File('${root.path}/voice_text/0011223344556677/voice.caf')..createSync(recursive: true);
    final store = VoiceTextTempStore(() async => root);
    final f = await store.write(Uint8List.fromList([1, 2, 3]), 'caf');
    expect(stale.existsSync(), isFalse, reason: 'left over from a previous launch');
    expect(File(f.path).readAsBytesSync(), [1, 2, 3]);
    expect(RegExp(r'/voice_text/[0-9a-f]{16}/voice\.caf$').hasMatch(f.path), isTrue);
    await f.delete();
    expect(File(f.path).parent.existsSync(), isFalse);
    expect(Directory('${root.path}/voice_text').listSync(), isEmpty);
  });
}

/// Soxta Tezkor Himoya (tarmoqsiz): `POST` va `GET` javoblari va sanoqlari.
class _Server {
  _Server({required this.answer, Future<Transcript> Function()? fetch})
    : _fetch = fetch ?? (() async => const Transcript(status: TranscriptStatus.processing));

  final Future<Transcript> Function(VoiceLang lang) answer;
  final Future<Transcript> Function() _fetch;
  final requests = <VoiceLang>[];
  int fetches = 0;

  VoiceTextServer get server => VoiceTextServer(
    roomId: 'room-1',
    messageId: 'msg-1',
    request: (lang) {
      requests.add(lang);
      return answer(lang);
    },
    fetch: () {
      fetches++;
      return _fetch();
    },
  );
}
