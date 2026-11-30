import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Chat faylining ko'rish ma'lumoti (`meta.preview`). Havolalar backendning
/// nisbiy yo'llari: faqat Bearer token bilan yuklanadi.
/// Web: `normSecureFilePreview` (backend.ts).
class SecureFilePreview {
  const SecureFilePreview({
    required this.supported,
    required this.kind,
    required this.viewer,
    required this.openMode,
    required this.inlineUrl,
    required this.downloadUrl,
  });

  final bool supported;

  /// `image` | `pdf` | `audio` | `video` | `text` | `office_document` |
  /// `office_spreadsheet` | `office_presentation` | `download_only`.
  final String kind;
  final String viewer;
  final String openMode;
  final String inlineUrl;
  final String downloadUrl;

  factory SecureFilePreview.fromMeta(
    Map<String, dynamic> meta, {
    required String fileName,
    required String mimeType,
    required String downloadUrl,
  }) {
    final p = dict(meta['preview']);
    String s(Object? v) => str(v);
    String firstText(List<String> values) => values.firstWhere((v) => v.isNotEmpty, orElse: () => '');
    final kind = firstText([s(p['kind']), s(meta['preview_kind']), previewKindFrom(mimeType, fileName)]);
    final dl = firstText([s(p['download_url']), downloadUrl]);
    final inline = firstText([
      s(p['inline_url']),
      s(p['url']),
      s(meta['inline_url']),
      s(meta['preview_url']),
      inlineDisposition(dl),
    ]);
    final said = p.containsKey('supported')
        ? p['supported'] != false
        : (meta.containsKey('preview_supported') ? meta['preview_supported'] != false : true);
    return SecureFilePreview(
      supported: said && kind != 'download_only' && inline.isNotEmpty,
      kind: kind,
      viewer: firstText([s(p['viewer']), s(meta['viewer']), kind == 'download_only' ? 'download' : 'browser_inline']),
      openMode: firstText([s(p['open_mode']), s(meta['open_mode']), 'modal_preview']),
      inlineUrl: inline,
      downloadUrl: dl,
    );
  }

  static final _byMime = <(RegExp, String)>[
    (RegExp(r'^image/'), 'image'),
    (RegExp(r'^application/pdf$'), 'pdf'),
    (RegExp(r'^audio/'), 'audio'),
    (RegExp(r'^video/'), 'video'),
    (RegExp(r'^text/'), 'text'),
    (RegExp(r'^application/(json|xml|csv|x-ndjson)'), 'text'),
    (RegExp(r'wordprocessingml|msword'), 'office_document'),
    (RegExp(r'spreadsheetml|ms-excel'), 'office_spreadsheet'),
    (RegExp(r'presentationml|ms-powerpoint'), 'office_presentation'),
  ];

  static final _byExt = <(RegExp, String)>[
    (RegExp(r'\.(png|jpe?g|gif|webp|bmp|avif|heic|heif)$', caseSensitive: false), 'image'),
    (RegExp(r'\.pdf$', caseSensitive: false), 'pdf'),
    (RegExp(r'\.(mp3|wav|ogg|oga|m4a|aac|opus|weba)$', caseSensitive: false), 'audio'),
    (RegExp(r'\.(mp4|webm|mov|m4v|ogv)$', caseSensitive: false), 'video'),
    (RegExp(r'\.(txt|csv|json|xml|log|md)$', caseSensitive: false), 'text'),
    (RegExp(r'\.docx?$', caseSensitive: false), 'office_document'),
    (RegExp(r'\.xlsx?$', caseSensitive: false), 'office_spreadsheet'),
    (RegExp(r'\.pptx?$', caseSensitive: false), 'office_presentation'),
  ];

  /// MIME bo'yicha, bo'lmasa kengaytma bo'yicha tur.
  static String previewKindFrom(String mimeType, String fileName) {
    final m = mimeType.toLowerCase();
    for (final (re, kind) in _byMime) {
      if (re.hasMatch(m)) return kind;
    }
    for (final (re, kind) in _byExt) {
      if (re.hasMatch(fileName)) return kind;
    }
    return 'download_only';
  }

  /// Brauzerda ko'rish varianti: `?disposition=inline` qo'shiladi.
  static String inlineDisposition(String url) {
    if (url.isEmpty) return '';
    if (RegExp(r'[?&]disposition=').hasMatch(url)) return url;
    return '$url${url.contains('?') ? '&' : '?'}disposition=inline';
  }
}
