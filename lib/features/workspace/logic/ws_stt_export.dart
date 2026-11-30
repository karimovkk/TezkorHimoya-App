import 'dart:convert';

import 'package:tezkor_himoya_app/core/network/api_client.dart' show DownloadedFile;
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart' show formatVoiceDuration;

import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';

/// Matnni `.txt` fayl qilib telefonda yasaydi (MOBILE STT §6 "Export as .txt
/// … generated on the device"): sarlavha (fayl nomi), "Avtomatik tayyorlangan
/// matn" qatori (til va davomiylik bilan), to'liq matn; bo'laklar bo'lsa —
/// oxirida vaqt belgilari bilan (`[0:42] …`). Tarmoq yo'q, matn log qilinmaydi.
abstract final class WsSttExport {
  /// Fayl mazmuni ([title] — fayl nomi, [machine] — "Avtomatik tayyorlangan
  /// matn", [lang] — til nomi ('' — yo'q), [timesLabel] — "Vaqt bo'yicha").
  static String text(
    WsTranscript t, {
    required String title,
    required String machine,
    String lang = '',
    required String timesLabel,
  }) {
    final out = StringBuffer();
    if (title.trim().isNotEmpty) out.writeln(title.trim());
    final duration = t.duration;
    out.writeln([machine, if (lang.isNotEmpty) lang, if (duration != null) formatVoiceDuration(duration)].join(' · '));
    out.writeln();
    out.writeln(t.fullText);
    if (t.segments.isNotEmpty) {
      out
        ..writeln()
        ..writeln(timesLabel);
      for (final s in t.segments) {
        out.writeln('[${formatVoiceDuration(Duration(milliseconds: (s.start * 1000).round()))}] ${s.text}');
      }
    }
    return out.toString();
  }

  /// Ulashiladigan fayl: UTF-8 `.txt` ([name] — kengaytmasiz nom).
  static DownloadedFile file(String content, {required String name}) {
    final base = name.trim().isEmpty ? 'text' : name.trim();
    return DownloadedFile(bytes: utf8.encode(content), fileName: '$base.txt', contentType: 'text/plain');
  }

  /// Ro'yxatda ko'rsatish uchun bo'laklar: bo'sh qatorlar bo'yicha xatboshilar,
  /// [max] belgidan uzuni — gap oxiridan (bo'lmasa bo'shliqdan) bo'linadi.
  /// Uzun yozuv (bir xatboshi, o'n minglab belgi) ham dangasa ro'yxatda
  /// bo'lak-bo'lak chiziladi; nusxa va ulashishda asl matn ishlatiladi.
  static List<String> paragraphs(String text, {int max = 1200}) {
    final out = <String>[];
    final sentence = RegExp(r'[.!?…]["»”)]*\s');
    for (final raw in text.split(RegExp(r'\n\s*\n'))) {
      var p = raw.trim();
      while (p.length > max) {
        var cut = -1;
        for (final m in sentence.allMatches(p.substring(0, max))) {
          cut = m.end;
        }
        if (cut < max ~/ 3) {
          final space = p.lastIndexOf(' ', max);
          cut = space > max ~/ 3 ? space + 1 : max;
        }
        out.add(p.substring(0, cut).trim());
        p = p.substring(cut).trim();
      }
      if (p.isNotEmpty) out.add(p);
    }
    return out;
  }

  /// Asl fayl nomidan kengaytmasiz bo'lak: "qo'ng'iroq.m4a" → "qo'ng'iroq".
  static String baseName(String fileName) {
    final n = fileName.trim();
    final dot = n.lastIndexOf('.');
    return dot > 0 ? n.substring(0, dot).trim() : n;
  }
}
