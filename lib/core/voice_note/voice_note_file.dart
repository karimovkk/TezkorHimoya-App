import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:path_provider/path_provider.dart';

/// Yozib bo'lingan, hali yuborilmagan ovozli xabar: vaqtinchalik papkada
/// (`voice_notes/voice-<vaqt>.m4a`), yuborilgach o'chiriladi.
@immutable
class VoiceNoteFile {
  const VoiceNoteFile({
    required this.path,
    required this.name,
    required this.size,
    required this.duration,
    this.levels = const [],
  });

  final String path;

  /// Yuboriladigan nom — `voice-<ms>.m4a` (web bilan bir xil).
  final String name;

  /// Bayt.
  final int size;
  final Duration duration;

  /// To'lqin ustunlari 0..1 ([VoiceLevels.bars] ta) — pufakchada ko'rsatish uchun.
  final List<double> levels;
}

/// Ovozli xabarlar papkasi: `<vaqtinchalik>/voice_notes`. Testlarda almashtiriladi.
typedef VoiceNoteDir = Future<Directory> Function();

Future<Directory> defaultVoiceNoteDir() async {
  final root = await getTemporaryDirectory();
  final dir = Directory('${root.path}${Platform.pathSeparator}voice_notes');
  if (!dir.existsSync()) await dir.create(recursive: true);
  return dir;
}

/// Yuborilgan yoki tashlangan ovozli xabar fayli o'chiriladi — faqat
/// `voice_notes` papkasidagisi (boshqa joydagi faylga tegilmaydi).
Future<void> deleteVoiceNoteFile(String path) async {
  try {
    final f = File(path);
    if (!f.existsSync() || !f.parent.path.endsWith('${Platform.pathSeparator}voice_notes')) return;
    // Kichik fayl — darhol (keyingi qadam faylni qayta ishlatmasin).
    f.deleteSync();
  } catch (_) {
    // Vaqtinchalik papkani tizim o'zi ham tozalaydi.
  }
}

/// Bir kundan eski (yuborilmay qolgan) ovozli xabarlar o'chiriladi.
Future<void> sweepVoiceNotes(Directory dir, {DateTime? now}) async {
  final limit = (now ?? DateTime.now()).subtract(const Duration(days: 1));
  try {
    for (final e in dir.listSync()) {
      if (e is File && e.statSync().modified.isBefore(limit)) e.deleteSync();
    }
  } catch (_) {}
}

/// To'lqin qiymatlari: yozuvdagi o'lchovlar ustunlarga jamlanadi; serverdan
/// kelgan xabarda (o'lchov yo'q) — xabar id'sidan barqaror "konvert" (har
/// ochilishda bir xil ko'rinadi, web `envelope(seed)` kabi).
abstract final class VoiceLevels {
  /// Pufakchadagi ustunlar soni.
  static const bars = 36;

  /// [samples] → [count] ta ustun (har biri o'z bo'lagining eng balandi).
  static List<double> bucket(List<double> samples, {int count = bars}) {
    if (samples.isEmpty) return const [];
    final out = <double>[];
    for (var i = 0; i < count; i++) {
      final from = (i * samples.length / count).floor();
      final to = math.max(from + 1, ((i + 1) * samples.length / count).floor());
      var peak = 0.0;
      for (var j = from; j < to && j < samples.length; j++) {
        peak = math.max(peak, samples[j]);
      }
      out.add(peak.clamp(0, 1).toDouble());
    }
    return out;
  }

  /// [seed] dan barqaror to'lqin (0,18..1).
  static List<double> envelope(String seed, {int count = bars}) {
    var h = 0x811C9DC5;
    for (final c in seed.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    final out = <double>[];
    var smooth = 0.5;
    for (var i = 0; i < count; i++) {
      h = (h * 1103515245 + 12345) & 0x7FFFFFFF;
      final r = (h % 1000) / 1000.0;
      smooth = smooth * 0.45 + r * 0.55;
      // Boshi va oxiri biroz pastroq — gapning tabiiy shakli.
      final edge = math.sin(math.pi * (i + 0.5) / count);
      out.add((0.18 + 0.82 * smooth * (0.55 + 0.45 * edge)).clamp(0.18, 1).toDouble());
    }
    return out;
  }
}

/// `m:ss` (soatdan oshsa `h:mm:ss`).
String formatVoiceDuration(Duration d) {
  final total = d.isNegative ? 0 : (d.inMilliseconds / 1000).floor();
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
