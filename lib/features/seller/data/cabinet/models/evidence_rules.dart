import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Dalil fayl qoidalari (`config.evidence`, web `evidenceRulesOf`).
class EvidenceRules {
  const EvidenceRules({
    required this.required,
    required this.minFiles,
    required this.maxFiles,
    required this.maxBytes,
    required this.mimeTypes,
    required this.extensions,
  });

  final bool required;
  final int minFiles;

  /// 0 — cheklanmagan.
  final int maxFiles;

  /// 0 — cheklanmagan.
  final int maxBytes;

  /// Kichik harflarda.
  final List<String> mimeTypes;

  /// Kichik harflarda, nuqtasiz (`pdf`).
  final List<String> extensions;

  factory EvidenceRules.fromJson(Object? raw) {
    final d = dict(raw);
    return EvidenceRules(
      required: d['required'] == true,
      minFiles: intOf(d['min_files']),
      maxFiles: intOf(d['max_files']),
      maxBytes: intOf(d['max_file_size_bytes']),
      mimeTypes: strList(d['allowed_mime_types']).map((m) => m.toLowerCase()).toList(),
      extensions: strList(d['allowed_extensions'])
          .map((x) => x.toLowerCase().replaceFirst(RegExp(r'^\.'), ''))
          .toList(),
    );
  }

  /// Tanlanadigan kengaytmalar (fayl tanlash oynasi uchun).
  List<String> get pickExtensions => extensions;

  /// Fayl qoidaga mos kelmasa: `type` yoki `size`, mos bo'lsa null.
  /// Qurilmada MIME turi noma'lum, shuning uchun kengaytma tekshiriladi.
  String? issueOf(UploadFile f) {
    if (extensions.isNotEmpty && !extensions.contains(f.extension)) return 'type';
    if (maxBytes > 0 && f.size > maxBytes) return 'size';
    return null;
  }
}
