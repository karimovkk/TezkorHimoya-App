import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'secure_file_preview.dart';

/// Xabarga biriktirilgan fayl yoki ovozli xabar (`meta.file_name`,
/// `meta.download_url`, `meta.mime_type`, `meta.size`, `meta.preview`).
/// Fayl faqat ishtirokchilarga va faqat Bearer token bilan beriladi.
/// Web: `normSecureMsgFile` (backend.ts).
class SecureFile {
  const SecureFile({
    required this.fileName,
    required this.mimeType,
    required this.size,
    required this.downloadUrl,
    required this.inlineUrl,
    this.preview,
  });

  /// Hali yuborilayotgan (qurilmadagi) fayl uchun.
  const SecureFile.local({required this.fileName, required this.size})
      : mimeType = '',
        downloadUrl = '',
        inlineUrl = '',
        preview = null;

  final String fileName;
  final String mimeType;
  final int size;
  final String downloadUrl;
  final String inlineUrl;
  final SecureFilePreview? preview;

  static final _imageExt = RegExp(r'\.(png|jpe?g|gif|webp|bmp|avif|heic|heif)$', caseSensitive: false);

  /// Rasm sifatida ko'rsatsa bo'ladimi: MIME `image/*`, MIME bo'lmasa yoki
  /// umumiy (`application/octet-stream`) bo'lsa — kengaytma bo'yicha.
  bool get isImage {
    final mime = mimeType.toLowerCase();
    if (mime.startsWith('image/')) return true;
    if (mime.isNotEmpty && !mime.startsWith('application/octet-stream')) return false;
    return _imageExt.hasMatch(fileName);
  }

  /// `meta` dan fayl. Nomi ham, havolasi ham bo'lmasa — null (oddiy xabar).
  static SecureFile? fromMeta(Map<String, dynamic> meta) {
    final name = str(meta['file_name']);
    final url = str(meta['download_url']);
    if (name.isEmpty && url.isEmpty) return null;
    final mimeType = str(meta['mime_type']);
    final preview = SecureFilePreview.fromMeta(meta, fileName: name, mimeType: mimeType, downloadUrl: url);
    return SecureFile(
      fileName: name,
      mimeType: mimeType,
      size: intOf(meta['size']),
      downloadUrl: preview.downloadUrl,
      inlineUrl: preview.inlineUrl,
      preview: preview,
    );
  }
}
