import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/data/ws_stt_jobs.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_export.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../../../test_preview/fakes/workspace_stt_fakes.dart';

// Matnga o'girish (MOBILE STT 2026-11-23): matn obyekti (§4.1), ish
// maydonlari (§4.2), POST javobi (§4.4), `WorkspaceFileOut.transcribable` va
// `transcript`, qaysi holat yangiroq, `.txt` eksport, yuklash ro'yxati (§3).

void main() {
  group('WsTranscript', () {
    test('reads the §4.1 object: text, lang, segments, job, times', () {
      final t = WsTranscript.fromJson({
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
      }, fileId: 'f1');
      expect(t.fileId, 'f1');
      expect(t.status, WsSttStatus.ready);
      expect(t.ready, isTrue);
      expect(t.lang, 'uz_latn');
      expect(t.confidence, 0.97);
      expect(t.duration, const Duration(milliseconds: 12500));
      expect(t.segments, hasLength(2), reason: 'empty segment dropped');
      expect(t.segments.last.start, 4.2);
      expect(t.jobId, 'b6f1');
      expect(t.completedAt, DateTime.utc(2026, 11, 23, 10, 15, 2, 123, 456));
      expect(t.retryAfter, isNull);
      expect(t.noSpeech, isFalse);
      expect(t.toString(), isNot(contains('Assalomu')), reason: 'the text never reaches logs');
    });

    test('job fields (§4.2), statuses, no speech, text from segments', () {
      final q = WsTranscript.fromJson({
        'job_id': 'j1',
        'source_type': 'workspace_file',
        'source_id': 'f1',
        'status': 'queued',
        'language': 'ru',
        'requested_at': '2026-11-23T09:00:00Z',
        'completed_at': null,
        'error_code': '',
        'retry_after': 5,
      });
      expect(q.fileId, 'f1', reason: 'source_id');
      expect(q.active, isTrue);
      expect(q.language, WsSttLanguage.ru);
      expect(q.requestedAt, DateTime.utc(2026, 11, 23, 9));
      expect(q.retryAfter, 5);
      expect(WsSttStatus.parse('processing'), WsSttStatus.processing);
      expect(WsSttStatus.parse('failed'), WsSttStatus.failed);
      expect(WsSttStatus.parse('not_requested'), WsSttStatus.notRequested);
      expect(WsSttStatus.parse('weird'), WsSttStatus.notRequested);
      expect(WsSttLanguage.parse('uz_cyrl'), WsSttLanguage.uz);
      expect(WsSttLanguage.parse(null), WsSttLanguage.auto);

      expect(WsTranscript.fromJson({'status': 'ready', 'text': '  ', 'segments': <Object>[]}).noSpeech, isTrue);
      final fromSegments = WsTranscript.fromJson({
        'status': 'ready',
        'text': '',
        'segments': [
          {'start': 0, 'end': 1, 'text': 'Bir'},
          {'start': 1, 'end': 2, 'text': 'ikki'},
        ],
      });
      expect(fromSegments.noSpeech, isFalse);
      expect(fromSegments.fullText, 'Bir ikki');
      expect(WsTranscript.maybe(null), isNull);
      expect(WsTranscript.maybe(const <String, Object>{}), isNull);
    });

    test('newer: same job → later stage; other job → later time; unknown → local', () {
      final queued = WsTranscript.fromJson(wsTranscriptJson(fileId: 'f', status: 'queued', jobId: 'j1'));
      final ready = WsTranscript.fromJson(wsTranscriptJson(fileId: 'f', status: 'ready', jobId: 'j1'));
      expect(WsTranscript.newer(queued, ready), same(ready));
      expect(WsTranscript.newer(ready, queued), same(ready));
      expect(WsTranscript.newer(null, ready), same(ready));
      expect(WsTranscript.newer(queued, null), same(queued));

      final oldFailed = WsTranscript.fromJson(
        wsTranscriptJson(fileId: 'f', status: 'failed', jobId: 'j0', completedAt: '2026-11-23T08:00:00Z'),
      );
      final retry = WsTranscript.fromJson(
        wsTranscriptJson(fileId: 'f', status: 'queued', jobId: 'j2', requestedAt: '2026-11-23T08:30:00Z'),
      );
      expect(WsTranscript.newer(retry, oldFailed), same(retry), reason: 'the retry is newer than the stale tree');
      expect(WsTranscript.newer(oldFailed, retry), same(retry));
      const none = WsTranscript(fileId: 'f');
      expect(WsTranscript.newer(none, ready), same(ready));
    });

    test('POST 202 result: items, queued, requested language kept', () {
      final r = WsTranscribeResult.fromJson({
        'items': [
          {
            'file_id': 'f1',
            'file_name': 'qongiroq.m4a',
            'status': 'queued',
            'job_id': 'j1',
            'source_id': 'f1',
            'language': 'auto',
            'retry_after': 5,
          },
          {'file_id': 'f2', 'file_name': 'ovoz.amr', 'status': 'ready', 'text': '...', 'job_id': 'j0'},
          {'status': 'queued'},
        ],
        'queued': 1,
      }, language: WsSttLanguage.ru);
      expect(r.items.map((t) => t.fileId), ['f1', 'f2'], reason: 'id-less item dropped');
      expect(r.queued, 1);
      expect(r.items.first.language, WsSttLanguage.auto, reason: 'server value wins');
      expect(r.items.last.language, WsSttLanguage.ru, reason: 'missing → the requested one');
    });
  });

  group('WorkspaceFile', () {
    test('transcribable and transcript from WorkspaceFileOut', () {
      final f = WorkspaceFile.fromJson(
        wsAudioJson(
          'f1',
          'qongiroq.m4a',
          transcript: wsTranscriptJson(status: 'processing', jobId: 'j1'),
        ),
      );
      expect(f.transcribable, isTrue);
      expect(f.transcript?.status, WsSttStatus.processing);
      expect(f.transcript?.fileId, 'f1');
      expect(f.kind, WorkspaceFileKind.audio);
      expect(f.copyWith(starred: true).transcript, same(f.transcript), reason: 'local edits keep the state');

      final pdf = WorkspaceFile.fromJson({
        ...wsFileJson('d1', 'Ariza.pdf'),
        'transcribable': false,
        'transcript': null,
      });
      expect(pdf.transcribable, isFalse);
      expect(pdf.transcript, isNull);
    });

    test('old response without the field: audio and video by extension', () {
      expect(WorkspaceFile.fromJson(wsFileJson('a', 'yozuv.opus')).transcribable, isTrue);
      expect(WorkspaceFile.fromJson(wsFileJson('b', 'Video.mov')).transcribable, isTrue);
      expect(WorkspaceFile.fromJson(wsFileJson('c', 'ovoz.oga')).transcribable, isTrue);
      expect(WorkspaceFile.fromJson(wsFileJson('d', 'Ariza.docx')).transcribable, isFalse);
      expect(WorkspaceFile.fromJson(wsFileJson('e', 'Video.mov')).kind, WorkspaceFileKind.video);
      expect(
        WorkspaceFile.fromJson({...wsFileJson('f', 'x.webm'), 'mime_type': 'audio/webm'}).kind,
        WorkspaceFileKind.audio,
      );
    });
  });

  group('upload list (MOBILE STT §3)', () {
    test('defaults: phone audio formats; mp4/mov up to 100 MB, audio 50 MB', () {
      const p = WorkspacePolicy.defaults;
      for (final e in ['opus', 'aac', 'amr', '3gp', 'flac', 'webm', 'm4a', 'mp3', 'ogg', 'wav', 'mp4', 'mov']) {
        expect(p.check(ext: e, size: 1024), isNull, reason: e);
      }
      expect(p.check(ext: 'mov', size: 90 * 1024 * 1024), isNull);
      expect(p.check(ext: 'mov', size: 150 * 1024 * 1024), WorkspacePickProblem.tooBig, reason: '100 MiB server limit');
      expect(
        p.check(ext: '3gp', size: 60 * 1024 * 1024),
        WorkspacePickProblem.tooBig,
        reason: '50 MB for audio',
      );
      expect(p.check(ext: 'caf', size: 1024), WorkspacePickProblem.caf);
      expect(p.pickerExtensions, containsAll(['oga', 'caf']));
    });

    test('backend list without audio still accepts the documented formats', () {
      final p = WorkspacePolicy.fromJson(wsPolicyJson());
      expect(p.check(ext: 'amr', size: 1024), isNull);
      expect(p.check(ext: 'm4a', size: 1024), isNull);
      expect(p.check(ext: 'zip', size: 1024), WorkspacePickProblem.type, reason: 'not on either list');
      final blocked = WorkspacePolicy.fromJson({
        'workspace': {
          'allowed_extensions': ['pdf'],
          'blocked_extensions': ['amr'],
        },
      });
      expect(blocked.check(ext: 'amr', size: 1024), WorkspacePickProblem.type, reason: 'blocked always wins');
    });
  });

  group('export and paragraphs', () {
    test('.txt: name, machine line, text and timed segments', () {
      final t = WsTranscript.fromJson(
        wsTranscriptJson(
          status: 'ready',
          text: 'Birinchi gap. Ikkinchi gap.',
          duration: 84.4,
          segments: wsSampleSegments,
        ),
      );
      final txt = WsSttExport.text(
        t,
        title: 'Ijara.m4a',
        machine: 'Avtomatik tayyorlangan matn',
        lang: "O'zbekcha",
        timesLabel: "Vaqt bo'yicha",
      );
      final lines = txt.split('\n');
      expect(lines[0], 'Ijara.m4a');
      expect(lines[1], "Avtomatik tayyorlangan matn · O'zbekcha · 1:24");
      expect(lines[3], 'Birinchi gap. Ikkinchi gap.');
      expect(txt, contains("Vaqt bo'yicha\n[0:00] Assalomu alaykum, Dilnoza opa.\n[0:04]"));
      final file = WsSttExport.file(txt, name: 'Ijara matni');
      expect(file.fileName, 'Ijara matni.txt');
      expect(file.contentType, 'text/plain');
      expect(WsSttExport.baseName("qo'ng'iroq.m4a"), "qo'ng'iroq");
      expect(WsSttExport.baseName('nomsiz'), 'nomsiz');
    });

    test('long text splits at sentence ends, blank lines keep paragraphs', () {
      final long = List.generate(60, (i) => 'Bu $i-gap, unda bir nechta so\'z bor.').join(' ');
      final parts = WsSttExport.paragraphs('$long\n\nOxirgi xatboshi.', max: 300);
      expect(parts.length, greaterThan(5));
      for (final p in parts) {
        expect(p.length, lessThanOrEqualTo(300));
      }
      expect(parts.take(parts.length - 1).every((p) => p.endsWith('.')), isTrue, reason: 'cut after a sentence');
      expect(parts.last, 'Oxirgi xatboshi.');
      expect(parts.join(' ').replaceAll(' Oxirgi', '\n\nOxirgi'), '$long\n\nOxirgi xatboshi.');
      expect(WsSttExport.paragraphs(''), isEmpty);
    });
  });

  group('jobs', () {
    test('job record keeps only ids, language and time', () {
      final job = WsSttJob(
        fileId: 'f1',
        jobId: 'j1',
        language: WsSttLanguage.ru,
        requestedAt: DateTime.utc(2026, 11, 23, 9),
      );
      final back = WsSttJob.fromJson(job.toJson())!;
      expect(job.toJson().keys, containsAll(['source_type', 'file_id', 'job_id', 'requested_at', 'language']));
      expect(back.fileId, 'f1');
      expect(back.language, WsSttLanguage.ru);
      expect(back.requestedAt, DateTime.utc(2026, 11, 23, 9));
      expect(WsSttJob.fromJson({'file_id': ''}), isNull);
    });
  });
}
