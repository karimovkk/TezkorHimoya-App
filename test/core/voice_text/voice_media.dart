// Ovozli xabar testlari uchun yordamchilar: fikstura fayllar (TTS — haqiqiy
// odam ovozi yo'q), CAF'ni qayta o'qish va sinov uchun WebM/Ogg yasash.
//
// Fiksturalar: test/fixtures/voice/ — `tool/voice_text/mux.swift` bilan
// Apple Opus kodlovchisi chiqargan `*.opus.caf` paketlaridan yasalgan
// Chrome uslubidagi `*.webm` (o'lchamsiz Segment/Cluster) va Firefox
// uslubidagi `*.ogg`; `*_from_webm.caf` — `tool/voice_text/webm2caf.py`
// prototipi natijasi (iOS 27.2 va macOS'da o'qilishi tekshirilgan).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

Uint8List fixture(String name) => File('test/fixtures/voice/$name').readAsBytesSync();

/// Qayta o'qilgan CAF.
class CafFile {
  CafFile({
    required this.chunks,
    required this.sampleRate,
    required this.format,
    required this.framesPerPacket,
    required this.channels,
    required this.packetCount,
    required this.validFrames,
    required this.priming,
    required this.remainder,
    required this.packetSizes,
    required this.packetFrames,
    required this.packets,
  });

  final List<String> chunks;
  final double sampleRate;
  final String format;
  final int framesPerPacket;
  final int channels;
  final int packetCount;
  final int validFrames;
  final int priming;
  final int remainder;
  final List<int> packetSizes;

  /// Kadrlar soni o'zgaruvchan bo'lsa — har paketniki (aks holda bo'sh).
  final List<int> packetFrames;
  final List<Uint8List> packets;
}

int _vlq(Uint8List b, List<int> at) {
  var v = 0;
  while (true) {
    final c = b[at[0]++];
    v = (v << 7) | (c & 0x7F);
    if (c & 0x80 == 0) return v;
  }
}

CafFile parseCaf(Uint8List b) {
  final d = ByteData.sublistView(b);
  if (ascii.decode(b.sublist(0, 4)) != 'caff') throw const FormatException('not caf');
  var i = 8;
  final chunks = <String>[];
  late double sampleRate;
  late String format;
  late int fpp, channels, count, valid, priming, remainder;
  final sizes = <int>[], frames = <int>[];
  Uint8List? data;
  Uint8List? paktBody;
  while (i < b.length) {
    final type = ascii.decode(b.sublist(i, i + 4));
    final size = d.getInt64(i + 4);
    final body = Uint8List.sublistView(b, i + 12, i + 12 + size);
    chunks.add(type);
    if (type == 'desc') {
      sampleRate = d.getFloat64(i + 12);
      format = ascii.decode(body.sublist(8, 12));
      fpp = d.getUint32(i + 12 + 20);
      channels = d.getUint32(i + 12 + 24);
    } else if (type == 'pakt') {
      paktBody = body;
    } else if (type == 'data') {
      data = Uint8List.sublistView(body, 4);
    }
    i += 12 + size;
  }
  final pd = ByteData.sublistView(paktBody!);
  count = pd.getInt64(0);
  valid = pd.getInt64(8);
  priming = pd.getInt32(16);
  remainder = pd.getInt32(20);
  final at = [24];
  for (var k = 0; k < count; k++) {
    sizes.add(_vlq(paktBody, at));
    if (fpp == 0) frames.add(_vlq(paktBody, at));
  }
  if (at[0] != paktBody.length) throw const FormatException('pakt has trailing bytes');
  final packets = <Uint8List>[];
  var o = 0;
  for (final s in sizes) {
    packets.add(Uint8List.sublistView(data!, o, o + s));
    o += s;
  }
  if (o != data!.length) throw const FormatException('data length differs from the packet table');
  return CafFile(
    chunks: chunks,
    sampleRate: sampleRate,
    format: format,
    framesPerPacket: fpp,
    channels: channels,
    packetCount: count,
    validFrames: valid,
    priming: priming,
    remainder: remainder,
    packetSizes: sizes,
    packetFrames: frames,
    packets: packets,
  );
}

// ---------------------------------------------------------------- EBML (WebM) yozuvchisi

/// Element ID baytlari (belgi bitlari bilan).
List<int> ebmlId(int id) {
  final out = <int>[];
  for (var s = 24; s >= 0; s -= 8) {
    final byte = (id >> s) & 0xFF;
    if (byte != 0 || out.isNotEmpty) out.add(byte);
  }
  return out;
}

/// O'lcham vint ([width] — majburiy bayt soni, yo'q bo'lsa eng qisqasi).
List<int> ebmlSize(int v, {int? width}) {
  for (var len = width ?? 1; len <= 8; len++) {
    final max = (1 << (7 * len)) - 2;
    if (v <= max) {
      final marked = v | (1 << (7 * len));
      return [for (var k = len - 1; k >= 0; k--) (marked >> (8 * k)) & 0xFF];
    }
  }
  throw ArgumentError(v);
}

const ebmlUnknownSize = [0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF];

List<int> el(int id, List<int> body) => [...ebmlId(id), ...ebmlSize(body.length), ...body];

List<int> elUnknown(int id, List<int> body) => [...ebmlId(id), ...ebmlUnknownSize, ...body];

List<int> uintEl(int id, int v) {
  final bytes = <int>[];
  var x = v;
  do {
    bytes.insert(0, x & 0xFF);
    x >>= 8;
  } while (x > 0);
  return el(id, bytes);
}

List<int> intEl(int id, int v, {int width = 4}) => el(id, [for (var k = width - 1; k >= 0; k--) (v >> (8 * k)) & 0xFF]);

List<int> strEl(int id, String s) => el(id, ascii.encode(s));

List<int> opusHead({int channels = 1, int preSkip = 312, int family = 0}) => [
  ...ascii.encode('OpusHead'),
  1,
  channels,
  preSkip & 0xFF,
  preSkip >> 8,
  0x80, 0xBB, 0, 0, // 48000
  0, 0, // gain
  family,
  if (family != 0) ...[1, 0, 0], // stream count, coupled, mapping (ataylab — rad etiladi)
];

const ebmlHeader = [
  0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42, 0x86, 0x81, 0x01, 0x42, 0xF7, 0x81, 0x01, 0x42, 0xF2, 0x81, //
  0x04, 0x42, 0xF3, 0x81, 0x08, 0x42, 0x82, 0x84, 0x77, 0x65, 0x62, 0x6D, 0x42, 0x87, 0x81, 0x04, //
  0x42, 0x85, 0x81, 0x02,
];

List<int> trackEntry({required int number, required int type, required String codec, List<int>? private}) => el(0xAE, [
  ...uintEl(0xD7, number),
  ...uintEl(0x73C5, number),
  ...uintEl(0x83, type),
  ...strEl(0x86, codec),
  if (private != null) ...el(0x63A2, private),
  if (type == 2) ...el(0xE1, [...uintEl(0x9F, 1)]),
]);

/// Blok tarkibi: yo'lak, vaqt, bayroqlar (lacing), kadrlar.
List<int> blockBody(int track, int time, List<Uint8List> frames, {int lacing = 0, bool keyframe = true}) {
  final head = [...ebmlSize(track), (time >> 8) & 0xFF, time & 0xFF, (keyframe ? 0x80 : 0) | (lacing << 1)];
  if (lacing == 0) return [...head, ...frames.single];
  final lace = <int>[frames.length - 1];
  switch (lacing) {
    case 1: // Xiph
      for (final f in frames.take(frames.length - 1)) {
        var n = f.length;
        while (n >= 255) {
          lace.add(255);
          n -= 255;
        }
        lace.add(n);
      }
    case 3: // EBML
      lace.addAll(ebmlSize(frames.first.length));
      for (var k = 1; k < frames.length - 1; k++) {
        final diff = frames[k].length - frames[k - 1].length;
        // 2 baytlik ishorali vint: qiymat + (2^13 - 1).
        lace.addAll(ebmlSize(diff + ((1 << 13) - 1), width: 2));
      }
    case 2: // qat'iy
      break;
  }
  return [...head, ...lace, for (final f in frames) ...f];
}

// ---------------------------------------------------------------- Ogg yozuvchisi

final _crcTable = List<int>.generate(256, (i) {
  var r = i << 24;
  for (var k = 0; k < 8; k++) {
    r = (r & 0x80000000) != 0 ? ((r << 1) ^ 0x04C11DB7) & 0xFFFFFFFF : (r << 1) & 0xFFFFFFFF;
  }
  return r;
});

int _oggCrc(List<int> d) {
  var c = 0;
  for (final b in d) {
    c = ((c << 8) & 0xFFFFFFFF) ^ _crcTable[((c >> 24) & 0xFF) ^ b];
  }
  return c;
}

/// Bitta Ogg sahifasi: [segments] — tayyor bo'laklar jadvali (paketlar 255 ga bo'lingan).
List<int> oggPage({
  required List<int> segments,
  required List<int> body,
  required int granule,
  required int serial,
  required int seq,
  int flags = 0,
}) {
  final h = ByteData(27);
  h.setUint32(0, 0x4F676753); // OggS
  h.setUint8(4, 0);
  h.setUint8(5, flags);
  h.setInt64(6, granule, Endian.little);
  h.setUint32(14, serial, Endian.little);
  h.setUint32(18, seq, Endian.little);
  h.setUint8(26, segments.length);
  final page = [...h.buffer.asUint8List(), ...segments, ...body];
  final crc = _oggCrc(page);
  page[22] = crc & 0xFF;
  page[23] = (crc >> 8) & 0xFF;
  page[24] = (crc >> 16) & 0xFF;
  page[25] = (crc >> 24) & 0xFF;
  return page;
}

/// Paketlar → Ogg oqimi (Firefox uslubi): `OpusHead` va `OpusTags` o'z
/// sahifalarida, keyin ovoz paketlari. Sahifada ko'pi bilan [maxSegments]
/// bo'lak — kichik qiymatda 255 baytdan katta paket sahifadan sahifaga
/// davom etadi (davom bayrog'i bilan). Granula — sahifada tugagan paketlar
/// namunalari yig'indisi (pre-skip bilan); paket tugamagan sahifada — -1.
/// [finalGranule] — oxirgi sahifa granulasi (oxiridagi bo'shliqni sinash uchun).
List<int> oggStream(
  List<Uint8List> audio, {
  List<int>? head,
  int serial = 0x1234ABCD,
  int maxSegments = 255,
  int? finalGranule,
  int Function(Uint8List packet)? samplesOf,
}) {
  final out = <int>[];
  var seq = 0;
  List<int> lace(int length) => [for (var n = length; n >= 255; n -= 255) 255, length % 255];
  final h = head ?? opusHead();
  out.addAll(oggPage(segments: lace(h.length), body: h, granule: 0, serial: serial, seq: seq++, flags: 2));
  final tags = [...ascii.encode('OpusTags'), 4, 0, 0, 0, ...ascii.encode('test'), 0, 0, 0, 0];
  out.addAll(oggPage(segments: lace(tags.length), body: tags, granule: 0, serial: serial, seq: seq++));
  // Hamma bo'laklar: (bo'lak uzunligi, shu bo'lak paketni tugatadimi, paket raqami).
  final segs = <(int, bool, int)>[];
  for (var k = 0; k < audio.length; k++) {
    final t = lace(audio[k].length);
    for (var j = 0; j < t.length; j++) {
      segs.add((t[j], j == t.length - 1, k));
    }
  }
  final flat = [for (final p in audio) ...p];
  var offset = 0;
  var granule = 0;
  var i = 0;
  var continued = false;
  while (i < segs.length) {
    final page = segs.sublist(i, (i + maxSegments).clamp(0, segs.length));
    i += page.length;
    final length = page.fold<int>(0, (a, s) => a + s.$1);
    var finished = false;
    for (final (_, ends, k) in page) {
      if (ends) {
        granule += (samplesOf ?? (_) => 960)(audio[k]);
        finished = true;
      }
    }
    final last = i >= segs.length;
    out.addAll(
      oggPage(
        segments: [for (final s in page) s.$1],
        body: flat.sublist(offset, offset + length),
        granule: !finished ? -1 : (last && finalGranule != null ? finalGranule : granule),
        serial: serial,
        seq: seq++,
        flags: (continued ? 1 : 0) | (last ? 4 : 0),
      ),
    );
    offset += length;
    continued = !page.last.$2;
  }
  return out;
}

/// Bir xil TOC'li (code 0) bir necha paketni bitta code 3 (VBR) paketga
/// birlashtiradi (RFC 6716 §3.2.5): 3 × 20 ms = 60 ms — haqiqiy, ochiladigan
/// paket; 255 baytdan katta bo'lgani uchun Ogg'da sahifalararo davom etadi.
Uint8List combineCode3(List<Uint8List> packets) {
  final toc = packets.first[0];
  if (packets.any((p) => p[0] != toc) || toc & 3 != 0) throw ArgumentError('different TOC');
  final frames = [for (final p in packets) Uint8List.sublistView(p, 1)];
  return Uint8List.fromList([
    toc | 3,
    0x80 | frames.length, // VBR, to'ldirishsiz, M kadr
    for (final f in frames.take(frames.length - 1))
      ...(f.length < 252 ? [f.length] : [252 + (f.length - 252) % 4, (f.length - 252) ~/ 4]),
    for (final f in frames) ...f,
  ]);
}

/// macOS'da Apple'ning o'z vositasi bilan CAF'ni WAV'ga ochib ko'radi
/// (AudioToolbox o'qiy oladimi). Boshqa tizimda — null (tekshiruv o'tkaziladi).
Future<({int frames, double seconds})?> decodeWithAfconvert(Uint8List caf) async {
  if (!Platform.isMacOS || !File('/usr/bin/afconvert').existsSync()) return null;
  final dir = await Directory.systemTemp.createTemp('vt_caf_');
  try {
    final input = File('${dir.path}/in.caf')..writeAsBytesSync(caf);
    final output = '${dir.path}/out.wav';
    final r = await Process.run('/usr/bin/afconvert', ['-f', 'WAVE', '-d', 'LEI16@48000', input.path, output]);
    if (r.exitCode != 0) throw StateError('afconvert failed: ${r.stderr}');
    final info = await Process.run('/usr/bin/afinfo', [output]);
    final text = '${info.stdout}';
    final frames = int.parse(
      RegExp(r'audio (\d+) valid frames').firstMatch(text)?.group(1) ??
          RegExp(r'audio packets: (\d+)').firstMatch(text)!.group(1)!,
    );
    final seconds = double.parse(RegExp(r'estimated duration: ([\d.]+)').firstMatch(text)!.group(1)!);
    return (frames: frames, seconds: seconds);
  } finally {
    await dir.delete(recursive: true);
  }
}
