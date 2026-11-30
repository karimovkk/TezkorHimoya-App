import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Muharrir nimadan boshlanishi mumkin bo'lgan bitta variant
/// (`GET /lawyers/me/document-requests/{id}/editor/sources` — `options[]`).
///
/// Web: `normEditorSource` (`law/lib/services/backend.ts`): `available`
/// berilmagan bo'lsa — mavjud (backend faqat o'chirish uchun yozadi);
/// izoh — `note ?? reason ?? description`.
class EditorSource {
  const EditorSource({
    required this.sourceType,
    required this.attachmentId,
    required this.title,
    required this.available,
    required this.note,
  });

  /// `template`, `blank`, `ai_draft`, `attachment`.
  final String sourceType;

  /// Mijoz fayli (`attachment`) uchun.
  final String attachmentId;
  final String title;
  final bool available;
  final String note;

  /// Variant kaliti (bir xil tur — turli fayllar).
  String get key => '$sourceType:$attachmentId';

  factory EditorSource.fromJson(Map<String, dynamic> d) => EditorSource(
    sourceType: str(d['source_type']).trim(),
    attachmentId: str(d['attachment_id']).trim(),
    title: str(d['title']).trim(),
    available: d['available'] == null || d['available'] == true,
    note: str(d['note'] ?? d['reason'] ?? d['description']).trim(),
  );
}

/// Muharrir manbalari: joriy manba va variantlar.
class EditorSources {
  const EditorSources({required this.recordId, required this.currentSource, required this.options});

  final String recordId;

  /// Hozirgi manba turi ('' — noma'lum).
  final String currentSource;
  final List<EditorSource> options;

  /// Ko'rsatiladiganlari — faqat mavjudlari (egasi qoidasi: bajarib
  /// bo'lmaydigan amal ko'rsatilmaydi, web ham shunday).
  List<EditorSource> get available => options.where((o) => o.available && o.sourceType.isNotEmpty).toList();

  /// `options ?? items ?? sources`; [fallbackCurrent] — javobda joriy manba
  /// bo'lmasa (tanlangandan keyin — tanlangani).
  factory EditorSources.fromJson(Object? raw, {required String recordId, String fallbackCurrent = ''}) {
    final d = dict(raw);
    final rid = str(d['record_id']).trim();
    final current = str(d['current_source']).trim();
    return EditorSources(
      recordId: rid.isNotEmpty ? rid : recordId,
      currentSource: current.isNotEmpty ? current : fallbackCurrent,
      options: mapList(listFrom(d, const ['options', 'items', 'sources']), EditorSource.fromJson),
    );
  }
}
