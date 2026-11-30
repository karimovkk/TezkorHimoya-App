import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

/// [seconds] soniyali WAV (sarlavha [patched] bo'lmasa — "yopilmay qolgan" fayl).
void _writeWav(File f, double seconds, {bool patched = true}) {
  final data = (seconds * 32000).round() & ~1;
  f.writeAsBytesSync([...WavWriter.header(patched ? data : 0), ...List.filled(data, 1)]);
}

class _Platform extends RecordingsPlatform {
  _Platform() : super(channel: const MethodChannel('test/none'), enabled: false);

  final calls = <String>[];

  /// Navbatdagi javoblar (bo'sh — true).
  final answers = <bool>[];

  @override
  Future<bool> excludeFromBackup(String path) async {
    calls.add(path);
    return answers.isEmpty ? true : answers.removeAt(0);
  }
}

void main() {
  late Directory root;
  late _Platform platform;
  var clock = DateTime.utc(2026, 11, 21, 5, 15);

  RecordingsStore store() =>
      RecordingsStore(root: () async => root, platform: platform, now: () => clock, random: math.Random(1));

  setUp(() {
    root = Directory.systemTemp.createTempSync('rec_store_test');
    platform = _Platform();
    clock = DateTime.utc(2026, 11, 21, 5, 15);
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('the folder key is the first 16 hex of sha256(userId) — the id itself is not on disk', () async {
    final s = store();
    final dir = await s.folderFor('user-42');
    expect(dir.path, endsWith('/recordings/${RecordingsStore.folderKey('user-42')}'));
    expect(RecordingsStore.folderKey('user-42'), hasLength(16));
    expect(RecordingsStore.folderKey('user-42'), isNot(RecordingsStore.folderKey('user-43')));
    expect(dir.path.contains('user-42'), isFalse);
    // Excluded from backup once, on the recordings root.
    await s.folderFor('user-43');
    expect(platform.calls, ['${root.path}/recordings']);
  });

  test('backup exclusion is retried until the native side confirms it (bridge not registered yet)', () async {
    platform.answers.addAll([false, false]);
    final s = store();
    await s.folderFor('u1');
    await pumpEventQueue();
    await s.folderFor('u1');
    await pumpEventQueue();
    await s.folderFor('u1');
    await pumpEventQueue();
    await s.folderFor('u1');
    await pumpEventQueue();
    expect(platform.calls, hasLength(3), reason: 'false, false, then true — no more calls after success');
  });

  test('recordings root: Android → no_backup next to files (never backed up); iOS → Application Support', () async {
    final files = Directory('${root.path}/files')..createSync();
    final android = await recordingsRootDirectory(android: true, support: () async => files);
    expect(android.path, '${root.path}/no_backup');
    final ios = await recordingsRootDirectory(android: false, support: () async => files);
    expect(ios.path, files.path);
  });

  test('consent identities are kept next to the names in the side file', () async {
    final s = store();
    final d = await s.create(userId: 'u1', consentBy: const [''], consentIds: const ['42'], notifiedIds: const ['7']);
    _writeWav(d.audio, 2);
    final rec = await s.finalize(d, dataBytes: 64000, consentIds: const ['42', '43']);
    expect(rec.consentIds, ['42', '43']);
    expect(rec.notifiedIds, ['7']);
    final side = jsonDecode(d.sidecar.readAsStringSync()) as Map<String, dynamic>;
    expect(side['consent_by_ids'], ['42', '43']);
    expect(side['notified_ids'], ['7']);
    expect((await s.list('u1')).single.consentIds, ['42', '43']);
  });

  test('create writes a "recording" sidecar atomically; finalize marks it ready', () async {
    final s = store();
    final d = await s.create(userId: 'u1', title: ' Ish ', roomId: 'r', callId: 'c', consentBy: const ['Aziz']);
    expect(RecordingsStore.idPattern.hasMatch(d.id), isTrue);
    expect(d.id, startsWith('20261121-051500-'));
    final side = jsonDecode(d.sidecar.readAsStringSync()) as Map<String, dynamic>;
    expect(side['status'], 'recording');
    expect(side['title'], 'Ish');
    expect(File('${d.sidecar.path}.tmp').existsSync(), isFalse);
    _writeWav(d.audio, 2);
    final rec = await s.finalize(d, dataBytes: 64000, consentBy: const ['Aziz', 'Malika']);
    expect(rec.status, RecordingStatus.ready);
    expect(rec.durationMs, 2000);
    expect(rec.sizeBytes, 64044);
    expect(rec.consentBy, ['Aziz', 'Malika']);
    final list = await s.list('u1');
    expect(list.single.id, d.id);
    expect(list.single.status, RecordingStatus.ready);
  });

  test('discard removes both files', () async {
    final s = store();
    final d = await s.create(userId: 'u1');
    _writeWav(d.audio, 3);
    await s.discard(d);
    expect(d.audio.existsSync(), isFalse);
    expect(d.sidecar.existsSync(), isFalse);
    expect(await s.list('u1'), isEmpty);
  });

  test('list: newest first, active recording hidden and untouched', () async {
    final s = store();
    final a = await s.create(userId: 'u1', title: 'A');
    _writeWav(a.audio, 2);
    await s.finalize(a, dataBytes: 64000);
    clock = clock.add(const Duration(hours: 1));
    final b = await s.create(userId: 'u1', title: 'B');
    _writeWav(b.audio, 2);
    await s.finalize(b, dataBytes: 64000);
    clock = clock.add(const Duration(hours: 1));
    final active = await s.create(userId: 'u1', title: 'C');
    _writeWav(active.audio, 2, patched: false);
    final list = await s.list('u1', activeId: active.id);
    expect(list.map((r) => r.title), ['B', 'A']);
    expect(WavWriter.isValidHeader(active.audio.readAsBytesSync()), isTrue);
    expect(jsonDecode(active.sidecar.readAsStringSync())['status'], 'recording', reason: 'not repaired while active');
  });

  test('crash recovery: a stale "recording" item becomes "recovered" with the real duration', () async {
    final s = store();
    final d = await s.create(userId: 'u1', title: 'Crash');
    _writeWav(d.audio, 3.5, patched: false);
    final list = await s.list('u1');
    expect(list.single.status, RecordingStatus.recovered);
    expect(list.single.durationMs, 3500);
    expect(list.single.sizeBytes, 44 + 112000);
    expect(jsonDecode(d.sidecar.readAsStringSync())['status'], 'recovered');
    final bytes = d.audio.readAsBytesSync();
    expect(bytes.sublist(40, 44), [0x80, 0xB5, 0x01, 0x00], reason: 'data size patched (112000)');
  });

  test('crash recovery: under 1 s or a broken file is deleted', () async {
    final s = store();
    final short = await s.create(userId: 'u1');
    _writeWav(short.audio, 0.5, patched: false);
    clock = clock.add(const Duration(seconds: 1));
    final broken = await s.create(userId: 'u1');
    broken.audio.writeAsBytesSync(List.filled(100000, 7));
    expect(await s.list('u1'), isEmpty);
    expect(short.audio.existsSync() || short.sidecar.existsSync(), isFalse);
    expect(broken.audio.existsSync() || broken.sidecar.existsSync(), isFalse);
  });

  test('orphans: a sidecar without audio is removed; audio without a sidecar is recovered untitled', () async {
    final s = store();
    final dir = await s.folderFor('u1');
    final lone = await s.create(userId: 'u1', title: 'No audio');
    expect(lone.audio.existsSync(), isFalse);
    _writeWav(File('${dir.path}/20261120-101010-beef.wav'), 2, patched: false);
    File('${dir.path}/20261120-101010-dead.json.tmp').writeAsStringSync('{');
    File('${dir.path}/notes.wav').writeAsBytesSync(List.filled(70000, 1));
    final list = await s.list('u1');
    expect(list.single.id, '20261120-101010-beef');
    expect(list.single.title, '');
    expect(list.single.status, RecordingStatus.recovered);
    expect(list.single.createdAt, DateTime.utc(2026, 11, 20, 10, 10, 10));
    expect(lone.sidecar.existsSync(), isFalse);
    expect(File('${dir.path}/20261120-101010-dead.json.tmp').existsSync(), isFalse);
    expect(File('${dir.path}/20261120-101010-beef.json').existsSync(), isTrue);
    expect(File('${dir.path}/notes.wav').existsSync(), isTrue, reason: 'foreign names are not touched');
  });

  test('a corrupt sidecar falls back to recovering its audio', () async {
    final s = store();
    final d = await s.create(userId: 'u1', title: 'X');
    _writeWav(d.audio, 2);
    d.sidecar.writeAsStringSync('{broken');
    final list = await s.list('u1');
    expect(list.single.id, d.id);
    expect(list.single.status, RecordingStatus.recovered);
  });

  test('per-user isolation: another account never sees or touches my folder', () async {
    final s = store();
    final mine = await s.create(userId: 'u1', title: 'Mine');
    _writeWav(mine.audio, 2, patched: false);
    expect(await s.list('u2'), isEmpty);
    expect(jsonDecode(mine.sidecar.readAsStringSync())['status'], 'recording');
    expect((await s.list('u1')).single.title, 'Mine');
    expect(await s.list(''), isEmpty);
  });

  test('delete, audioOf and totalBytes', () async {
    final s = store();
    final a = await s.create(userId: 'u1');
    _writeWav(a.audio, 2);
    await s.finalize(a, dataBytes: 64000);
    clock = clock.add(const Duration(minutes: 1));
    final b = await s.create(userId: 'u1');
    _writeWav(b.audio, 1);
    await s.finalize(b, dataBytes: 32000);
    expect(await s.totalBytes('u1'), 64044 + 32044);
    expect((await s.audioOf('u1', a.id))!.path, a.audio.path);
    expect(await s.audioOf('u1', '../x'), isNull);
    await s.delete('u1', a.id);
    expect(a.audio.existsSync() || a.sidecar.existsSync(), isFalse);
    expect((await s.list('u1')).single.id, b.id);
    expect(await s.totalBytes('u1'), 32044);
    await expectLater(s.delete('u1', '../../etc'), throwsArgumentError);
  });
}
