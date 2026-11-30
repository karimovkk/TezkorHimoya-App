import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Qoida kimga yozilgan (web `marketRuntime.ts` `ruleAudienceOf`): ijrochi
/// (advokat/yurist — xizmatni yoqishda qabul qiladi) yoki mijoz. Backend
/// aytmasa — [unspecified]: bu ham ijrochi qoidasi (uning o'z standarti).
enum RuleAudience { executor, client, unspecified }

RuleAudience ruleAudienceOf(Object? v) {
  final s = (v is String ? v : '').trim().toLowerCase();
  if (s == 'client' || s == 'customer' || s == 'buyer') return RuleAudience.client;
  if (s == 'executor' || s == 'performer' || s == 'seller' || s == 'lawyer') return RuleAudience.executor;
  return RuleAudience.unspecified;
}

/// Xizmat qoidasi (`GET /marketplace/service-rules` elementi, web
/// `normServiceRule`). Kalitlar zaxirasi bilan: `id`/`rule_id`,
/// `title`/`name`, `body`/`content`/`text`/`description` va h.k.
class ServiceRule {
  const ServiceRule({
    required this.id,
    required this.ruleKey,
    required this.audience,
    required this.title,
    required this.version,
    required this.body,
    required this.scopeType,
    required this.serviceId,
    required this.categoryId,
    required this.effectiveAt,
    required this.accepted,
    required this.acceptedAt,
  });

  final String id;
  final String ruleKey;
  final RuleAudience audience;
  final String title;
  final String version;

  /// Qoida matni: oddiy matn yoki cheklangan HTML (`<p>`, `<li>`, `<b>` ...).
  final String body;

  /// `service` | `category` | `global` | '' (noma'lum). Berilmasa — xizmat
  /// yoki toifa id sidan.
  final String scopeType;
  final String serviceId;
  final String categoryId;

  /// Kuchga kirish vaqti (UTC); yo'q — null.
  final DateTime? effectiveAt;
  final bool accepted;

  /// Qabul qilingan vaqt (UTC); yo'q — null.
  final DateTime? acceptedAt;

  /// Ko'rsatiladigan nom: sarlavha, bo'lmasa qoida kaliti.
  String get label => title.isNotEmpty ? title : ruleKey;

  factory ServiceRule.fromJson(Map<String, dynamic> j) {
    final acceptedRaw = str(j['accepted_at']).trim();
    final serviceId = str(j['service_id']).trim();
    final categoryId = str(j['category_id']).trim();
    final scope = str(firstNonNull([j['scope_type'], j['scope']])).trim().toLowerCase();
    final accepted = j['accepted'];
    return ServiceRule(
      id: str(firstNonNull([j['id'], j['rule_id']])).trim(),
      ruleKey: str(firstNonNull([j['rule_key'], j['key']])).trim(),
      audience: ruleAudienceOf(firstNonNull([j['audience'], j['rule_audience']])),
      title: str(firstNonNull([j['title'], j['name']])).trim(),
      version: str(firstNonNull([j['version'], j['rule_version']])).trim(),
      body: str(firstNonNull([j['body'], j['content'], j['text'], j['description']])),
      scopeType: scope.isNotEmpty
          ? scope
          : (serviceId.isNotEmpty ? 'service' : (categoryId.isNotEmpty ? 'category' : '')),
      serviceId: serviceId,
      categoryId: categoryId,
      effectiveAt: dateOf(firstNonNull([j['effective_at'], j['effective_from']])),
      accepted: accepted is bool ? accepted : acceptedRaw.isNotEmpty,
      acceptedAt: dateOf(acceptedRaw),
    );
  }

  /// Qabul qilingan nusxa ([at] — qabul vaqti).
  ServiceRule acceptedCopy(DateTime? at) => ServiceRule(
    id: id,
    ruleKey: ruleKey,
    audience: audience,
    title: title,
    version: version,
    body: body,
    scopeType: scopeType,
    serviceId: serviceId,
    categoryId: categoryId,
    effectiveAt: effectiveAt,
    accepted: true,
    acceptedAt: at ?? acceptedAt,
  );
}

/// `GET /marketplace/service-rules?service_id=` javobi (web `normServiceRules`):
/// ro'yxat o'zi yoki `items` / `rules` ichida. Sotuvchi faqat ijrochi
/// qoidalarini qabul qiladi — mijozga yozilgan qoida tashlanadi; id siz
/// element ham (uni qabul qilib bo'lmaydi — `POST …/{id}/accept`; web
/// `rulesGate.ts` ham faqat id li qoidalarni saqlaydi).
class ServiceRules {
  const ServiceRules({required this.items, required this.allAccepted, required this.count});

  final List<ServiceRule> items;

  /// `all_accepted`; kelmasa — hamma element qabul qilinganmi.
  final bool allAccepted;
  final int count;

  List<ServiceRule> get missing => items.where((r) => !r.accepted).toList();

  factory ServiceRules.fromJson(Object? body) {
    final d = dict(body);
    final raw = body is List ? body : (d['items'] is List ? d['items'] : d['rules']);
    final items = mapList(
      raw,
      ServiceRule.fromJson,
    ).where((r) => r.id.isNotEmpty && r.audience != RuleAudience.client).toList();
    final all = d['all_accepted'];
    return ServiceRules(
      items: items,
      allAccepted: all is bool ? all : items.every((r) => r.accepted),
      count: d['count'] == null ? items.length : intOf(d['count'], items.length),
    );
  }
}

/// `POST /marketplace/service-rules/{id}/accept` javobi (web `acceptServiceRule`):
/// `{rule_id, accepted, accepted_at, all_accepted, rule, acceptance}`.
class RuleAcceptance {
  const RuleAcceptance({
    required this.ruleId,
    required this.accepted,
    required this.acceptedAt,
    required this.allAccepted,
    required this.rule,
  });

  final String ruleId;

  /// Server qabulni tasdiqladimi (`accepted` kelmasa: qoida bo'lsa — uning
  /// holati, bo'lmasa — ha).
  final bool accepted;
  final DateTime? acceptedAt;

  /// `all_accepted` (bool kelsagina), aks holda null.
  final bool? allAccepted;
  final ServiceRule? rule;

  /// [requestedId] — so'rov yuborilgan qoida (javobda id bo'lmasa).
  factory RuleAcceptance.fromJson(Object? body, {required String requestedId}) {
    final d = dict(body);
    final ruleRaw = dict(d['rule']);
    final rule = ruleRaw.isNotEmpty ? ServiceRule.fromJson(ruleRaw) : null;
    final acceptance = dict(d['acceptance']);
    final accepted = d['accepted'];
    final all = d['all_accepted'];
    final id = str(firstNonNull([d['rule_id'], acceptance['rule_id']])).trim();
    return RuleAcceptance(
      ruleId: id.isNotEmpty ? id : (rule != null && rule.id.isNotEmpty ? rule.id : requestedId),
      accepted: accepted is bool ? accepted : (rule?.accepted ?? true),
      acceptedAt: dateOf(firstNonNull([d['accepted_at'], acceptance['accepted_at']])) ?? rule?.acceptedAt,
      allAccepted: all is bool ? all : null,
      rule: rule,
    );
  }
}
