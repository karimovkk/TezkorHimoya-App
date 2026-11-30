import 'dart:isolate';
import 'dart:typed_data';

import 'audio_sniff.dart';

/// Opus ovozli xabarni (WebM yoki Ogg ichida) Apple CAF fayliga ko'chiradi —
/// ovozning o'zi qayta kodlanmaydi, faqat "quti" almashadi.
///
/// Nega: Chrome, Edge va Android Chrome ovozli xabarni WebM (Opus) qilib
/// yozadi, iPhone esa WebM'ni umuman o'qiy olmaydi (AVFoundation `typ?`).
/// Opus'ni CAF ichida esa o'qiydi — matnga o'girish ham, eshitish ham shu
/// fayl bilan ishlaydi (2026-11-21 sinovlari: iOS 27.2 va macOS 27.2.1,
/// `tool/voice_text/webm2caf.py` — shu kodning prototipi).
///
/// Chiqish (big-endian): `caff` v1 → `desc` (48 000 Hz, `opus`, kanallar —
/// `OpusHead`) → `pakt` (paketlar soni, haqiqiy kadrlar, `OpusHead` pre-skip
/// va oxirgi bo'sh kadrlar, har paket o'lchami VLQ; kadrlar soni har xil
/// bo'lsa — ularning ham) → `data`. `kuki` bo'lagi kerak emas (sinovda
/// tekshirilgan).
///
/// Har qanday nosozlikda [VoiceFormatException] (fayl yuklab olish va boshqa
/// ilovada ochish baribir ishlaydi). Ovoz va matn hech qayerga yozilmaydi.
Uint8List remuxOpusToCaf(Uint8List input) {
  if (input.length > OpusCafLimits.maxInputBytes) throw const VoiceFormatException('too_big');
  final track = switch (sniffAudio(input)) {
    AudioContainer.webm => _WebmReader(input).read(),
    AudioContainer.ogg => _OggReader(input).read(),
    _ => throw const VoiceFormatException('not_opus_container'),
  };
  return writeOpusCaf(track);
}

/// [remuxOpusToCaf] alohida isolate'da (katta faylda kadrlar qotmasin).
Future<Uint8List> remuxOpusToCafInBackground(Uint8List input) => Isolate.run(() => remuxOpusToCaf(input));

/// Ko'chirib bo'lmadi: format noto'g'ri, Opus emas, buzilgan yoki juda katta.
/// [reason] — ichki sabab (ekranda ko'rsatilmaydi).
class VoiceFormatException implements Exception {
  const VoiceFormatException(this.reason);

  final String reason;

  static const tooLongReason = 'too_long';

  /// Davomiyligi [OpusCafLimits.maxSeconds] dan oshdi (xabar matni boshqa).
  bool get tooLong => reason == tooLongReason;

  @override
  String toString() => 'VoiceFormatException($reason)';
}

/// Himoya chegaralari: buzilgan yoki ataylab yasalgan fayl xotirani to'ldirmasin.
abstract final class OpusCafLimits {
  static const maxInputBytes = 50 * 1024 * 1024;
  static const maxPackets = 200000;
  static const maxPacketBytes = 8 * 1024;
  static const maxDepth = 8;

  /// 15 daqiqa (ovozli xabar web'da 5 daqiqagacha yoziladi).
  static const maxSeconds = 900;
}

/// Konteynerdan olingan Opus oqimi.
class OpusTrack {
  const OpusTrack({required this.channels, required this.preSkip, required this.packets, this.remainder = 0});

  /// `OpusHead` dagi kanallar (1 yoki 2).
  final int channels;

  /// Boshidagi tashlanadigan namunalar (48 kHz).
  final int preSkip;
  final List<Uint8List> packets;

  /// Oxirgi paketdagi tashlanadigan namunalar (WebM `DiscardPadding`, Ogg granula).
  final int remainder;
}

/// Bitta Opus paketidagi namunalar soni (48 kHz), RFC 6716 §3.1 (TOC bayti).
int opusPacketSamples(Uint8List packet) {
  if (packet.isEmpty) throw const VoiceFormatException('empty_packet');
  final toc = packet[0];
  final config = toc >> 3;
  final perFrame = config < 12
      ? const [480, 960, 1920, 2880][config & 3]
      : config < 16
      ? const [480, 960][config & 1]
      : const [120, 240, 480, 960][config & 3];
  final int frames;
  switch (toc & 3) {
    case 0:
      frames = 1;
    case 1:
    case 2:
      frames = 2;
    default:
      if (packet.length < 2) throw const VoiceFormatException('bad_packet');
      frames = packet[1] & 0x3F;
  }
  final total = perFrame * frames;
  if (frames == 0 || total > 5760) throw const VoiceFormatException('bad_packet');
  return total;
}

/// [track] ni CAF fayliga yozadi.
Uint8List writeOpusCaf(OpusTrack track) {
  final packets = track.packets;
  if (packets.isEmpty) throw const VoiceFormatException('no_packets');
  if (packets.length > OpusCafLimits.maxPackets) throw const VoiceFormatException('too_many_packets');
  if (track.channels < 1 || track.channels > 2) throw const VoiceFormatException('channels');
  final frames = List<int>.filled(packets.length, 0);
  var total = 0;
  var dataBytes = 0;
  for (var i = 0; i < packets.length; i++) {
    final p = packets[i];
    if (p.length > OpusCafLimits.maxPacketBytes) throw const VoiceFormatException('packet_too_big');
    frames[i] = opusPacketSamples(p);
    total += frames[i];
    dataBytes += p.length;
  }
  if (total > OpusCafLimits.maxSeconds * 48000) throw const VoiceFormatException(VoiceFormatException.tooLongReason);
  final constant = frames.every((f) => f == frames.first) ? frames.first : 0;
  final valid = total - track.preSkip - track.remainder;
  if (track.preSkip < 0 || track.remainder < 0 || valid <= 0) throw const VoiceFormatException('too_short');

  final table = BytesBuilder(copy: false);
  for (var i = 0; i < packets.length; i++) {
    _vlq(table, packets[i].length);
    if (constant == 0) _vlq(table, frames[i]);
  }
  final pakt = table.takeBytes();

  const header = 8;
  const descSize = 32;
  final paktSize = 24 + pakt.length;
  final dataSize = 4 + dataBytes;
  final out = Uint8List(header + 12 + descSize + 12 + paktSize + 12 + dataSize);
  final v = ByteData.sublistView(out);
  var o = 0;
  void fourcc(String s) {
    for (var k = 0; k < 4; k++) {
      out[o++] = s.codeUnitAt(k);
    }
  }

  void chunk(String type, int size) {
    fourcc(type);
    v.setInt64(o, size);
    o += 8;
  }

  fourcc('caff');
  v.setUint16(o, 1);
  v.setUint16(o + 2, 0);
  o += 4;

  chunk('desc', descSize);
  v.setFloat64(o, 48000);
  o += 8;
  fourcc('opus');
  for (final field in [0, 0, constant, track.channels, 0]) {
    v.setUint32(o, field);
    o += 4;
  }

  chunk('pakt', paktSize);
  v.setInt64(o, packets.length);
  v.setInt64(o + 8, valid);
  v.setInt32(o + 16, track.preSkip);
  v.setInt32(o + 20, track.remainder);
  o += 24;
  out.setRange(o, o + pakt.length, pakt);
  o += pakt.length;

  chunk('data', dataSize);
  v.setUint32(o, 0); // edit count
  o += 4;
  for (final p in packets) {
    out.setRange(o, o + p.length, p);
    o += p.length;
  }
  return out;
}

/// CAF `pakt` jadvalidagi son: 7 bitlik guruhlar, oxirgisidan boshqasida yuqori bit.
void _vlq(BytesBuilder out, int value) {
  final groups = <int>[value & 0x7F];
  var rest = value >> 7;
  while (rest > 0) {
    groups.add(0x80 | (rest & 0x7F));
    rest >>= 7;
  }
  for (var i = groups.length - 1; i >= 0; i--) {
    out.addByte(groups[i]);
  }
}

/// `OpusHead` (RFC 7845 §5.1): versiya, kanallar, pre-skip; xaritalash oilasi faqat 0 (mono/stereo).
({int channels, int preSkip}) _opusHead(Uint8List head) {
  const magic = [0x4F, 0x70, 0x75, 0x73, 0x48, 0x65, 0x61, 0x64]; // OpusHead
  if (head.length < 19) throw const VoiceFormatException('opus_head');
  for (var i = 0; i < magic.length; i++) {
    if (head[i] != magic[i]) throw const VoiceFormatException('opus_head');
  }
  if (head[8] >> 4 != 0) throw const VoiceFormatException('opus_version');
  final channels = head[9];
  final family = head[18];
  if (family != 0 || channels < 1 || channels > 2) throw const VoiceFormatException('opus_mapping');
  return (channels: channels, preSkip: head[10] | (head[11] << 8));
}

/// Oxirgi bo'sh kadrlar oxirgi paketdan ko'p bo'lsa — butunlay bo'sh paketlar tashlanadi
/// (CAF'da qoldiq faqat oxirgi paketga tegishli).
OpusTrack _trimmed(int channels, int preSkip, List<Uint8List> packets, int remainder) {
  var rest = remainder < 0 ? 0 : remainder;
  while (packets.length > 1 && rest > 0) {
    final last = opusPacketSamples(packets.last);
    if (rest < last) break;
    rest -= last;
    packets.removeLast();
  }
  if (packets.length == 1 && rest >= opusPacketSamples(packets.single)) rest = 0;
  return OpusTrack(channels: channels, preSkip: preSkip, packets: packets, remainder: rest);
}

// ---------------------------------------------------------------- WebM

/// WebM / Matroska (EBML) o'quvchisi: birinchi Opus audio yo'lagining paketlari.
///
/// Chrome MediaRecorder `Segment` va `Cluster` ni o'lchamsiz ("noma'lum")
/// yozadi — bunday `Cluster` keyingi `Segment` darajasidagi element bilan
/// tugaydi. `SimpleBlock` va `BlockGroup`/`Block`, hamma "lacing" turlari
/// (yo'q, Xiph, qat'iy, EBML), oxiridagi `DiscardPadding`.
class _WebmReader {
  _WebmReader(this.b);

  final Uint8List b;

  static const _ebml = 0x1A45DFA3;
  static const _segment = 0x18538067;
  static const _tracks = 0x1654AE6B;
  static const _trackEntry = 0xAE;
  static const _audio = 0xE1;
  static const _cluster = 0x1F43B675;
  static const _blockGroup = 0xA0;
  static const _trackNumber = 0xD7;
  static const _trackType = 0x83;
  static const _codecId = 0x86;
  static const _codecPrivate = 0x63A2;
  static const _simpleBlock = 0xA3;
  static const _block = 0xA1;
  static const _discardPadding = 0x75A2;

  /// `Segment` darajasidagi elementlar: o'lchamsiz `Cluster` shulardan birida tugaydi.
  static const _segmentLevel = {
    0x114D9B74, // SeekHead
    0x1549A966, // Info
    _tracks,
    _cluster,
    0x1C53BB6B, // Cues
    0x1254C367, // Tags
    0x1043A770, // Chapters
    0x1941A469, // Attachments
  };

  final _entries = <_TrackEntry>[];
  _TrackEntry? _current;

  /// (yo'lak, paket, shu blokning DiscardPadding'i — faqat blok oxirgi paketida)
  final _blocks = <(int, Uint8List, int)>[];

  OpusTrack read() {
    _level(0, b.length, 0, 0);
    final track = _entries.where((t) => t.type == 2 && t.codec == 'A_OPUS').firstOrNull;
    if (track == null) throw const VoiceFormatException('no_opus_track');
    final head = _opusHead(track.private ?? Uint8List(0));
    final packets = <Uint8List>[];
    var padding = 0;
    for (final (number, packet, discard) in _blocks) {
      if (number != track.number || packet.isEmpty) continue;
      packets.add(packet);
      padding = discard;
    }
    if (packets.isEmpty) throw const VoiceFormatException('no_packets');
    // DiscardPadding — nanosekund; 48 kHz namunaga.
    final remainder = padding > 0 ? (padding * 48000 / 1000000000).round() : 0;
    return _trimmed(head.channels, head.preSkip, packets, remainder);
  }

  /// [start, end) oralig'idagi elementlar; [parent] — ota element ID'si.
  void _level(int start, int end, int parent, int depth) {
    if (depth > OpusCafLimits.maxDepth) throw const VoiceFormatException('too_deep');
    var i = start;
    while (i < end) {
      // Fayl oxiridagi to'ldirish (0 baytlar) — hujjat tugadi.
      if (parent == 0 && b[i] == 0) break;
      final (id, idLen) = _id(i, end);
      final (size, sizeLen) = _size(i + idLen, end);
      final body = i + idLen + sizeLen;
      if (size < 0) {
        if (id == _segment && parent == 0) {
          // O'lchamsiz Segment — fayl oxirigacha (yoki keyingi EBML sarlavhasigacha).
          i = _unknownSize(body, end, id, depth);
          continue;
        }
        if (id == _cluster && parent == _segment) {
          i = _unknownSize(body, end, id, depth);
          continue;
        }
        throw const VoiceFormatException('unknown_size');
      }
      if (size > end - body) throw const VoiceFormatException('size_out_of_range');
      _element(id, body, body + size, parent, depth);
      i = body + size;
    }
  }

  /// O'lchamsiz element: tarkibi tugagan joyni qaytaradi.
  int _unknownSize(int body, int end, int id, int depth) {
    if (depth + 1 > OpusCafLimits.maxDepth) throw const VoiceFormatException('too_deep');
    var j = body;
    while (j < end) {
      final (child, childLen) = _id(j, end);
      if (child == _ebml) break; // keyingi hujjat
      if (id == _cluster && _segmentLevel.contains(child)) break;
      final (size, sizeLen) = _size(j + childLen, end);
      final childBody = j + childLen + sizeLen;
      if (size < 0) {
        if (id == _segment && child == _cluster) {
          j = _unknownSize(childBody, end, child, depth + 1);
          continue;
        }
        throw const VoiceFormatException('unknown_size');
      }
      if (size > end - childBody) throw const VoiceFormatException('size_out_of_range');
      _element(child, childBody, childBody + size, id, depth + 1);
      j = childBody + size;
    }
    return j;
  }

  void _element(int id, int s, int e, int parent, int depth) {
    switch (id) {
      case _segment when parent == 0:
        _level(s, e, id, depth + 1);
      case _tracks when parent == _segment:
        _level(s, e, id, depth + 1);
      case _trackEntry when parent == _tracks:
        final entry = _TrackEntry();
        _entries.add(entry);
        _current = entry;
        _level(s, e, id, depth + 1);
        _current = null;
      case _audio when parent == _trackEntry:
        _level(s, e, id, depth + 1);
      case _cluster when parent == _segment:
        _level(s, e, id, depth + 1);
      case _blockGroup when parent == _cluster:
        _blockGroupAt(s, e, depth + 1);
      case _simpleBlock when parent == _cluster:
        _blockAt(s, e, 0);
      case _trackNumber when parent == _trackEntry:
        _current?.number = _uint(s, e);
      case _trackType when parent == _trackEntry:
        _current?.type = _uint(s, e);
      case _codecId when parent == _trackEntry:
        _current?.codec = String.fromCharCodes(b, s, e).replaceAll('\u0000', '').trim();
      case _codecPrivate when parent == _trackEntry:
        _current?.private = Uint8List.sublistView(b, s, e);
      default:
        // Boshqa hammasi (EBML sarlavhasi, SeekHead, Info, Cues, Tags, Void, CRC …) o'tkaziladi.
        break;
    }
  }

  void _blockGroupAt(int s, int e, int depth) {
    if (depth > OpusCafLimits.maxDepth) throw const VoiceFormatException('too_deep');
    int? blockStart;
    int? blockEnd;
    var padding = 0;
    var i = s;
    while (i < e) {
      final (id, idLen) = _id(i, e);
      final (size, sizeLen) = _size(i + idLen, e);
      final body = i + idLen + sizeLen;
      if (size < 0 || size > e - body) throw const VoiceFormatException('size_out_of_range');
      if (id == _block) {
        blockStart = body;
        blockEnd = body + size;
      } else if (id == _discardPadding) {
        padding = _int(body, body + size);
      }
      i = body + size;
    }
    if (blockStart != null) _blockAt(blockStart, blockEnd!, padding);
  }

  /// Blok: yo'lak raqami (vint), 16 bitli vaqt, bayroqlar, keyin bir yoki bir nechta kadr.
  void _blockAt(int s, int e, int padding) {
    final (track, trackLen) = _size(s, e);
    if (track < 0) throw const VoiceFormatException('bad_block');
    var p = s + trackLen + 2;
    if (p >= e) throw const VoiceFormatException('bad_block');
    final flags = b[p++];
    final lacing = (flags >> 1) & 3;
    final sizes = <int>[];
    if (lacing == 0) {
      sizes.add(e - p);
    } else {
      if (p >= e) throw const VoiceFormatException('bad_lacing');
      final count = b[p++] + 1;
      switch (lacing) {
        case 1: // Xiph
          for (var k = 0; k < count - 1; k++) {
            var size = 0;
            while (true) {
              if (p >= e) throw const VoiceFormatException('bad_lacing');
              final byte = b[p++];
              size += byte;
              if (byte != 255) break;
            }
            sizes.add(size);
          }
        case 3: // EBML: birinchisi o'lcham, keyingilari — farq (ishorali vint)
          final (first, firstLen) = _size(p, e);
          if (first < 0) throw const VoiceFormatException('bad_lacing');
          p += firstLen;
          sizes.add(first);
          for (var k = 1; k < count - 1; k++) {
            final (raw, rawLen) = _size(p, e, allowUnknown: false);
            p += rawLen;
            final next = sizes.last + raw - ((1 << (7 * rawLen - 1)) - 1);
            sizes.add(next);
          }
        default: // 2 — qat'iy: hamma kadr teng
          final rest = e - p;
          if (rest % count != 0) throw const VoiceFormatException('bad_lacing');
          for (var k = 0; k < count - 1; k++) {
            sizes.add(rest ~/ count);
          }
      }
      final used = sizes.fold<int>(0, (a, x) => a + x);
      if (sizes.any((x) => x < 0) || used > e - p) throw const VoiceFormatException('bad_lacing');
      sizes.add(e - p - used);
    }
    for (var k = 0; k < sizes.length; k++) {
      final last = k == sizes.length - 1;
      _blocks.add((track, Uint8List.sublistView(b, p, p + sizes[k]), last ? padding : 0));
      if (_blocks.length > OpusCafLimits.maxPackets * 2) throw const VoiceFormatException('too_many_packets');
      p += sizes[k];
    }
  }

  /// Element ID (belgi bitlari bilan, 1–4 bayt).
  (int, int) _id(int i, int end) {
    if (i >= end) throw const VoiceFormatException('truncated');
    final first = b[i];
    final len = first >= 0x80
        ? 1
        : first >= 0x40
        ? 2
        : first >= 0x20
        ? 3
        : first >= 0x10
        ? 4
        : 0;
    if (len == 0 || i + len > end) throw const VoiceFormatException('bad_id');
    var value = 0;
    for (var k = 0; k < len; k++) {
      value = (value << 8) | b[i + k];
    }
    return (value, len);
  }

  /// O'lcham (vint, 1–8 bayt, belgi biti olib tashlanadi); hamma bitlar 1 — noma'lum (-1).
  (int, int) _size(int i, int end, {bool allowUnknown = true}) {
    if (i >= end) throw const VoiceFormatException('truncated');
    final first = b[i];
    var len = 1;
    var mask = 0x80;
    while (len <= 8 && (first & mask) == 0) {
      len++;
      mask >>= 1;
    }
    if (len > 8 || i + len > end) throw const VoiceFormatException('bad_size');
    var value = first & (mask - 1);
    var allOnes = value == mask - 1;
    for (var k = 1; k < len; k++) {
      final byte = b[i + k];
      value = (value << 8) | byte;
      if (byte != 0xFF) allOnes = false;
    }
    if (allOnes && allowUnknown) return (-1, len);
    return (value, len);
  }

  int _uint(int s, int e) {
    if (e - s > 8) throw const VoiceFormatException('bad_uint');
    var value = 0;
    for (var k = s; k < e; k++) {
      value = (value << 8) | b[k];
    }
    return value;
  }

  int _int(int s, int e) {
    if (e == s) return 0;
    if (e - s > 8) throw const VoiceFormatException('bad_int');
    var value = _uint(s, e);
    final bits = (e - s) * 8;
    if (bits < 64 && (value & (1 << (bits - 1))) != 0) value -= 1 << bits;
    return value;
  }
}

class _TrackEntry {
  int number = 1;
  int type = 0;
  String codec = '';
  Uint8List? private;
}

// ---------------------------------------------------------------- Ogg

/// Ogg o'quvchisi (RFC 3533 / RFC 7845): faqat birinchi oqim (serial); paket
/// 255 baytlik bo'laklar orqali sahifadan sahifaga davom etadi; 1-paket —
/// `OpusHead`, 2-paket — `OpusTags`, qolgani — ovoz.
class _OggReader {
  _OggReader(this.b);

  final Uint8List b;

  OpusTrack read() {
    final v = ByteData.sublistView(b);
    int? serial;
    final packets = <Uint8List>[];
    final partial = BytesBuilder(copy: true);
    var continuing = false;
    var index = 0; // shu oqimdagi paket tartibi
    var lastGranule = -1;
    ({int channels, int preSkip})? head;
    var i = 0;
    while (i < b.length) {
      if (b.length - i < 27) throw const VoiceFormatException('truncated_page');
      if (b[i] != 0x4F || b[i + 1] != 0x67 || b[i + 2] != 0x67 || b[i + 3] != 0x53) {
        throw const VoiceFormatException('bad_page');
      }
      if (b[i + 4] != 0) throw const VoiceFormatException('ogg_version');
      final type = b[i + 5];
      final granule = v.getInt64(i + 6, Endian.little);
      final pageSerial = v.getUint32(i + 14, Endian.little);
      final segments = b[i + 26];
      final tableStart = i + 27;
      if (tableStart + segments > b.length) throw const VoiceFormatException('truncated_page');
      var dataLen = 0;
      for (var k = 0; k < segments; k++) {
        dataLen += b[tableStart + k];
      }
      var p = tableStart + segments;
      final pageEnd = p + dataLen;
      if (pageEnd > b.length) throw const VoiceFormatException('truncated_page');
      serial ??= pageSerial;
      if (pageSerial == serial) {
        final isContinuation = type & 1 != 0;
        if (continuing != isContinuation) throw const VoiceFormatException('bad_continuation');
        var finished = false;
        for (var k = 0; k < segments; k++) {
          final len = b[tableStart + k];
          partial.add(Uint8List.sublistView(b, p, p + len));
          p += len;
          if (partial.length > OpusCafLimits.maxPacketBytes * 64) throw const VoiceFormatException('packet_too_big');
          if (len < 255) {
            final packet = partial.takeBytes();
            finished = true;
            switch (index++) {
              case 0:
                head = _opusHead(packet);
              case 1:
                if (packet.length < 8 || String.fromCharCodes(packet, 0, 8) != 'OpusTags') {
                  throw const VoiceFormatException('opus_tags');
                }
              default:
                if (packet.isNotEmpty) packets.add(packet);
                if (packets.length > OpusCafLimits.maxPackets) throw const VoiceFormatException('too_many_packets');
            }
          }
        }
        continuing = segments > 0 && b[tableStart + segments - 1] == 255;
        if (finished && granule >= 0) lastGranule = granule;
      }
      i = pageEnd;
    }
    final h = head;
    if (h == null) throw const VoiceFormatException('no_opus_head');
    if (packets.isEmpty) throw const VoiceFormatException('no_packets');
    // Oxirgi granula — hamma namunalar (pre-skip bilan) minus oxiridagi bo'shlar.
    var total = 0;
    for (final packet in packets) {
      total += opusPacketSamples(packet);
    }
    final remainder = lastGranule >= 0 && lastGranule <= total ? total - lastGranule : 0;
    return _trimmed(h.channels, h.preSkip, packets, remainder);
  }
}
