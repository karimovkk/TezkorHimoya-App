import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

int _u32(Uint8List b, int at) => ByteData.sublistView(b).getUint32(at, Endian.little);

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('wav_writer_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the header is the canonical 44-byte PCM16 mono 16 kHz header', () {
    final h = WavWriter.header(1000);
    expect(h.length, 44);
    expect(String.fromCharCodes(h.sublist(0, 4)), 'RIFF');
    expect(_u32(h, 4), 1036);
    expect(String.fromCharCodes(h.sublist(8, 16)), 'WAVEfmt ');
    expect(_u32(h, 16), 16);
    final b = ByteData.sublistView(h);
    expect(b.getUint16(20, Endian.little), 1);
    expect(b.getUint16(22, Endian.little), 1);
    expect(_u32(h, 24), 16000);
    expect(_u32(h, 28), 32000);
    expect(b.getUint16(32, Endian.little), 2);
    expect(b.getUint16(34, Endian.little), 16);
    expect(String.fromCharCodes(h.sublist(36, 40)), 'data');
    expect(_u32(h, 40), 1000);
    expect(WavWriter.isValidHeader(h), isTrue);
  });

  test('writes samples little-endian and patches the sizes on close', () async {
    final f = File('${dir.path}/a.wav');
    final w = await WavWriter.create(f);
    w
      ..add(Int16List.fromList([1, -1, 256]))
      ..add(Int16List(0))
      ..add(Int16List.fromList([7]));
    expect(await w.close(), 8);
    expect(await w.close(), 8, reason: 'close twice → same result');
    final bytes = f.readAsBytesSync();
    expect(bytes.length, 52);
    expect(_u32(bytes, 4), 36 + 8);
    expect(_u32(bytes, 40), 8);
    expect(bytes.sublist(44), [1, 0, 255, 255, 0, 1, 7, 0]);
    // After close nothing more is written.
    w.add(Int16List.fromList([5]));
    expect(f.lengthSync(), 52);
  });

  test('the header is patched every 2 s of audio, so a crash keeps the file readable', () async {
    final f = File('${dir.path}/b.wav');
    final w = await WavWriter.create(f);
    final second = Int16List(RecordingFormat.sampleRate);
    w.add(second);
    await w.idle;
    expect(_u32(f.readAsBytesSync(), 40), 0, reason: '1 s — not yet');
    w.add(second);
    await w.idle;
    final bytes = f.readAsBytesSync();
    expect(_u32(bytes, 40), WavWriter.syncBytes);
    expect(_u32(bytes, 4), 36 + WavWriter.syncBytes);
    // More audio continues at the end (the patch restores the position).
    w.add(Int16List.fromList([9]));
    expect(await w.close(), WavWriter.syncBytes + 2);
    expect(f.lengthSync(), 44 + WavWriter.syncBytes + 2);
  });

  test('repair() fixes a crashed file: sizes from the length, odd byte cut', () async {
    final f = File('${dir.path}/c.wav')..writeAsBytesSync([...WavWriter.header(0), ...List.filled(1001, 3)]);
    expect(await WavWriter.repair(f), 1000);
    final bytes = f.readAsBytesSync();
    expect(bytes.length, 1044);
    expect(_u32(bytes, 40), 1000);
    expect(_u32(bytes, 4), 1036);
    // Already consistent → unchanged.
    expect(await WavWriter.repair(f), 1000);
  });

  test('repair() rejects garbage, a truncated header and a missing file', () async {
    final garbage = File('${dir.path}/g.wav')..writeAsBytesSync(List.generate(200, (i) => i));
    expect(await WavWriter.repair(garbage), isNull);
    final short = File('${dir.path}/s.wav')..writeAsBytesSync(WavWriter.header(0).sublist(0, 30));
    expect(await WavWriter.repair(short), isNull);
    expect(await WavWriter.repair(File('${dir.path}/none.wav')), isNull);
    final headerOnly = File('${dir.path}/h.wav')..writeAsBytesSync(WavWriter.header(500));
    expect(await WavWriter.repair(headerOnly), 0);
    expect(_u32(headerOnly.readAsBytesSync(), 40), 0);
  });

  test('ENOSPC and quota errors map to diskFull, others to io', () {
    expect(
      WavWriter.failureOf(const FileSystemException('x', 'p', OSError('No space left on device', 28))),
      WavWriteFailure.diskFull,
    );
    expect(
      WavWriter.failureOf(const FileSystemException('x', 'p', OSError('Disc quota exceeded', 69))),
      WavWriteFailure.diskFull,
    );
    expect(
      WavWriter.failureOf(const FileSystemException('x', 'p', OSError('Permission denied', 13))),
      WavWriteFailure.io,
    );
    expect(WavWriter.failureOf(const FileSystemException('x')), WavWriteFailure.io);
  });

  test('create() on a missing folder fails with an io error', () async {
    await expectLater(
      WavWriter.create(File('${dir.path}/missing/dir/x.wav')),
      throwsA(isA<WavWriteException>().having((e) => e.kind, 'kind', WavWriteFailure.io)),
    );
  });
}
