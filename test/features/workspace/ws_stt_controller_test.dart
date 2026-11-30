import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState;
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/data/ws_stt_jobs.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_controller.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../../../test_preview/fakes/workspace_stt_fakes.dart';

// Matnga o'girish mantig'i (MOBILE STT 2026-11-23 §4.4, §5, §6): so'rov
// (faqat audio, ≤ 20), 415 / 429 / 403, umumiy 5 soniyalik so'rovchi (faqat
// ko'rinib turgan faol fayllar, bir tikda ≤ 3 ta), socket hodisasi, saqlangan
// ishlar (ilova qayta ochilganda va qayta ulanganda tiklanadi), fon.

/// Kelajakni kadrlar bilan oxirigacha yuritadi (testWidgets'da taymerlar soxta).
Future<T> _run<T>(WidgetTester tester, Future<T> future) async {
  late T value;
  var done = false;
  Object? error;
  future.then(
    (v) {
      value = v;
      done = true;
    },
    onError: (Object e) {
      error = e;
      done = true;
    },
  );
  for (var i = 0; i < 50 && !done; i++) {
    await tester.pump(Duration.zero);
  }
  if (error != null) throw error!;
  expect(done, isTrue, reason: 'future did not complete');
  return value;
}

WorkspaceFile _file(String id, String name, {Map<String, dynamic>? transcript, bool? transcribable}) =>
    WorkspaceFile.fromJson(wsAudioJson(id, name, transcript: transcript, transcribable: transcribable));

void main() {
  late WsFakeApi api;
  late WsSttSocket socket;
  late MemoryWsSttJobStore store;
  late ProviderContainer container;

  Future<WsSttController> start(
    WidgetTester tester, {
    bool limited = false,
    String role = 'advokat',
    Map<String, List<WsSttJob>>? jobs,
  }) async {
    store = MemoryWsSttJobStore(jobs);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: wsSttOverrides(
        api: api,
        socket: socket,
        store: store,
        session: () => WsSttSession(limited: limited, role: role),
      ),
    );
    addTearDown(container.dispose);
    container.listen(wsSttProvider, (_, _) {});
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
    return container.read(wsSttProvider.notifier);
  }

  WsSttState state() => container.read(wsSttProvider);

  setUp(() {
    api = wsSttApi();
    socket = WsSttSocket(api);
  });

  testWidgets('request: only audio goes out, items stored, active jobs saved', (tester) async {
    final ctrl = await start(tester);
    final r = await _run(
      tester,
      ctrl.request([
        _file('a-new', 'qongiroq.m4a'),
        WorkspaceFile.fromJson(wsFileJson('d-1', 'Ariza.pdf')),
        _file('a-proc', 'Guvoh.amr'),
      ], WsSttLanguage.ru),
    );
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-new', 'a-proc'],
      'language': 'ru',
    });
    expect(r.queued, 2);
    expect(r.notAudio, 1, reason: 'the PDF is skipped');
    expect(state().items['a-new']?.status, WsSttStatus.queued);
    expect(state().items['a-new']?.language, WsSttLanguage.ru);
    expect(state().sending, isEmpty);
    expect(store.jobs['u-ws-1']?.map((j) => j.fileId), ['a-new', 'a-proc']);
    expect(store.jobs['u-ws-1']?.first.jobId, 'j-new-a-new');
  });

  testWidgets('20 per request; nothing audio → no request', (tester) async {
    final ctrl = await start(tester);
    final many = [for (var i = 0; i < 25; i++) _file('m-$i', 'yozuv-$i.m4a')];
    await _run(tester, ctrl.request(many, WsSttLanguage.auto));
    final body = api.bodies['POST /workspace/files/transcribe']! as Map;
    expect((body['file_ids'] as List).length, WsSttController.maxBatch);
    api.calls.clear();
    final r = await _run(
      tester,
      ctrl.request([WorkspaceFile.fromJson(wsFileJson('d-1', 'Ariza.pdf'))], WsSttLanguage.auto),
    );
    expect(r.notAudio, 1);
    expect(r.sent, isFalse);
    expect(api.calls, isEmpty);
  });

  testWidgets('415: listed files become "not audio", the rest is sent again once', (tester) async {
    var posts = 0;
    api = wsSttApi(
      transcribe: (body) {
        posts++;
        if (posts == 1) {
          throw ApiError(
            415,
            code: 'audio_file_required',
            data: {
              'detail': {
                'code': 'audio_file_required',
                'file_ids': ['a-video'],
              },
            },
          );
        }
        return {
          'items': [wsTranscriptJson(fileId: 'a-new', status: 'queued', jobId: 'j-2')],
          'queued': 1,
        };
      },
    );
    socket = WsSttSocket(api);
    final ctrl = await start(tester);
    final r = await _run(
      tester,
      ctrl.request([_file('a-new', 'a.m4a'), _file('a-video', 'Video.mov')], WsSttLanguage.auto),
    );
    expect(posts, 2);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-new'],
      'language': 'auto',
    });
    expect(state().notAudio, {'a-video'});
    expect(r.queued, 1);
    expect(r.notAudio, 1);
    // Belgilangan fayl keyingi so'rovda yuborilmaydi.
    final again = await _run(tester, ctrl.request([_file('a-video', 'Video.mov')], WsSttLanguage.auto));
    expect(again.sent, isFalse);
    expect(posts, 2);
  });

  testWidgets('429: Retry-After countdown; no request until it ends', (tester) async {
    api = wsSttApi(
      transcribe: (_) => throw ApiError(
        429,
        code: 'transcription_rate_limit',
        retryAfter: 300,
        data: {
          'detail': {'code': 'transcription_rate_limit', 'retry_after': 300, 'limit_per_hour': 60},
        },
      ),
    );
    socket = WsSttSocket(api);
    final ctrl = await start(tester);
    final before = DateTime.now();
    final r = await _run(tester, ctrl.request([_file('a-new', 'a.m4a')], WsSttLanguage.auto));
    final until = r.limitedUntil!;
    expect(until.difference(before).inSeconds, inInclusiveRange(299, 301));
    expect(state().limitedAt(DateTime.now()), isTrue);
    expect(state().items, isEmpty);
    final again = await _run(tester, ctrl.request([_file('a-new', 'a.m4a')], WsSttLanguage.auto));
    expect(again.limitedUntil, until);
    expect(api.count('POST /workspace/files/transcribe'), 1);
  });

  testWidgets('403 / 404 / network → error outcome, nothing stored', (tester) async {
    for (final e in [
      ApiError(403, message: 'Workspace faqat advokat va yuristlar uchun'),
      ApiError(
        404,
        code: 'file_not_found',
        data: {
          'detail': {'code': 'file_not_found', 'file_id': 'a-new'},
        },
      ),
      ApiError.network(),
    ]) {
      api = wsSttApi(transcribe: (_) => throw e);
      socket = WsSttSocket(api);
      final ctrl = await start(tester);
      final r = await _run(tester, ctrl.request([_file('a-new', 'a.m4a')], WsSttLanguage.auto));
      expect(r.error, same(e));
      expect(state().items, isEmpty);
      expect(state().sending, isEmpty);
      container.dispose();
    }
  });

  testWidgets('poller: only while a visible item is active; ready stops it and drops the job', (tester) async {
    final ctrl = await start(tester);
    var ready = false;
    api.routes['GET /workspace/files/a-queued/transcript'] = (_, _) => ready
        ? wsTranscriptJson(fileId: 'a-queued', status: 'ready', jobId: 'j-q', text: 'Matn')
        : wsTranscriptJson(fileId: 'a-queued', status: 'processing', jobId: 'j-q');
    final owner = Object();
    final file = _file(
      'a-queued',
      'Sud.mp3',
      transcript: wsTranscriptJson(status: 'queued', jobId: 'j-q'),
    );
    ctrl.watch(owner, {file.id: file.transcript});
    await tester.pump(const Duration(seconds: 4));
    expect(api.count('GET /workspace/files/a-queued/transcript'), 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-queued/transcript'), 1);
    expect(state().items['a-queued']?.status, WsSttStatus.processing);
    expect(store.jobs['u-ws-1']?.single.fileId, 'a-queued', reason: 'active job saved');

    ready = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-queued/transcript'), 2);
    expect(state().items['a-queued']?.status, WsSttStatus.ready);
    expect(store.jobs['u-ws-1'], isEmpty, reason: 'done → dropped');
    await tester.pump(const Duration(seconds: 20));
    expect(api.count('GET /workspace/files/a-queued/transcript'), 2, reason: 'nothing active → no polling');

    // Ko'rinmaydigan fayl kuzatilmaydi.
    ctrl.unwatch(owner);
    ctrl.watch(owner, {'a-proc': WsTranscript.fromJson(wsTranscriptJson(status: 'processing', jobId: 'j-p'))});
    ctrl.unwatch(owner);
    await tester.pump(const Duration(seconds: 15));
    expect(api.count('GET /workspace/files/a-proc/transcript'), 0);
  });

  testWidgets('poller: ≤ 3 per tick, processing every tick, queued in turns', (tester) async {
    final ctrl = await start(tester);
    final files = <String, WsTranscript?>{
      'p-1': WsTranscript.fromJson(wsTranscriptJson(status: 'processing', jobId: 'jp')),
      for (var i = 0; i < 5; i++) 'q-$i': WsTranscript.fromJson(wsTranscriptJson(status: 'queued', jobId: 'jq$i')),
    };
    for (final id in files.keys) {
      final processing = id == 'p-1';
      api.routes['GET /workspace/files/$id/transcript'] = (_, _) => wsTranscriptJson(
        fileId: id,
        status: processing ? 'processing' : 'queued',
        jobId: processing ? 'jp' : 'j-$id',
      );
    }
    ctrl.watch(Object(), files);
    for (var tick = 1; tick <= 4; tick++) {
      final before = api.calls.length;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(Duration.zero);
      final got = api.calls.sublist(before);
      expect(got.length, WsSttController.maxPerTick, reason: 'tick $tick');
      expect(got, contains('GET /workspace/files/p-1/transcript'), reason: 'processing every tick');
    }
    final queuedHits = {for (var i = 0; i < 5; i++) 'q-$i': api.count('GET /workspace/files/q-$i/transcript')};
    expect(queuedHits.values.every((n) => n >= 1), isTrue, reason: 'each queued file gets its turn: $queuedHits');
  });

  testWidgets('event: workspace.file_transcript_updated updates the badge and drops the job', (tester) async {
    final ctrl = await start(tester);
    await _run(tester, ctrl.request([_file('a-new', 'a.m4a')], WsSttLanguage.auto));
    expect(store.jobs['u-ws-1'], hasLength(1));
    socket.frames.add({
      'event': 'workspace.file_transcript_updated',
      'file_id': 'a-new',
      'file_name': 'a.m4a',
      'status': 'ready',
      'text': 'Tayyor matn',
      'lang': 'uz_latn',
      'segments': <Object>[],
      'job_id': 'j-new-a-new',
      'error_code': '',
      'completed_at': '2026-11-23T10:00:00Z',
      'retry_after': null,
    });
    await tester.pump(Duration.zero);
    expect(state().items['a-new']?.status, WsSttStatus.ready);
    expect(state().items['a-new']?.text, 'Tayyor matn');
    expect(store.jobs['u-ws-1'], isEmpty);
    // Boshqa hodisalar e'tiborsiz.
    socket.frames.add({'event': 'workspace.file_updated', 'file_id': 'a-new', 'status': 'failed'});
    await tester.pump(Duration.zero);
    expect(state().items['a-new']?.status, WsSttStatus.ready);
  });

  testWidgets('in-app notification (no text) re-reads that file; other sources are ignored', (tester) async {
    await start(tester);
    api.routes['GET /workspace/files/a-proc/transcript'] = (_, _) =>
        wsTranscriptJson(fileId: 'a-proc', status: 'ready', jobId: 'j-p', text: 'Guvoh: men ko\'rdim.');
    socket.frames.add({
      'event': 'notification.created',
      'notification': {
        'id': 'n-1',
        'title': 'Fayl matni tayyor',
        'data': {'event': 'transcription.ready', 'source_type': 'workspace_file', 'file_id': 'a-proc', 'job_id': 'j-p'},
      },
    });
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-proc/transcript'), 1);
    expect(state().items['a-proc']?.status, WsSttStatus.ready);
    socket.frames.add({
      'event': 'notification.created',
      'notification': {
        'data': {'event': 'transcription.ready', 'source_type': 'call_recording', 'call_id': 'c1', 'room_id': 'r1'},
      },
    });
    socket.frames.add({
      'event': 'notification.created',
      'notification': {
        'data': {'event': 'order_created', 'file_id': 'a-proc'},
      },
    });
    await tester.pump(Duration.zero);
    expect(api.calls.where((c) => c.contains('/transcript')).length, 1, reason: 'only workspace transcription notices');
  });

  testWidgets('restart: saved jobs show as queued, then each is re-read; reconnect re-reads too', (tester) async {
    final at = DateTime.now().toUtc().subtract(const Duration(minutes: 3));
    var status = 'processing';
    api.routes['GET /workspace/files/a-old/transcript'] = (_, _) =>
        wsTranscriptJson(fileId: 'a-old', status: status, jobId: 'j-old');
    await start(
      tester,
      jobs: {
        'u-ws-1': [WsSttJob(fileId: 'a-old', jobId: 'j-old', requestedAt: at)],
        'someone-else': [WsSttJob(fileId: 'x', jobId: 'jx', requestedAt: at)],
      },
    );
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-old/transcript'), 1);
    expect(api.count('GET /workspace/files/x/transcript'), 0, reason: "another user's jobs are not read");
    expect(state().items['a-old']?.status, WsSttStatus.processing);

    status = 'failed';
    socket.reconnects.add(null);
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-old/transcript'), 2);
    expect(state().items['a-old']?.status, WsSttStatus.failed);
    expect(store.jobs['u-ws-1'], isEmpty);
  });

  testWidgets('deleted file (404) leaves tracking', (tester) async {
    api.routes['GET /workspace/files/a-gone/transcript'] = (_, _) => throw ApiError(404, code: 'file_not_found');
    await start(
      tester,
      jobs: {
        'u-ws-1': [WsSttJob(fileId: 'a-gone', jobId: 'j', requestedAt: DateTime.now().toUtc())],
      },
    );
    await tester.pump(Duration.zero);
    expect(state().items.containsKey('a-gone'), isFalse);
    expect(store.jobs['u-ws-1'], isEmpty);
  });

  testWidgets('background: no polling; back in the foreground — re-read at once', (tester) async {
    final ctrl = await start(tester);
    ctrl.watch(Object(), {'a-queued': WsTranscript.fromJson(wsTranscriptJson(status: 'queued', jobId: 'j-q'))});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(api.count('GET /workspace/files/a-queued/transcript'), 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
    expect(api.count('GET /workspace/files/a-queued/transcript'), 1);
  });

  testWidgets('client or unverified lawyer: no socket, no restore, no polling', (tester) async {
    for (final (role, limited) in [('client', false), ('advokat', true)]) {
      api = wsSttApi();
      socket = WsSttSocket(api);
      final ctrl = await start(
        tester,
        role: role,
        limited: limited,
        jobs: {
          'u-ws-1': [WsSttJob(fileId: 'a-old', jobId: 'j', requestedAt: DateTime.now().toUtc())],
        },
      );
      expect(container.read(wsSttAllowedProvider), isFalse);
      ctrl.watch(Object(), {'a-queued': WsTranscript.fromJson(wsTranscriptJson(status: 'queued', jobId: 'j-q'))});
      await tester.pump(const Duration(seconds: 12));
      expect(api.calls.where((c) => c.contains('/transcript')), isEmpty, reason: role);
      container.dispose();
    }
  });
}
