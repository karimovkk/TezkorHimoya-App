import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/work_duration.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Buyurtma hujjati qaysi ko'rinishda: Tezkor Himoya shabloni (`catalog`),
/// Word (`docx`), PDF yoki noma'lum.
enum OrderDocKind { catalog, docx, pdf, unknown }

/// Xizmat hujjat shabloni (`template`): `required` / `optional` /
/// `not_required` va manbasi (`catalog`, `upload`, `catalog_or_upload`).
///
/// Web: `normTemplate` (`marketRuntime.ts`), `docKindOf` (`order/docs.ts`).
class RuntimeTemplate {
  const RuntimeTemplate({
    required this.mode,
    required this.source,
    required this.documentTemplateId,
    required this.raw,
  });

  static const none = RuntimeTemplate(mode: '', source: '', documentTemplateId: '', raw: {});

  final String mode;
  final String source;
  final String documentTemplateId;
  final Map<String, dynamic> raw;

  /// Hujjat kerak (majburiy yoki ixtiyoriy).
  bool get on => mode == 'required' || mode == 'optional';
  bool get required => mode == 'required';

  static const _fileKeys = ['file_type', 'format', 'mime_type', 'extension', 'file_name', 'filename', 'url'];

  static OrderDocKind? _fileKind(Object? value) {
    final v = trimmed(value).toLowerCase();
    if (v.isEmpty) return null;
    if (v.contains('wordprocessingml') || v.contains('msword')) return OrderDocKind.docx;
    if (v == 'application/pdf') return OrderDocKind.pdf;
    final path = v.split(RegExp('[?#]')).first;
    final dot = path.lastIndexOf('.');
    final token = dot >= 0 ? path.substring(dot + 1) : path;
    if (token == 'docx' || token == 'doc') return OrderDocKind.docx;
    if (token == 'pdf') return OrderDocKind.pdf;
    return null;
  }

  OrderDocKind get _uploadKind {
    for (final k in _fileKeys) {
      final kind = _fileKind(raw[k]);
      if (kind != null) return kind;
    }
    return OrderDocKind.unknown;
  }

  OrderDocKind get kind => switch (source) {
    'catalog' => OrderDocKind.catalog,
    'upload' => _uploadKind,
    'catalog_or_upload' => documentTemplateId.isNotEmpty ? OrderDocKind.catalog : _uploadKind,
    _ => OrderDocKind.unknown,
  };

  factory RuntimeTemplate.fromJson(Object? v) {
    final d = dict(v);
    return RuntimeTemplate(
      mode: trimmed(d['mode'] ?? d['template_mode']).toLowerCase(),
      source: trimmed(d['source'] ?? d['template_source']).toLowerCase(),
      documentTemplateId: trimmed(d['document_template_id'] ?? d['template_id']),
      raw: d,
    );
  }
}

/// Xizmat qoidasi: kim uchun yozilgan (`executor` — advokat, `client` —
/// mijoz; aytilmasa — ijrochi qoidasi), matni va qabul qilingan vaqt.
///
/// Web: `normServiceRule`, `ruleAudienceOf` (`marketRuntime.ts`).
class RuntimeRule {
  const RuntimeRule({
    required this.id,
    required this.ruleKey,
    required this.audience,
    required this.title,
    required this.body,
    required this.version,
    required this.accepted,
    required this.acceptedAt,
  });

  final String id;
  final String ruleKey;

  /// `executor`, `client` yoki '' (aytilmagan — ijrochi qoidasi).
  final String audience;
  final String title;

  /// Matn (HTML bo'lishi mumkin).
  final String body;
  final String version;
  final bool accepted;
  final DateTime? acceptedAt;

  static String audienceOf(Object? v) {
    final s = trimmed(v).toLowerCase();
    if (s == 'client' || s == 'customer' || s == 'buyer') return 'client';
    if (s == 'executor' || s == 'performer' || s == 'seller' || s == 'lawyer') return 'executor';
    return '';
  }

  factory RuntimeRule.fromJson(Map<String, dynamic> d) {
    final acceptedAt = dateOf(d['accepted_at']);
    return RuntimeRule(
      id: trimmed(d['id'] ?? d['rule_id']),
      ruleKey: trimmed(d['rule_key'] ?? d['key']),
      audience: audienceOf(d['audience'] ?? d['rule_audience']),
      title: trimmed(d['title'] ?? d['name']),
      body: str(d['body'] ?? d['content'] ?? d['text'] ?? d['description']),
      version: trimmed(d['version'] ?? d['rule_version']),
      accepted: d['accepted'] is bool ? d['accepted'] as bool : acceptedAt != null,
      acceptedAt: acceptedAt,
    );
  }
}

/// Xizmatning ish vaqtidagi sozlamasi:
/// `GET /marketplace/services/{id}/runtime-configuration?placement=…`
/// ([waitingPlacement] — javob kutilmoqda, [readyPlacement] — ishga tayyor,
/// `in_progress` — ish jarayonida): muddat, hujjat shabloni va qoidalar.
///
/// Web: `normRuntimeConfig` (`law/lib/services/marketRuntime.ts`).
class ServiceRuntime {
  const ServiceRuntime({
    required this.serviceId,
    required this.placement,
    required this.duration,
    required this.template,
    required this.rules,
  });

  /// Backend joy kalitlari (`placement`).
  static const waitingPlacement = 'negotiation';
  static const readyPlacement = 'post_payment_order';

  final String serviceId;
  final String placement;

  /// null — muddat aytilmagan.
  final WorkDuration? duration;
  final RuntimeTemplate template;
  final List<RuntimeRule> rules;

  /// Advokat (ijrochi) qoidalari: mijoz qoidalari emas, sarlavha yoki matni
  /// bor, har biri bir marta (web `rulesOf(c, "executor")`).
  List<RuntimeRule> get executorRules {
    final seen = <String>{};
    final out = <RuntimeRule>[];
    for (final r in rules) {
      if (r.audience == 'client' || (r.title.isEmpty && r.body.trim().isEmpty)) continue;
      final key = r.id.isNotEmpty ? r.id : (r.ruleKey.isNotEmpty ? r.ruleKey : r.title);
      if (!seen.add(key)) continue;
      out.add(r);
    }
    return out;
  }

  factory ServiceRuntime.fromJson(Map<String, dynamic> d, {String placement = ''}) {
    return ServiceRuntime(
      serviceId: trimmed(d['service_id'] ?? d['id']),
      placement: trimmed(d['placement']).isNotEmpty ? trimmed(d['placement']) : placement,
      duration: WorkDuration.ofRow(d['duration']),
      template: RuntimeTemplate.fromJson(d['template']),
      rules: mapList(d['rules'], RuntimeRule.fromJson).where((r) => r.id.isNotEmpty || r.title.isNotEmpty).toList(),
    );
  }
}
