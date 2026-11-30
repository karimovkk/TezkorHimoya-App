import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// Yozuv matnlari: davomiylik, hajm va ulashiladigan fayl nomi.
abstract final class RecordingText {
  /// `00:07`, `12:34`; bir soatdan oshsa `1:02:03`.
  static String duration(int ms) {
    final total = ms < 0 ? 0 : ms ~/ 1000;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  /// Fayl hajmi: `512 B`, `34 KB`, `2.5 MB` (chatdagi fayllar bilan bir xil
  /// ko'rinish; son va birlik orasida bo'linmaydigan bo'shliq).
  static String size(int bytes) {
    const kb = 1024;
    const gap = '\u00A0';
    if (bytes <= 0) return '0${gap}B';
    if (bytes < kb) return '$bytes${gap}B';
    if (bytes < kb * kb) return '${(bytes / kb).round()}${gap}KB';
    if (bytes < kb * kb * kb) return '${(bytes / (kb * kb)).toStringAsFixed(1)}${gap}MB';
    return '${(bytes / (kb * kb * kb)).toStringAsFixed(1)}${gap}GB';
  }

  /// Ulashishdagi tushunarli nom: `TezkorHimoya-<nom>-<yyyy-MM-dd-HH-mm>.wav`
  /// (web `meetingRecorder.ts` kabi: nom 40 belgigacha; vaqt — mahalliy).
  /// Xavfli belgilarni `FileOpener.safeName` ham tozalaydi.
  static String shareName(MeetingRecording r, {required String fallbackTitle}) {
    var title = r.title.trim().isNotEmpty ? r.title.trim() : fallbackTitle.trim();
    title = title.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '-').replaceAll(RegExp(r'-+'), '-');
    if (title.length > 40) title = title.substring(0, 40);
    title = title.replaceAll(RegExp(r'^-+|-+$'), '');
    final t = r.createdAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp = '${t.year}-${two(t.month)}-${two(t.day)}-${two(t.hour)}-${two(t.minute)}';
    final parts = ['TezkorHimoya', if (title.isNotEmpty) title, stamp];
    return '${parts.join('-')}.${RecordingFormat.extension}';
  }
}
