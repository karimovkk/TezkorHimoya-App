// "Fayllar" (ish fayllari) va "Hujjat shablonlari" ko'rinishlari va testlari
// uchun soxtalar: tarmoqsiz ApiClient (kutilmagan so'rov — 404 va
// [WsFakeApi.unexpected] ga yoziladi; production'ga hech narsa ketmaydi),
// fayl tanlagich va namuna ma'lumotlar.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_picker.dart';

/// Javob funksiyasi: so'rov tanasi (POST/PATCH) va so'rov parametrlari.
typedef WsHandler = Object? Function(Object? body, Map<String, dynamic>? query);

/// Yuklangan multipart.
class WsUpload {
  WsUpload(this.path, this.fields, this.files);

  final String path;
  final Map<String, String> fields;

  /// Maydon nomi → fayl nomi.
  final Map<String, String> files;
}

class WsFakeApi extends ApiClient {
  WsFakeApi([Map<String, WsHandler>? routes]) : routes = {...?routes}, super(tokens: SecureStore());

  /// `"METHOD /path"` (so'rov qismisiz) → javob. Xato tashlashi ham mumkin.
  final Map<String, WsHandler> routes;

  /// Hamma chaqiruvlar: `"METHOD /path"` (yuklash — `"UPLOAD /path"`, yuklab olish — `"DOWNLOAD /path"`).
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final queries = <String, List<Map<String, dynamic>?>>{};
  final uploads = <WsUpload>[];

  /// Javobi yozilmagan so'rovlar (test buni bo'sh deb tekshiradi).
  final unexpected = <String>[];

  /// Yuklash javobi (null — `routes['UPLOAD …']`).
  Future<Object?> Function(WsUpload upload, void Function(double)? onProgress, CancelToken? cancel)? onUpload;

  /// Har so'rovdan oldin kutish (yuklanish holatini ko'rish uchun).
  Duration delay = Duration.zero;

  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    final key = '$method ${path.split('?').first}';
    calls.add(key);
    bodies[key] = body;
    (queries[key] ??= []).add(query);
    await Future<void>.delayed(delay);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    return h(body, query);
  }

  @override
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    final key = 'UPLOAD $path';
    calls.add(key);
    final fd = form();
    final up = WsUpload(
      path,
      {for (final f in fd.fields) f.key: f.value},
      {for (final f in fd.files) f.key: f.value.filename ?? ''},
    );
    uploads.add(up);
    final custom = onUpload;
    if (custom != null) return custom(up, onProgress, cancelToken);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    onProgress?.call(0.5);
    onProgress?.call(1);
    return h(up.fields, null);
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    final key = 'DOWNLOAD ${path.split('?').first}';
    calls.add(key);
    final h = routes[key];
    if (h == null) {
      unexpected.add(key);
      throw ApiError(404, message: 'Not Found');
    }
    return h(null, query)! as DownloadedFile;
  }
}

/// Soxta fayl tanlagich: tanlanadigan fayllar oldindan beriladi.
class WsFakePicker implements WorkspacePicker {
  WsFakePicker({this.scanner = true, this.scanned, this.photos = const [], this.picked = const [], this.scanError});

  bool scanner;
  PickedDocFile? scanned;
  List<PickedDocFile> photos;
  List<PickedDocFile> picked;

  /// Skaner xatosi (masalan `DocScanException('camera_denied')`).
  Object? scanError;

  final discarded = <String>[];
  final scanTitles = <String>[];
  List<String>? lastExtensions;

  @override
  Future<bool> scannerAvailable() async => scanner;

  @override
  Future<PickedDocFile?> scan({required String title}) async {
    scanTitles.add(title);
    final e = scanError;
    if (e != null) throw e;
    return scanned;
  }

  @override
  Future<List<PickedDocFile>> gallery() async => photos;

  @override
  Future<List<PickedDocFile>> files({required List<String> extensions}) async {
    lastExtensions = extensions;
    return picked;
  }

  @override
  Future<void> discard(PickedDocFile file) async => discarded.add(file.name);
}

/// Soxta fayllar papkasi (kompyuterning vaqtinchalik papkasida).
final Directory _tmp = Directory.systemTemp.createTempSync('ws-fake-');

/// Tanlangan fayl: diskda kichik nusxasi bor (multipart uni o'qiydi), hajmi — [size].
PickedDocFile wsPicked(String name, {int size = 240 * 1024, DocPickSource source = DocPickSource.files}) {
  final f = File('${_tmp.path}/${DateTime.now().microsecondsSinceEpoch}-$name')
    ..writeAsBytesSync(List<int>.filled(math.min(math.max(size, 1), 1024), 0x25));
  return PickedDocFile(path: f.path, name: name, size: size, source: source);
}

/// Papka JSON'i (web shakli).
Map<String, dynamic> wsFolderJson(
  String id,
  String name, {
  String parent = '',
  bool starred = false,
  String created = '2026-11-02T08:00:00Z',
  String caseId = '',
}) => {
  'id': id,
  'work_id': 'w-1',
  'name': name,
  'parent_id': parent.isEmpty ? null : parent,
  'case_id': caseId.isEmpty ? null : caseId,
  'status': 'active',
  'starred': starred,
  'size': 0,
  'file_count': 0,
  'folder_count': 0,
  'created_at': created,
};

/// Fayl JSON'i (web shakli).
Map<String, dynamic> wsFileJson(
  String id,
  String name, {
  String folder = '',
  int size = 512 * 1024,
  bool starred = false,
  String created = '2026-11-20T09:30:00Z',
  String scan = 'clean',
  String caseId = '',
}) {
  final dot = name.lastIndexOf('.');
  final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  return {
    'id': id,
    'work_id': 'w-1',
    'folder_id': folder.isEmpty ? null : folder,
    'case_id': caseId.isEmpty ? null : caseId,
    'file_name': name,
    'file_url': '/workspace/files/$id/raw',
    'download_url': 'https://lexgo.api.cognilabs.org/workspace/files/$id/download',
    'mime_type': switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      _ => 'application/octet-stream',
    },
    'size': size,
    'extension': ext.isEmpty ? '' : '.$ext',
    'starred': starred,
    'status': 'active',
    'created_at': created,
    'scan': {'scan_required': true, 'scan_status': scan, 'scan_engine': 'clamav', 'issues': <String>[]},
  };
}

/// Namuna daraxt: advokatning haqiqatga yaqin ish fayllari (312 MB / 1 GB).
Map<String, dynamic> wsPreviewTreeJson({bool empty = false, int usedMb = 312}) => {
  'folders': empty
      ? <Map<String, dynamic>>[]
      : [
          wsFolderJson('f-court', 'Sud ishlari', starred: true),
          wsFolderJson('f-court-2026', 'Karimov A. — mehnat nizosi', parent: 'f-court'),
          wsFolderJson('f-court-evidence', 'Dalillar', parent: 'f-court-2026'),
          wsFolderJson('f-contracts', 'Shartnomalar'),
          wsFolderJson('f-clients', 'Mijozlar hujjatlari'),
        ],
  'files': empty
      ? <Map<String, dynamic>>[]
      : [
          wsFileJson('d-1', "Da'vo arizasi — Karimov A.pdf", folder: 'f-court-2026', size: 842 * 1024, starred: true),
          wsFileJson(
            'd-2',
            'Ishonchnoma.docx',
            folder: 'f-court-2026',
            size: 96 * 1024,
            created: '2026-11-21T10:12:00Z',
          ),
          wsFileJson('d-3', 'Mehnat_shartnomasi_2024.pdf', folder: 'f-court-evidence', size: 1300 * 1024),
          wsFileJson('d-4', 'Ish haqi hisob-kitobi.xlsx', folder: 'f-court-evidence', size: 58 * 1024),
          wsFileJson('d-5', 'Ijara shartnomasi namunasi.docx', folder: 'f-contracts', size: 120 * 1024),
          wsFileJson(
            'd-6',
            'Шартнома лойиҳаси — «Нур Савдо» МЧЖ.docx',
            folder: 'f-contracts',
            size: 210 * 1024,
            created: '2026-11-22T16:40:00Z',
          ),
          wsFileJson('d-7', 'Pasport nusxasi.jpg', folder: 'f-clients', size: 2400 * 1024, scan: 'pending'),
          wsFileJson('d-8', 'Sud qarori 12-11-2026.pdf', size: 640 * 1024, created: '2026-11-23T08:05:00Z'),
          wsFileJson('d-9', 'IMG_20261121_093512.jpg', size: 3100 * 1024, created: '2026-11-21T09:35:00Z'),
        ],
  'quota': {
    'quota_bytes': 1024 * 1024 * 1024,
    'used_bytes': usedMb * 1024 * 1024,
    'remaining_bytes': (1024 - usedMb) * 1024 * 1024,
    'limit_gb': 1,
  },
};

/// Yuklash cheklovlari (production shakli).
Map<String, dynamic> wsPolicyJson() => {
  'items': {
    'workspace': {
      'file_max_mb': 50,
      'video_max_mb': 200,
      'allowed_extensions': [
        '.pdf',
        '.doc',
        '.docx',
        '.xls',
        '.xlsx',
        '.jpg',
        '.jpeg',
        '.png',
        '.webp',
        '.heic',
        '.txt',
      ],
      'blocked_extensions': ['.exe', '.apk'],
    },
  },
};

/// Fayllar sahifasining asosiy soxta API'si (daraxt, siyosat, izoh va versiyalar).
WsFakeApi wsPreviewApi({Map<String, dynamic>? tree}) => WsFakeApi({
  'GET /workspace/tree': (_, _) => tree ?? wsPreviewTreeJson(),
  'GET /platform/policies': (_, _) => wsPolicyJson(),
  'GET /workspace/files/d-1/comments': (_, _) => {
    'items': [
      {
        'id': 'c-1',
        'text': "Asl nusxasi mijozda. 28-noyabrdagi majlisga olib kelishini so'rash kerak.",
        'author_name': 'Dilnoza Rahimova',
        'created_at': '2026-11-21T11:20:00Z',
      },
      {
        'id': 'c-2',
        'text': "Ilova ro'yxatiga ish haqi hisob-kitobi qo'shildi.",
        'author_name': 'Dilnoza Rahimova',
        'created_at': '2026-11-22T09:05:00Z',
      },
    ],
  },
  'GET /workspace/files/d-1/versions': (_, _) => {
    'items': [
      {
        'id': 'v-2',
        'version': 2,
        'file_name': "Da'vo arizasi — Karimov A.pdf",
        'download_url': '/workspace/files/d-1/versions/v-2/download',
        'note': "Talablar miqdori aniqlashtirildi",
        'created_at': '2026-11-22T15:10:00Z',
      },
      {
        'id': 'v-1',
        'version': 1,
        'file_name': "Da'vo arizasi — Karimov A.pdf",
        'download_url': '/workspace/files/d-1/versions/v-1/download',
        'note': 'Birinchi loyiha',
        'created_at': '2026-11-20T09:30:00Z',
      },
    ],
  },
});

/// Ko'rinish va testlar uchun override'lar.
List<Override> workspacePreviewOverrides({WsFakeApi? api, WsFakePicker? picker}) => [
  apiClientProvider.overrideWithValue(api ?? wsPreviewApi()),
  workspacePickerProvider.overrideWithValue(picker ?? WsFakePicker()),
];

// ── Hujjat shablonlari ─────────────────────────────────────────────

/// Yo'nalishlar (production soni bilan).
List<Map<String, dynamic>> tplCategoriesJson() => [
  {
    'key': 'legal-doc-administrative',
    'title': 'Legal Doc Administrative',
    'templates_count': 23,
    'languages': ['uz-cyrl'],
  },
  {
    'key': 'legal-doc-civil',
    'title': 'Legal Doc Civil',
    'templates_count': 625,
    'languages': ['uz-cyrl'],
  },
  {
    'key': 'legal-doc-criminal',
    'title': 'Legal Doc Criminal',
    'templates_count': 6,
    'languages': ['uz-cyrl'],
  },
  {
    'key': 'legal-doc-economic',
    'title': 'Legal Doc Economic',
    'templates_count': 335,
    'languages': ['uz-cyrl'],
  },
];

const _tplTitles = [
  ('legal-doc-civil', 'Суд мажлисини бошқа кунга қолдириш тўғрисида илтимоснома'),
  ('legal-doc-civil', '_Ижро хужжатини ижро этиш тўғрисида ариза'),
  ('legal-doc-economic', '_Ижара тўловлари бўйича қарздорликни ундириш тўғрисида даъво ариза'),
  ('legal-doc-civil', 'Ёзувдаги хатоликни, ҳисоб-китобдаги янглишишни тузатиш тўғрисида ариза.'),
  (
    'legal-doc-administrative',
    "Maʼmuriy huquqbuzarlik natijasida yetkazilgan zararni undirish to‘g‘risida daʼvo ariza",
  ),
  ('legal-doc-criminal', "Jinoyat bo'yicha ariza berish"),
  ('legal-doc-civil', 'Reklamani tayyorlash to\'g\'risida shartnoma'),
  ('legal-doc-economic', '_Шартномани бекор қилиш тўғрисида келишув'),
  ('legal-doc-civil', '«Ҳайфсан» интизомий жазо чорасини қўллаш тўғрисида буйруқ'),
  ('legal-doc-civil', 'Ётоқҳонадан кўчириш тўғрисида даъво ариза'),
];

/// Katalog sahifasi: [total] ta shablondan [offset] dan boshlab (sahifa — 48).
Map<String, dynamic> tplCatalogJson({int total = 989, int offset = 0, int limit = 48, String category = ''}) {
  final pool = [
    for (final (i, t) in _tplTitles.indexed)
      if (category.isEmpty || t.$1 == category) (i, t),
  ];
  final count = (total - offset).clamp(0, limit);
  final items = <Map<String, dynamic>>[];
  for (var k = 0; k < count && pool.isNotEmpty; k++) {
    final n = offset + k;
    final (i, t) = pool[n % pool.length];
    items.add({
      'id': 'tpl-$n',
      'title': n < pool.length ? t.$2 : '${t.$2} ($n)',
      'category': t.$1,
      'language': i == 4 || i == 5 || i == 6 ? 'uz-latn' : 'uz-cyrl',
      'has_source_file': i != 5,
      'source_file_name': '${t.$2}.docx',
      'source_file_mime_type': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'status': 'published',
      'updated_at': '2026-09-23T09:42:02Z',
    });
  }
  return {
    'items': items,
    'total': total,
    'count': items.length,
    'offset': offset,
    'limit': limit,
    'has_more': offset + items.length < total,
  };
}

/// Shablonlar sahifasining soxta API'si: so'rov parametrlariga qarab sahifa.
WsFakeApi tplPreviewApi({int total = 989}) => WsFakeApi({
  'GET /document-template-categories': (_, _) => tplCategoriesJson(),
  'GET /document-templates-catalog': (_, q) {
    final offset = int.tryParse('${q?['offset'] ?? 0}') ?? 0;
    final category = '${q?['category'] ?? ''}';
    final query = '${q?['q'] ?? ''}'.trim();
    if (query.isNotEmpty) return {'items': <Object>[], 'total': 0, 'has_more': false};
    final scoped = category.isEmpty
        ? total
        : (tplCategoriesJson().firstWhere((c) => c['key'] == category)['templates_count'] as int);
    return tplCatalogJson(total: scoped, offset: offset, category: category);
  },
});
