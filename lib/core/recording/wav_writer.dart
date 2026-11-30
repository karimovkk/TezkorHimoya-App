import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// Yozishdagi xato turi.
enum WavWriteFailure {
  /// Telefon xotirasi to'ldi (ENOSPC / kvota).
  diskFull,

  /// Boshqa fayl xatosi.
  io,
}

class WavWriteException implements Exception {
  const WavWriteException(this.kind);

  final WavWriteFailure kind;

  @override
  String toString() => 'WavWriteException(${kind.name})';
}

/// Ovozni faylga yozuvchi (yozuvchi xizmat shu orqali; testlarda soxtasi —
/// masalan, xotira to'lishi).
abstract interface class PcmSink {
  /// Navbatga qo'yadi; xato tashlamaydi ([error]).
  void add(Int16List pcm);

  /// Birinchi yozish xatosi (null — xato yo'q).
  WavWriteException? get error;

  /// Yopadi; yozilgan ovoz baytlarini qaytaradi.
  Future<int> close();
}

/// WAV (PCM16) faylini asta-sekin yozadi: kanonik 44 baytli sarlavha, keyin
/// ovoz. Yozuvlar bitta navbatda (ketma-ket, `RandomAccessFile`).
///
/// Sarlavhadagi o'lchamlar har [RecordingFormat.headerSyncEvery] ovozda
/// yangilanadi — ilova to'satdan yopilsa ham fayl o'qiladi (ko'pi bilan
/// shuncha yo'qoladi; qolganini [repair] tiklaydi). [close] oxirgi marta
/// yangilaydi.
///
/// [add] xato tashlamaydi: birinchi xato [error] da saqlanadi (yozuvchi uni
/// har qadamda tekshiradi), keyingi qo'shishlar yozilmaydi. Fayl yo'li va
/// mazmuni hech qayerga log qilinmaydi.
class WavWriter implements PcmSink {
  WavWriter._(this.file, this._raf, this.sampleRate);

  final File file;
  final RandomAccessFile _raf;
  final int sampleRate;

  Future<void> _chain = Future<void>.value();
  int _queued = 0;
  int _written = 0;
  int _patchedAt = 0;
  WavWriteException? _error;
  Future<int>? _closing;

  /// Sarlavha shuncha yangi ovozdan keyin yangilanadi.
  static final syncBytes = RecordingFormat.headerSyncEvery.inSeconds * RecordingFormat.bytesPerSecond;

  /// Navbatga qo'yilgan ovoz baytlari.
  int get queuedBytes => _queued;

  /// Faylga yozilgan ovoz baytlari.
  int get writtenBytes => _written;

  @override
  WavWriteException? get error => _error;

  /// Hamma navbatdagi yozuvlar tugaguncha (xato bo'lsa ham tugaydi).
  Future<void> get idle => _chain;

  static Future<WavWriter> create(File file, {int sampleRate = RecordingFormat.sampleRate}) async {
    try {
      final raf = await file.open(mode: FileMode.write);
      try {
        await raf.writeFrom(header(0, sampleRate: sampleRate));
        await raf.flush();
      } catch (_) {
        await raf.close();
        rethrow;
      }
      return WavWriter._(file, raf, sampleRate);
    } on FileSystemException catch (e) {
      throw WavWriteException(failureOf(e));
    }
  }

  /// [pcm] ni navbatga qo'yadi.
  @override
  void add(Int16List pcm) {
    if (_closing != null || _error != null || pcm.isEmpty) return;
    final bytes = _bytesOf(pcm);
    _queued += bytes.length;
    _chain = _chain.then((_) => _write(bytes));
  }

  Future<void> _write(Uint8List bytes) async {
    if (_error != null) return;
    try {
      await _raf.writeFrom(bytes);
      _written += bytes.length;
      if (_written - _patchedAt >= syncBytes) await _patch();
    } on FileSystemException catch (e) {
      _error = WavWriteException(failureOf(e));
    } catch (_) {
      _error = const WavWriteException(WavWriteFailure.io);
    }
  }

  Future<void> _patch() async {
    await _raf.setPosition(4);
    await _raf.writeFrom(_u32(36 + _written));
    await _raf.setPosition(40);
    await _raf.writeFrom(_u32(_written));
    await _raf.setPosition(RecordingFormat.headerBytes + _written);
    await _raf.flush();
    _patchedAt = _written;
  }

  /// Navbat tugagach sarlavhani oxirgi marta yangilaydi va faylni yopadi.
  /// Yozilgan ovoz baytlarini qaytaradi (xato bo'lgan bo'lsa ham — shu
  /// paytgacha yozilgani). Takroriy chaqiruv — o'sha natija.
  @override
  Future<int> close() => _closing ??= _close();

  Future<int> _close() async {
    await _chain;
    try {
      await _patch();
    } catch (_) {
      // Sarlavha eski qoladi — ro'yxat uni [repair] bilan tuzatadi.
    }
    try {
      await _raf.close();
    } catch (_) {}
    return _written;
  }

  /// ENOSPC (28), EDQUOT (Darwin 69, Linux 122) yoki matnda "No space" — xotira to'ldi.
  static WavWriteFailure failureOf(FileSystemException e) {
    final code = e.osError?.errorCode;
    final text = '${e.osError?.message ?? ''} ${e.message}'.toLowerCase();
    if (code == 28 || code == 69 || code == 122 || text.contains('no space') || text.contains('quota')) {
      return WavWriteFailure.diskFull;
    }
    return WavWriteFailure.io;
  }

  /// Kanonik 44 baytli WAV sarlavhasi.
  static Uint8List header(
    int dataBytes, {
    int sampleRate = RecordingFormat.sampleRate,
    int channels = RecordingFormat.channels,
    int bits = RecordingFormat.bitsPerSample,
  }) {
    final b = ByteData(RecordingFormat.headerBytes);
    void tag(int at, String s) {
      for (var i = 0; i < 4; i++) {
        b.setUint8(at + i, s.codeUnitAt(i));
      }
    }

    final block = channels * bits ~/ 8;
    tag(0, 'RIFF');
    b.setUint32(4, 36 + dataBytes, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little);
    b.setUint16(22, channels, Endian.little);
    b.setUint32(24, sampleRate, Endian.little);
    b.setUint32(28, sampleRate * block, Endian.little);
    b.setUint16(32, block, Endian.little);
    b.setUint16(34, bits, Endian.little);
    tag(36, 'data');
    b.setUint32(40, dataBytes, Endian.little);
    return b.buffer.asUint8List();
  }

  /// To'satdan yopilgan (yoki sarlavhasi eski) faylni tuzatadi: ovoz baytlari
  /// = (uzunlik − 44), juft songa yaxlitlanadi (oxirgi toq bayt kesiladi),
  /// sarlavha yangilanadi. Sarlavha bizniki bo'lmasa (yoki fayl yo'q) — null.
  static Future<int?> repair(File file) async {
    RandomAccessFile? raf;
    try {
      if (!await file.exists()) return null;
      // `append` — o'qish va yozish, kesmasdan (joy `setPosition` bilan).
      raf = await file.open(mode: FileMode.append);
      final length = await raf.length();
      if (length < RecordingFormat.headerBytes) return null;
      await raf.setPosition(0);
      final head = await raf.read(RecordingFormat.headerBytes);
      if (!isValidHeader(head)) return null;
      final data = (length - RecordingFormat.headerBytes) & ~1;
      if (RecordingFormat.headerBytes + data != length) await raf.truncate(RecordingFormat.headerBytes + data);
      await raf.setPosition(4);
      await raf.writeFrom(_u32(36 + data));
      await raf.setPosition(40);
      await raf.writeFrom(_u32(data));
      await raf.flush();
      return data;
    } catch (_) {
      return null;
    } finally {
      try {
        await raf?.close();
      } catch (_) {}
    }
  }

  /// Sarlavha shu yozuvchining formatidami (RIFF/WAVE, PCM, 16 bit, `data`).
  static bool isValidHeader(List<int> head) {
    if (head.length < RecordingFormat.headerBytes) return false;
    bool tag(int at, String s) {
      for (var i = 0; i < 4; i++) {
        if (head[at + i] != s.codeUnitAt(i)) return false;
      }
      return true;
    }

    final b = ByteData.sublistView(Uint8List.fromList(head.sublist(0, RecordingFormat.headerBytes)));
    final channels = b.getUint16(22, Endian.little);
    return tag(0, 'RIFF') &&
        tag(8, 'WAVE') &&
        tag(12, 'fmt ') &&
        b.getUint16(20, Endian.little) == 1 &&
        channels >= 1 &&
        channels <= 2 &&
        b.getUint32(24, Endian.little) > 0 &&
        b.getUint16(34, Endian.little) == 16 &&
        tag(36, 'data');
  }

  static Uint8List _u32(int v) => (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();

  static Uint8List _bytesOf(Int16List pcm) {
    if (Endian.host == Endian.little) {
      return pcm.buffer.asUint8List(pcm.offsetInBytes, pcm.lengthInBytes);
    }
    final b = ByteData(pcm.length * 2);
    for (var i = 0; i < pcm.length; i++) {
      b.setInt16(i * 2, pcm[i], Endian.little);
    }
    return b.buffer.asUint8List();
  }
}
