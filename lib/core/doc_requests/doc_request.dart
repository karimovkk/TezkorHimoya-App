import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hujjat so'rovining holati (backend: `requested` | `fulfilled`; bo'sh —
/// `requested`). Boshqa qiymat — [other] (asli [DocRequest.rawStatus] da).
enum DocRequestStatus { requested, fulfilled, other }

/// Yuklangan faylning xavfsizlik (antivirus) tekshiruvi.
enum DocScanState {
  /// Ma'lumot yo'q — fayl ochiladi.
  none,

  /// Tekshirilmoqda — "Ko'rish" vaqtincha nofaol.
  pending,

  /// Toza.
  clean,

  /// Tekshiruvdan o'tmadi — ochilmaydi.
  blocked;

  static DocScanState parse(Object? v) {
    final s = str(v).trim().toLowerCase();
    if (s.isEmpty) return DocScanState.none;
    if (const {'pending', 'queued', 'scanning', 'in_progress', 'processing'}.contains(s)) return DocScanState.pending;
    if (const {'infected', 'blocked', 'malicious', 'quarantined', 'rejected'}.contains(s)) return DocScanState.blocked;
    if (const {'clean', 'passed', 'ok', 'safe', 'skipped'}.contains(s)) return DocScanState.clean;
    return DocScanState.none;
  }
}

/// So'rovga yuklangan fayl (`file` obyekti; web `normDocReq`).
@immutable
class DocRequestFile {
  const DocRequestFile({
    this.id = '',
    this.fileUrl = '',
    this.downloadUrl = '',
    this.fileName = '',
    this.mimeType = '',
    this.size = 0,
    this.scan = DocScanState.none,
  });

  /// `id` | `file_id` (imzolangan havola uchun).
  final String id;
  final String fileUrl;

  /// Bearer bilan yuklanadigan havola (`download_url`).
  final String downloadUrl;
  final String fileName;
  final String mimeType;

  /// Bayt (0 — noma'lum).
  final int size;
  final DocScanState scan;

  /// Havola ham, nom ham bo'lmasa — fayl yo'q (null).
  static DocRequestFile? maybe(Object? v) {
    if (v is! Map) return null;
    final j = dict(v);
    final url = str(j['file_url']).trim();
    final download = str(j['download_url']).trim();
    final name = str(pick(j, const ['file_name', 'name', 'filename'])).trim();
    if (url.isEmpty && download.isEmpty && name.isEmpty) return null;
    return DocRequestFile(
      id: str(pick(j, const ['id', 'file_id'])).trim(),
      fileUrl: url,
      downloadUrl: download,
      fileName: name,
      mimeType: str(pick(j, const ['mime_type', 'content_type'])).trim(),
      size: intOf(j['size'], 0).clamp(0, 1 << 40),
      scan: DocScanState.parse(
        dict(j['scan'])['status'] ?? j['scan_status'] ?? (j['scan'] is String ? j['scan'] : null),
      ),
    );
  }
}

/// Advokat mijozdan so'ragan hujjat (`/workspace/document-requests`).
///
/// Maydonlar web shartnomasi (`law/lib/services/backend.ts` `WorkspaceDocRequest`)
/// va ma'nosi o'zgarmaydigan zaxira kalitlari bilan o'qiladi.
@immutable
class DocRequest {
  const DocRequest({
    required this.id,
    required this.title,
    this.status = DocRequestStatus.requested,
    this.rawStatus = '',
    this.message = '',
    this.requestedByName = '',
    this.requestedByUserId = '',
    this.clientUserId = '',
    this.clientName = '',
    this.createdAt,
    this.fulfilledAt,
    this.file,
  });

  final String id;

  /// Hujjat nomi — o'zgartirilmaydi (tayyor nomlar ilova tilida ko'rsatiladi:
  /// `DocRequestPresets.display`).
  final String title;
  final DocRequestStatus status;
  final String rawStatus;

  /// Advokat izohi — o'zgartirilmaydi.
  final String message;
  final String requestedByName;
  final String requestedByUserId;
  final String clientUserId;
  final String clientName;
  final DateTime? createdAt;
  final DateTime? fulfilledAt;
  final DocRequestFile? file;

  /// Mijoz hali yubormagan.
  bool get pending => status == DocRequestStatus.requested;

  /// Hujjat yuborilgan.
  bool get fulfilled => status == DocRequestStatus.fulfilled;

  /// Saralash vaqti: yuborilgani — yuborilgan vaqti, qolgani — so'ralgan vaqti.
  DateTime? get sortAt => fulfilledAt ?? createdAt;

  DocRequest copyWith({
    DocRequestStatus? status,
    String? clientUserId,
    String? clientName,
    DateTime? fulfilledAt,
    DocRequestFile? file,
  }) => DocRequest(
    id: id,
    title: title,
    status: status ?? this.status,
    rawStatus: status == null ? rawStatus : status.name,
    message: message,
    requestedByName: requestedByName,
    requestedByUserId: requestedByUserId,
    clientUserId: clientUserId ?? this.clientUserId,
    clientName: clientName ?? this.clientName,
    createdAt: createdAt,
    fulfilledAt: fulfilledAt ?? this.fulfilledAt,
    file: file ?? this.file,
  );

  factory DocRequest.fromJson(Map<String, dynamic> j) {
    final raw = str(j['status']).trim().toLowerCase();
    final by = dict(j['requested_by']);
    final client = dict(j['client']);
    final file = DocRequestFile.maybe(j['file']);
    final fileJson = dict(j['file']);
    // Birinchi bo'sh bo'lmagan matn (zaxira kalitlari tartibda).
    String first(List<Object?> values) {
      for (final v in values) {
        final s = str(v).trim();
        if (s.isNotEmpty) return s;
      }
      return '';
    }

    return DocRequest(
      id: str(pick(j, const ['id', 'request_id'])).trim(),
      title: str(j['title']).trim(),
      status: switch (raw) {
        '' || 'requested' => DocRequestStatus.requested,
        'fulfilled' => DocRequestStatus.fulfilled,
        _ => DocRequestStatus.other,
      },
      rawStatus: raw,
      message: str(j['message']).trim(),
      requestedByName: first([j['requested_by_name'], by['name'], j['requester_name']]),
      requestedByUserId: first([j['requested_by_user_id'], j['requester_user_id'], by['id']]),
      clientUserId: first([j['client_user_id'], client['id'], j['target_user_id']]),
      clientName: first([j['client_name'], client['name']]),
      createdAt: dateOf(j['created_at']),
      fulfilledAt: dateOf(first([j['fulfilled_at'], fileJson['uploaded_at'], fileJson['created_at']])),
      file: file,
    );
  }

  /// Ro'yxat: yalang'och massiv yoki `items` | `data` | `requests` ichida;
  /// id siz qatorlar tashlanadi.
  static List<DocRequest> listFromBody(Object? body) => mapList(
    listFrom(body, const ['items', 'data', 'requests']),
    DocRequest.fromJson,
  ).where((r) => r.id.isNotEmpty).toList();

  /// Javob bitta so'rov bo'lsa (`{id, …}` yoki `{item|request|data: {…}}`) — o'sha, aks holda null.
  static DocRequest? itemFromBody(Object? body) {
    final j = dict(body);
    for (final m in [j, dict(j['item']), dict(j['request']), dict(j['data'])]) {
      if (str(pick(m, const ['id', 'request_id'])).trim().isEmpty) continue;
      final r = DocRequest.fromJson(m);
      if (r.title.isNotEmpty || m.containsKey('status')) return r;
    }
    return null;
  }
}
