import 'package:tezkor_himoya_app/core/config/env.dart';

final _unsafe = RegExp(r'[\\\s]|%2e|%2f|%5c|%00', caseSensitive: false);

/// So'rov faylining havolasi (`download_url`, `file_url`, imzolangan
/// havolaning `relative_url`) → Bearer bilan yuklanadigan backend yo'li.
///
/// Token faqat o'z backendimizga ketadi: nisbiy `/…` yo'l yoki aynan
/// [apiBase] ning sxemasi, domeni va porti bilan bir xil havola qabul
/// qilinadi; `..`, `//`, teskari chiziq, bo'shliq va kodlangan o'tish
/// (`%2e`, `%2f`, `%5c`) — rad etiladi (null). Web proksi oldi qo'shimchasi
/// `/api/backend` olib tashlanadi. Havola hech qachon brauzerda ochilmaydi.
String? docRequestFilePath(String url, {String apiBase = Env.apiBase}) {
  final s = url.trim();
  if (s.isEmpty) return null;
  String path;
  if (s.startsWith('/')) {
    if (s.startsWith('//')) return null;
    path = s;
  } else {
    final u = Uri.tryParse(s);
    final base = Uri.tryParse(apiBase);
    if (u == null || base == null || !u.hasScheme) return null;
    final sameOrigin =
        u.scheme.toLowerCase() == base.scheme.toLowerCase() &&
        u.host.toLowerCase() == base.host.toLowerCase() &&
        u.port == base.port &&
        u.userInfo.isEmpty;
    if (!sameOrigin) return null;
    // Uri yo'lni o'zi soddalashtirmasin: asl matndan olinadi.
    final at = s.indexOf('/', s.indexOf('://') + 3);
    if (at < 0) return null;
    path = s.substring(at);
  }
  path = path.split('#').first;
  final bare = path.split('?').first;
  if (bare.isEmpty || bare.startsWith('//') || bare.contains('..') || bare.contains('//') || _unsafe.hasMatch(bare)) {
    return null;
  }
  final out = path.replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
  return out.length > 1 ? out : null;
}

final _fileIdInPath = RegExp(r'/workspace/files/([A-Za-z0-9_-]+)(?:/|$|\?)');

/// Havoladagi ish fayli id si (`/workspace/files/{id}/…`; `storage` — id emas). Bo'lmasa ''.
String docRequestFileIdOf(String url) {
  final m = _fileIdInPath.firstMatch(url);
  final id = m?.group(1) ?? '';
  return id == 'storage' ? '' : id;
}
