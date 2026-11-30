import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// 1–2 yulduzli baho bilan backend ochgan sifat shikoyati
/// (`POST .../rating` javobidagi `quality_complaint`).
///
/// Web: `normQualityComplaint` (`lib/services/backend.ts`).
class QualityComplaint {
  const QualityComplaint({
    required this.id,
    required this.workId,
    required this.type,
    required this.status,
    required this.statusLabel,
    required this.detailUrl,
  });

  final String id;
  final String workId;
  final String type;
  final String status;
  final String statusLabel;
  final String detailUrl;

  /// `id` ham, `work_id` ham bo'lmasa null (shikoyat ochilmagan).
  static QualityComplaint? fromJson(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final id = str(d['id']).trim();
    final workId = str(d['work_id']).trim();
    if (id.isEmpty && workId.isEmpty) return null;
    return QualityComplaint(
      id: id,
      workId: workId,
      type: strOrNull(d['type']) ?? 'quality_complaint',
      status: strOrNull(d['status']) ?? 'new',
      statusLabel: str(d['status_label']).trim(),
      detailUrl: str(d['detail_url']).trim(),
    );
  }
}
