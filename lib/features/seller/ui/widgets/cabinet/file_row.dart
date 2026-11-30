import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Formadagi dalil fayl qatori: yuklanmoqda / xato / tayyor.
class FileRow {
  const FileRow({
    required this.key,
    required this.name,
    this.file,
    this.uploading = false,
    this.progress = 0,
    this.error = '',
    this.evidence,
  });

  /// Mavjud (avval yuklangan) dalil.
  factory FileRow.done(int key, EvidenceFile e) => FileRow(key: key, name: e.fileName, evidence: e, progress: 1);

  final int key;
  final String name;

  /// Qayta urinish uchun (mavjud dalilda null).
  final UploadFile? file;
  final bool uploading;
  final double progress;

  /// Xato matni ('' — xato yo'q).
  final String error;
  final EvidenceFile? evidence;

  bool get done => evidence != null && !uploading && error.isEmpty;
  bool get failed => error.isNotEmpty;

  FileRow copyWith({bool? uploading, double? progress, String? error, EvidenceFile? evidence, String? name}) => FileRow(
    key: key,
    name: name ?? this.name,
    file: file,
    uploading: uploading ?? this.uploading,
    progress: progress ?? this.progress,
    error: error ?? this.error,
    evidence: evidence ?? this.evidence,
  );
}
