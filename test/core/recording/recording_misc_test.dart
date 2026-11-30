import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Shriftdagi kod nuqtalari (cmap 4 va 12) — "tofu" bo'lmasin.
Set<int> _codepoints(String path) {
  final data = ByteData.sublistView(File(path).readAsBytesSync());
  int u16(int o) => data.getUint16(o);
  int u32(int o) => data.getUint32(o);
  final tables = u16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final rec = 12 + 16 * i;
    if (String.fromCharCodes([for (var k = 0; k < 4; k++) data.getUint8(rec + k)]) == 'cmap') cmap = u32(rec + 8);
  }
  final out = <int>{};
  final n = u16(cmap + 2);
  for (var i = 0; i < n; i++) {
    final o = cmap + u32(cmap + 4 + 8 * i + 4);
    final format = u16(o);
    if (format == 4) {
      final seg = u16(o + 6) ~/ 2;
      for (var s = 0; s < seg; s++) {
        final end = u16(o + 14 + 2 * s);
        final start = u16(o + 16 + 2 * seg + 2 * s);
        for (var c = start; c <= end && c != 0xffff; c++) {
          out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(o + 12);
      for (var g = 0; g < groups; g++) {
        final start = u32(o + 16 + 12 * g);
        final end = u32(o + 20 + 12 * g);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('recording icons exist in the bundled Phosphor fonts (no tofu)', () {
    final regular = _codepoints('assets/fonts/phosphor/Phosphor.ttf');
    final fill = _codepoints('assets/fonts/phosphor/Phosphor-Fill.ttf');
    for (final i in [AppIcons.record, AppIcons.stop, AppIcons.play, AppIcons.waveform]) {
      expect(i.fontFamily, 'PhosphorRegular');
      expect(regular, contains(i.codePoint), reason: i.codePoint.toRadixString(16));
    }
    for (final i in [AppIcons.recordFill, AppIcons.stopFill, AppIcons.playFill, AppIcons.waveformFill]) {
      expect(i.fontFamily, 'PhosphorFill');
      expect(fill, contains(i.codePoint), reason: i.codePoint.toRadixString(16));
    }
  });

  test('format constants: 16 kHz mono PCM16, 32 KB/s, LiveKit asked for exactly that', () {
    expect(RecordingFormat.bytesPerSecond, 32000);
    expect(RecordingFormat.bytesPerMs, 32);
    expect(RecordingFormat.samplesFor(const Duration(milliseconds: 100)), 1600);
    expect(RecordingFormat.msForBytes(64000), 2000);
    expect(RecordingFormat.rendererOptions.sampleRate, 16000);
    expect(RecordingFormat.rendererOptions.channels, 1);
  });

  test('duration, size and the share file name', () {
    expect(RecordingText.duration(0), '00:00');
    expect(RecordingText.duration(83999), '01:23');
    expect(RecordingText.duration(3723000), '1:02:03');
    expect(RecordingText.duration(-5), '00:00');
    expect(RecordingText.size(0), '0 B');
    expect(RecordingText.size(512), '512 B');
    expect(RecordingText.size(34 * 1024), '34 KB');
    expect(RecordingText.size(2621440), '2.5 MB');
    expect(RecordingText.size(3 * 1024 * 1024 * 1024), '3.0 GB');
    final r = MeetingRecording(
      id: 'x',
      fileName: 'x.wav',
      createdAt: DateTime(2026, 11, 21, 18, 5).toUtc(),
      title: '  Ijara / shartnoma: "ish"  ',
    );
    expect(
      RecordingText.shareName(r, fallbackTitle: 'Uchrashuv'),
      'TezkorHimoya-Ijara-shartnoma-ish-2026-11-21-18-05.wav',
    );
    final untitled = MeetingRecording(id: 'y', fileName: 'y.wav', createdAt: DateTime(2026, 1, 2, 3, 4).toUtc());
    expect(
      RecordingText.shareName(untitled, fallbackTitle: 'Uchrashuv'),
      'TezkorHimoya-Uchrashuv-2026-01-02-03-04.wav',
    );
    final long = MeetingRecording(id: 'z', fileName: 'z.wav', createdAt: DateTime(2026).toUtc(), title: 'A' * 90);
    expect(RecordingText.shareName(long, fallbackTitle: ''), 'TezkorHimoya-${'A' * 40}-2026-01-01-00-00.wav');
  });

  testWidgets('RecMetaText: one line when it fits, packs parts per line otherwise (no lone "·")', (tester) async {
    Future<List<String>> lines(double width) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: width,
              child: const RecMetaText(['18:05', '31:14', '57.2 MB'], style: TextStyle(fontSize: 10)),
            ),
          ),
        ),
      );
      return [for (final t in tester.widgetList<Text>(find.byType(Text))) t.data!];
    }

    expect(await lines(400), ['18:05 · 31:14 · 57.2 MB']);
    final narrow = await lines(80);
    expect(narrow.length, greaterThan(1));
    expect(narrow.every((l) => !l.startsWith('·') && !l.endsWith('·')), isTrue);
    expect(narrow.join(' · '), '18:05 · 31:14 · 57.2 MB');
  });

  test('RecordingsPlatform: iOS channel call; quiet when disabled or the plugin is missing', () async {
    const channel = MethodChannel('test/recordings');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await RecordingsPlatform(channel: channel, enabled: true).excludeFromBackup('/a/recordings'), isTrue);
    expect(calls.single.method, 'excludeFromBackup');
    expect(calls.single.arguments, {'path': '/a/recordings'});
    expect(await RecordingsPlatform(channel: channel, enabled: false).excludeFromBackup('/a'), isFalse);
    expect(calls, hasLength(1));
    const missing = MethodChannel('test/none-registered');
    expect(await RecordingsPlatform(channel: missing, enabled: true).excludeFromBackup('/a'), isFalse);
    messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'x'));
    expect(await RecordingsPlatform(channel: channel, enabled: true).excludeFromBackup('/a'), isFalse);
  });
}
