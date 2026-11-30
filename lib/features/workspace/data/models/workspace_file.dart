import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart' show DocScanState;
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';

/// Fayl turi — belgi va ochish usuli uchun.
enum WorkspaceFileKind { pdf, word, sheet, image, audio, video, other }

/// Ish fayli: `GET /workspace/tree` dagi `files[]` elementi yoki yuklash
/// (`POST /workspace/files/upload`) javobi.
///
/// Web: `normFile` (`law/lib/services/backend.ts`). Antivirus holati
/// (`scan.scan_status` / `scan.status`) — [scan]. Matnga o'girish (MOBILE STT
/// 2026-11-23 §4.4): [transcribable] va [transcript].
@immutable
class WorkspaceFile {
  const WorkspaceFile({
    required this.id,
    required this.fileName,
    this.folderId = '',
    this.caseId = '',
    this.fileUrl = '',
    this.downloadUrl = '',
    this.thumbnailUrl = '',
    this.mimeType = '',
    this.size = 0,
    this.extension = '',
    this.starred = false,
    this.status = 'active',
    this.createdAt,
    this.scan = DocScanState.none,
    this.transcribable = false,
    this.transcript,
  });

  final String id;
  final String fileName;

  /// Papka ('' — eng yuqori daraja).
  final String folderId;
  final String caseId;
  final String fileUrl;

  /// To'liq backend havolasi (Bearer yoki imzo bilan ochiladi).
  final String downloadUrl;

  /// Rasm/PDF kichik nusxasi (`thumbnail_url`, Bearer bilan; MD 2026-11-26 §15). '' — yo'q.
  final String thumbnailUrl;
  final String mimeType;

  /// Bayt.
  final int size;

  /// Kengaytma: kichik harflarda, nuqtasiz ('' — yo'q). Backend bermasa —
  /// fayl nomidan.
  final String extension;
  final bool starred;
  final String status;
  final DateTime? createdAt;
  final DocScanState scan;

  /// Matnga o'girsa bo'ladi (audio yoki video). Backend bermasa (eski javob) —
  /// kengaytma bo'yicha ([sttExtensions]); server baribir o'zi tekshiradi (415).
  final bool transcribable;

  /// Matn holati (null — hali so'ralmagan).
  final WsTranscript? transcript;

  /// Matnga o'giriladigan turlar (backend: audio va video, `.oga` ham).
  static const sttExtensions = {
    'mp3', 'm4a', 'ogg', 'oga', 'opus', 'wav', 'webm', 'mp4', 'mov', 'aac', 'amr', '3gp', 'flac', //
  };

  factory WorkspaceFile.fromJson(Map<String, dynamic> j) {
    final name = str(pick(j, const ['file_name', 'filename', 'name'])).trim();
    final scan = dict(j['scan']);
    var ext = str(j['extension']).trim().toLowerCase().replaceFirst(RegExp(r'^\.+'), '');
    if (ext.isEmpty) ext = extensionOf(name);
    final id = str(j['id']).trim();
    return WorkspaceFile(
      id: id,
      fileName: name,
      folderId: str(j['folder_id']).trim(),
      caseId: str(j['case_id']).trim(),
      fileUrl: str(j['file_url']).trim(),
      downloadUrl: str(j['download_url']).trim(),
      thumbnailUrl: str(j['thumbnail_url']).trim(),
      mimeType: str(pick(j, const ['mime_type', 'content_type'])).trim().toLowerCase(),
      size: intOf(pick(j, const ['size', 'file_size'])),
      extension: ext,
      starred: boolOf(j['starred']),
      status: str(j['status'], 'active').trim().toLowerCase(),
      createdAt: dateOf(pick(j, const ['created_at', 'uploaded_at', 'updated_at'])),
      scan: DocScanState.parse(pick(scan, const ['scan_status', 'status']) ?? j['scan_status']),
      transcribable: j.containsKey('transcribable') ? boolOf(j['transcribable']) : sttExtensions.contains(ext),
      transcript: WsTranscript.maybe(j['transcript'], fileId: id),
    );
  }

  /// Fayl nomidagi kengaytma (kichik harflarda, nuqtasiz).
  static String extensionOf(String name) {
    final n = name.trim().toLowerCase();
    final slash = n.lastIndexOf(RegExp(r'[\\/]'));
    final dot = n.lastIndexOf('.');
    if (dot <= slash + 1 || dot == n.length - 1) return '';
    final ext = n.substring(dot + 1);
    return RegExp(r'^[a-z0-9]{1,8}$').hasMatch(ext) ? ext : '';
  }

  WorkspaceFileKind get kind {
    final e = extension;
    if (e == 'pdf' || mimeType == 'application/pdf') return WorkspaceFileKind.pdf;
    if (const {'doc', 'docx', 'rtf', 'odt', 'txt'}.contains(e)) return WorkspaceFileKind.word;
    if (const {'xls', 'xlsx', 'csv', 'ods'}.contains(e)) return WorkspaceFileKind.sheet;
    if (const {'png', 'jpg', 'jpeg', 'gif', 'webp', 'heic', 'heif'}.contains(e) || mimeType.startsWith('image/')) {
      return WorkspaceFileKind.image;
    }
    // Ovoz turi aniq bo'lsa (`audio/webm`, `audio/3gpp`) — kengaytmadan ustun.
    if (mimeType.startsWith('audio/')) return WorkspaceFileKind.audio;
    if (const {'mp4', 'mov', 'm4v', 'webm', '3gp', 'avi', 'mkv'}.contains(e) || mimeType.startsWith('video/')) {
      return WorkspaceFileKind.video;
    }
    if (sttExtensions.contains(e)) return WorkspaceFileKind.audio;
    return WorkspaceFileKind.other;
  }

  /// Ekrandagi tur yozuvi: "PDF", "DOCX" ('' — kengaytma yo'q).
  String get typeLabel => extension.toUpperCase();

  WorkspaceFile copyWith({String? fileName, String? folderId, bool? starred}) => WorkspaceFile(
    id: id,
    fileName: fileName ?? this.fileName,
    folderId: folderId ?? this.folderId,
    caseId: caseId,
    fileUrl: fileUrl,
    downloadUrl: downloadUrl,
    mimeType: mimeType,
    size: size,
    extension: fileName == null ? extension : (extensionOf(fileName).isEmpty ? extension : extensionOf(fileName)),
    starred: starred ?? this.starred,
    status: status,
    createdAt: createdAt,
    scan: scan,
    transcribable: transcribable,
    transcript: transcript,
  );
}
