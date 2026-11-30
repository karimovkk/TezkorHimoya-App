import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';

import 'voice_media.dart';

// WebM/Ogg (Opus) → CAF ko'chirgich: fiksturalar (Chrome va Firefox
// uslubidagi TTS yozuvlari) va sinov uchun yasalgan holatlar — o'lchamsiz va
// o'lchamli elementlar, BlockGroup, hamma "lacing" turlari, sahifalararo
// paket, stereo, 20/60 ms aralash, boshqa kodek, buzilgan va ataylab katta
// o'lchamli fayllar. macOS'da natija Apple'ning o'z vositasi (afconvert)
// bilan ochib ham ko'riladi.

/// Apple kodlovchisi chiqargan asl paketlar (fikstura WebM/Ogg shulardan yasalgan).
List<Uint8List> applePackets(String base) => parseCaf(fixture('$base.opus.caf')).packets;

Uint8List webm(List<int> segmentBody, {bool unknownSegment = false}) => Uint8List.fromList([
  ...ebmlHeader,
  ...(unknownSegment ? elUnknown(0x18538067, segmentBody) : el(0x18538067, segmentBody)),
]);

List<int> opusTrack({int number = 1, int channels = 1, int family = 0}) => el(0x1654AE6B, [
  ...trackEntry(
    number: number,
    type: 2,
    codec: 'A_OPUS',
    private: opusHead(channels: channels, family: family),
  ),
]);

/// Ma'lum o'lchamli klasterlar, har birida [perCluster] ta SimpleBlock.
List<int> knownClusters(List<Uint8List> packets, {int track = 1, int perCluster = 50}) => [
  for (var c = 0; c < packets.length; c += perCluster)
    ...el(0x1F43B675, [
      ...uintEl(0xE7, c * 20),
      for (var k = c; k < (c + perCluster).clamp(0, packets.length); k++)
        ...el(0xA3, blockBody(track, (k - c) * 20, [packets[k]])),
    ]),
];

void expectSamePackets(CafFile caf, List<Uint8List> expected) {
  expect(caf.packetCount, expected.length);
  for (var i = 0; i < expected.length; i++) {
    expect(caf.packets[i], expected[i], reason: 'packet $i');
  }
}

Future<void> expectApple(Uint8List caf, {required int frames}) async {
  final decoded = await decodeWithAfconvert(caf);
  if (decoded == null) {
    // macOS emas (yoki afconvert yo'q) — tekshiruv o'tkaziladi.
    expect(Platform.isMacOS && File('/usr/bin/afconvert').existsSync(), isFalse);
    return;
  }
  expect(decoded.frames, frames, reason: 'Apple AudioToolbox decodes the CAF with the same frame count');
}

void main() {
  group('fixtures (Chrome WebM / Firefox Ogg, TTS)', () {
    for (final base in ['ru', 'en', 'kk_reading_uz']) {
      test('$base.webm and $base.ogg → the same packets as the Apple original', () async {
        final original = applePackets(base);
        final fromWebm = remuxOpusToCaf(fixture('$base.webm'));
        final fromOgg = remuxOpusToCaf(fixture('$base.ogg'));
        for (final out in [fromWebm, fromOgg]) {
          final caf = parseCaf(out);
          expect(caf.chunks, ['desc', 'pakt', 'data']);
          expect(caf.sampleRate, 48000);
          expect(caf.format, 'opus');
          expect(caf.framesPerPacket, 960);
          expect(caf.channels, 1);
          expect(caf.priming, 312, reason: 'OpusHead pre-skip');
          expect(caf.remainder, 0);
          expect(caf.validFrames, original.length * 960 - 312);
          expect(caf.packetFrames, isEmpty, reason: 'constant frames per packet');
          expectSamePackets(caf, original);
        }
        expect(fromOgg, fromWebm, reason: 'both containers give byte-identical CAF');
        await expectApple(fromWebm, frames: original.length * 960 - 312);
      });
    }

    test('byte-identical to the verified prototype output (webm2caf.py)', () {
      expect(remuxOpusToCaf(fixture('ru.webm')), fixture('ru_from_webm.caf'));
      expect(remuxOpusToCaf(fixture('en.webm')), fixture('en_from_webm.caf'));
    });

    test('runs in a background isolate', () async {
      final out = await remuxOpusToCafInBackground(fixture('en.webm'));
      expect(out, fixture('en_from_webm.caf'));
    });
  });

  group('WebM variants', () {
    final packets = applePackets('ru');

    test('known sizes with SeekHead, Info, Void, Cues and Tags', () async {
      final out = remuxOpusToCaf(
        webm([
          ...el(0x114D9B74, [...el(0x4DBB, uintEl(0x53AC, 1))]), // SeekHead
          ...el(0xEC, List.filled(40, 0)), // Void
          ...el(0x1549A966, [...uintEl(0x2AD7B1, 1000000)]), // Info
          ...opusTrack(),
          ...knownClusters(packets),
          ...el(0x1C53BB6B, [...el(0xBB, uintEl(0xB3, 0))]), // Cues
          ...el(0x1254C367, [...el(0x7373, [])]), // Tags
        ]),
      );
      expectSamePackets(parseCaf(out), packets);
      await expectApple(out, frames: packets.length * 960 - 312);
    });

    test('unknown-size Cluster ends at the next Segment-level element (Cues after the last cluster)', () {
      final half = packets.length ~/ 2;
      final out = remuxOpusToCaf(
        webm(unknownSegment: true, [
          ...opusTrack(),
          ...elUnknown(0x1F43B675, [
            ...uintEl(0xE7, 0),
            for (var k = 0; k < half; k++) ...el(0xA3, blockBody(1, k, [packets[k]])),
          ]),
          ...elUnknown(0x1F43B675, [
            ...uintEl(0xE7, 1),
            for (var k = half; k < packets.length; k++) ...el(0xA3, blockBody(1, k - half, [packets[k]])),
          ]),
          ...el(0x1C53BB6B, [...el(0xBB, uintEl(0xB3, 0))]),
        ]),
      );
      expectSamePackets(parseCaf(out), packets);
    });

    test('BlockGroup with Block and a final DiscardPadding → CAF remainder', () async {
      final n = packets.length;
      final out = remuxOpusToCaf(
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...uintEl(0xE7, 0),
            for (var k = 0; k < n; k++)
              ...el(0xA0, [
                ...el(0xA1, blockBody(1, k, [packets[k]], keyframe: false)),
                ...uintEl(0x9B, 20),
                if (k == n - 1) ...intEl(0x75A2, 5250000), // 5,25 ms → 252 namuna
              ]),
          ]),
        ]),
      );
      final caf = parseCaf(out);
      expectSamePackets(caf, packets);
      expect(caf.remainder, 252);
      expect(caf.validFrames, n * 960 - 312 - 252);
      await expectApple(out, frames: n * 960 - 312 - 252);
    });

    for (final (name, lacing) in [('Xiph', 1), ('EBML', 3)]) {
      test('$name lacing: several frames per block', () async {
        final blocks = <List<int>>[];
        for (var k = 0; k < packets.length; k += 4) {
          final group = packets.sublist(k, (k + 4).clamp(0, packets.length));
          blocks.add(el(0xA3, blockBody(1, k, group, lacing: group.length > 1 ? lacing : 0)));
        }
        final out = remuxOpusToCaf(
          webm([
            ...opusTrack(),
            ...el(0x1F43B675, [...uintEl(0xE7, 0), for (final b in blocks) ...b]),
          ]),
        );
        expectSamePackets(parseCaf(out), packets);
        await expectApple(out, frames: packets.length * 960 - 312);
      });
    }

    test('Xiph lacing with a frame of 255 bytes or more', () {
      final big = combineCode3(packets.sublist(0, 3));
      expect(big.length, greaterThan(255));
      final frames = [big, packets[3], packets[4]];
      final out = remuxOpusToCaf(
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [...uintEl(0xE7, 0), ...el(0xA3, blockBody(1, 0, frames, lacing: 1))]),
        ]),
      );
      expectSamePackets(parseCaf(out), frames);
    });

    test('fixed-size lacing: equal frames', () async {
      final same = [for (var k = 0; k < 30; k++) packets[100]];
      final out = remuxOpusToCaf(
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...uintEl(0xE7, 0),
            for (var k = 0; k < 30; k += 3) ...el(0xA3, blockBody(1, k, same.sublist(k, k + 3), lacing: 2)),
          ]),
        ]),
      );
      expectSamePackets(parseCaf(out), same);
      await expectApple(out, frames: 30 * 960 - 312);
    });

    test('a video track first: only the Opus audio track is taken', () {
      final out = remuxOpusToCaf(
        webm([
          ...el(0x1654AE6B, [
            ...trackEntry(number: 1, type: 1, codec: 'V_VP8'),
            ...trackEntry(number: 2, type: 2, codec: 'A_OPUS', private: opusHead()),
          ]),
          ...el(0x1F43B675, [
            ...uintEl(0xE7, 0),
            for (var k = 0; k < packets.length; k++) ...[
              if (k % 5 == 0) ...el(0xA3, blockBody(1, k, [Uint8List.fromList(List.filled(120, 7))])),
              ...el(0xA3, blockBody(2, k, [packets[k]])),
            ],
          ]),
        ]),
      );
      expectSamePackets(parseCaf(out), packets);
    });

    test('stereo OpusHead → 2 channels in desc', () async {
      final out = remuxOpusToCaf(webm([...opusTrack(channels: 2), ...knownClusters(packets)]));
      expect(parseCaf(out).channels, 2);
      await expectApple(out, frames: packets.length * 960 - 312);
    });

    test('mixed 20 ms and 60 ms packets → variable frames in pakt', () async {
      final mixed = <Uint8List>[];
      for (var k = 0; k + 3 <= packets.length; k += 4) {
        mixed
          ..add(combineCode3(packets.sublist(k, k + 3)))
          ..add(packets[k + 3]);
      }
      final out = remuxOpusToCaf(webm([...opusTrack(), ...knownClusters(mixed)]));
      final caf = parseCaf(out);
      expect(caf.framesPerPacket, 0);
      expect(caf.packetFrames, [for (var k = 0; k < mixed.length; k++) k.isEven ? 2880 : 960]);
      expectSamePackets(caf, mixed);
      final total = mixed.length ~/ 2 * (2880 + 960);
      expect(caf.validFrames, total - 312);
      await expectApple(out, frames: total - 312);
    });

    test('trailing zero padding after a known-size Segment is ignored', () {
      final out = remuxOpusToCaf(
        Uint8List.fromList([
          ...webm([...opusTrack(), ...knownClusters(packets)]),
          ...List.filled(64, 0),
        ]),
      );
      expectSamePackets(parseCaf(out), packets);
    });

    group('rejected (VoiceFormatException)', () {
      void rejects(String why, Uint8List input) =>
          test(why, () => expect(() => remuxOpusToCaf(input), throwsA(isA<VoiceFormatException>())));

      rejects(
        'A_VORBIS only',
        webm([
          ...el(0x1654AE6B, [
            ...trackEntry(number: 1, type: 2, codec: 'A_VORBIS', private: [2, 30, 0]),
          ]),
          ...knownClusters(packets.sublist(0, 10)),
        ]),
      );
      rejects('no Tracks element', webm([...knownClusters(packets.sublist(0, 10))]));
      rejects('no blocks', webm([...opusTrack()]));
      rejects(
        'CodecPrivate is not OpusHead',
        webm([
          ...el(0x1654AE6B, [...trackEntry(number: 1, type: 2, codec: 'A_OPUS', private: List.filled(19, 1))]),
          ...knownClusters(packets.sublist(0, 10)),
        ]),
      );
      rejects('channel mapping family 1', webm([...opusTrack(family: 1), ...knownClusters(packets.sublist(0, 10))]));
      rejects('garbage after the EBML magic', Uint8List.fromList([0x1A, 0x45, 0xDF, 0xA3, 0x00, 0x00, 0x13, 0x37]));
      rejects('empty input', Uint8List(0));
      rejects('random bytes', Uint8List.fromList(List.generate(4000, (i) => (i * 7919 + 13) & 0xFF)));
      rejects(
        'a huge declared size (8-byte vint, 2^55)',
        Uint8List.fromList([...ebmlHeader, ...ebmlId(0x18538067), 0x01, 0x80, 0, 0, 0, 0, 0, 0, ...opusTrack()]),
      );
      final full = webm([...opusTrack(), ...knownClusters(packets)]);
      rejects('truncated in the middle of a cluster', Uint8List.sublistView(full, 0, full.length - 777));
      rejects(
        'a lace table bigger than the block',
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...el(0xA3, [0x81, 0, 0, 0x82, 2, 0xFF, 0xFF, 0xFF, 0x10, 1, 2, 3]),
          ]),
        ]),
      );
      rejects(
        'fixed lacing that does not divide evenly',
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...el(0xA3, [0x81, 0, 0, 0x84, 2, 0xF8, 1, 2, 3, 4, 5, 6, 7]),
          ]),
        ]),
      );
      rejects(
        'a packet bigger than 8 KiB',
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...el(
              0xA3,
              blockBody(1, 0, [
                Uint8List.fromList([0xF8, ...List.filled(9000, 1)]),
              ]),
            ),
          ]),
        ]),
      );
      rejects(
        'an invalid TOC (code 3 with zero frames)',
        webm([
          ...opusTrack(),
          ...el(0x1F43B675, [
            ...el(
              0xA3,
              blockBody(1, 0, [
                Uint8List.fromList([0xFB, 0x00, 1, 2]),
              ]),
            ),
          ]),
        ]),
      );
    });

    test('longer than 15 minutes → tooLong', () {
      // 7 501 × 120 ms (code 3, 6 kadr, bo'sh CBR kadrlar) = 900,12 s.
      final long = [
        for (var k = 0; k < 7501; k++) Uint8List.fromList([0xFB, 0x06]),
      ];
      expect(
        () => remuxOpusToCaf(webm([...opusTrack(), ...knownClusters(long, perCluster: 500)])),
        throwsA(isA<VoiceFormatException>().having((e) => e.tooLong, 'tooLong', isTrue)),
      );
      // Chegarada (7 500 × 120 ms = 900 s) — o'tadi.
      final ok = remuxOpusToCaf(webm([...opusTrack(), ...knownClusters(long.sublist(1), perCluster: 500)]));
      expect(parseCaf(ok).packetCount, 7500);
    });

    test('more than 200 000 packets → rejected without running out of memory', () {
      final tiny = [
        for (var k = 0; k < 200001; k++) Uint8List.fromList([0x18]),
      ]; // 2,5 ms
      expect(
        () => remuxOpusToCaf(webm([...opusTrack(), ...knownClusters(tiny, perCluster: 5000)])),
        throwsA(isA<VoiceFormatException>()),
      );
    });
  });

  group('Ogg variants', () {
    final packets = applePackets('en');

    test('a 60 ms packet continues across pages (continuation flag)', () async {
      final mixed = <Uint8List>[];
      for (var k = 0; k + 3 <= packets.length; k += 4) {
        mixed
          ..add(combineCode3(packets.sublist(k, k + 3)))
          ..add(packets[k + 3]);
      }
      expect(mixed.first.length, greaterThan(255));
      // Sahifada bitta bo'lak: 255 baytdan katta har paket keyingi sahifada davom etadi.
      final ogg = oggStream(mixed, maxSegments: 1, samplesOf: (p) => p[0] & 3 == 3 ? 2880 : 960);
      expect(_pages(ogg).where((p) => p[5] & 1 != 0), isNotEmpty, reason: 'continuation pages exist');
      final out = remuxOpusToCaf(Uint8List.fromList(ogg));
      final caf = parseCaf(out);
      expectSamePackets(caf, mixed);
      expect(caf.framesPerPacket, 0);
      final total = mixed.length ~/ 2 * (2880 + 960);
      await expectApple(out, frames: total - 312);
    });

    test('the final granule trims the end → remainder; a remainder past the last packet drops it', () {
      final n = packets.length;
      final trimmed = parseCaf(remuxOpusToCaf(Uint8List.fromList(oggStream(packets, finalGranule: n * 960 - 500))));
      expect(trimmed.remainder, 500);
      expect(trimmed.validFrames, n * 960 - 312 - 500);
      final dropped = parseCaf(remuxOpusToCaf(Uint8List.fromList(oggStream(packets, finalGranule: n * 960 - 1500))));
      expect(dropped.packetCount, n - 1);
      expect(dropped.remainder, 540);
      expect(dropped.validFrames, n * 960 - 312 - 1500);
    });

    test('pages of a second stream (another serial) are ignored', () {
      final first = oggStream(packets);
      final other = oggStream([
        for (var k = 0; k < 20; k++) Uint8List.fromList([0xF8, k]),
      ], serial: 0x99);
      // Ikkinchi oqim sahifalari birinchi oqimning sarlavhalaridan keyin aralashtiriladi.
      final pages = _pages(first);
      final otherPages = _pages(other);
      final mixed = [...pages[0], ...pages[1], for (final p in otherPages) ...p, for (final p in pages.skip(2)) ...p];
      expectSamePackets(parseCaf(remuxOpusToCaf(Uint8List.fromList(mixed))), packets);
    });

    group('rejected (VoiceFormatException)', () {
      void rejects(String why, List<int> input) => test(
        why,
        () => expect(() => remuxOpusToCaf(Uint8List.fromList(input)), throwsA(isA<VoiceFormatException>())),
      );

      rejects(
        'Vorbis stream',
        oggStream(packets.sublist(0, 5), head: [1, ...'vorbis'.codeUnits, 0, 0, 0, 0, 1, 0x80, 0xBB, 0, 0]),
      );
      final noTags = _pages(oggStream(packets.sublist(0, 5)));
      rejects('OpusTags missing', [...noTags[0], for (final p in noTags.skip(2)) ...p]);
      final good = oggStream(packets.sublist(0, 40));
      rejects('truncated last page', good.sublist(0, good.length - 50));
      rejects('version 1 page', [...good.sublist(0, 4), 1, ...good.sublist(5)]);
      rejects('garbage after the first page', [..._pages(good)[0], ...List.filled(64, 0x55)]);
      rejects('only headers, no audio', [..._pages(good)[0], ..._pages(good)[1]]);
    });
  });

  test('Opus TOC: samples for every config 0–31 × code 0–3', () {
    int perFrame(int config) => config < 12
        ? [480, 960, 1920, 2880][config & 3]
        : config < 16
        ? [480, 960][config & 1]
        : [120, 240, 480, 960][config & 3];
    for (var config = 0; config < 32; config++) {
      for (var code = 0; code < 4; code++) {
        final toc = (config << 3) | code;
        if (code < 3) {
          expect(opusPacketSamples(Uint8List.fromList([toc, 0])), perFrame(config) * (code == 0 ? 1 : 2));
          continue;
        }
        for (final m in [1, 2, 3, 6, 48]) {
          final total = perFrame(config) * m;
          final packet = Uint8List.fromList([toc, m]);
          if (total > 5760) {
            expect(() => opusPacketSamples(packet), throwsA(isA<VoiceFormatException>()), reason: 'cfg $config M $m');
          } else {
            expect(opusPacketSamples(packet), total, reason: 'cfg $config M $m');
          }
        }
        expect(() => opusPacketSamples(Uint8List.fromList([toc])), throwsA(isA<VoiceFormatException>()));
      }
    }
    expect(() => opusPacketSamples(Uint8List(0)), throwsA(isA<VoiceFormatException>()));
  });

  test('only WebM and Ogg are remuxed', () {
    expect(() => remuxOpusToCaf(fixture('ru.m4a')), throwsA(isA<VoiceFormatException>()));
    expect(() => remuxOpusToCaf(fixture('ru.opus.caf')), throwsA(isA<VoiceFormatException>()));
  });
}

/// Ogg baytlarini sahifalarga bo'ladi (sinov uchun).
List<List<int>> _pages(List<int> ogg) {
  final out = <List<int>>[];
  var i = 0;
  while (i < ogg.length) {
    final n = ogg[i + 26];
    var len = 27 + n;
    for (var k = 0; k < n; k++) {
      len += ogg[i + 27 + k];
    }
    out.add(ogg.sublist(i, i + len));
    i += len;
  }
  return out;
}
