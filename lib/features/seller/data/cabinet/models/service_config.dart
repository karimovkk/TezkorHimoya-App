import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';

final _rulesPendingStatus = RegExp(r'^(rules?_pending|pending_rules?|rules?_acceptance_required)$');

/// `PATCH /marketplace/me/services/{id}/configuration` javobi — xizmatning
/// marketplace sozlamasi (web `normSellerConfig`). Ilovaga faqat yoqilganmi
/// va ijrochi qoidalari qabul qilinganmi kerak. Ma'lumot `configuration`,
/// `config` yoki `seller_service` ichida ham kelishi mumkin.
class ServiceConfig {
  const ServiceConfig({
    required this.serviceId,
    required this.enabled,
    required this.rulesPending,
    this.missingRuleIds = const [],
  });

  final String serviceId;

  /// Sozlama yoqilgan (null — aytilmagan).
  final bool? enabled;

  /// Ijrochi qoidalari qabul qilinmagan: xizmat marketplace'da yoqilmaydi.
  final bool rulesPending;

  /// Qabul qilinmagan qoidalar id lari.
  final List<String> missingRuleIds;

  factory ServiceConfig.fromJson(Map<String, dynamic> j, {String serviceId = ''}) {
    final nested = dict(firstNonNull([j['configuration'], j['config'], j['seller_service']]));
    final src = nested.isNotEmpty ? nested : j;
    final status = str(firstNonNull([src['status'], j['status']])).trim().toLowerCase();
    final rulesStatus = str(firstNonNull([src['rules_status'], j['rules_status']])).trim().toLowerCase();
    // Majburiy qoidalar — sotuvchi (ijrochi) qoidalari bo'lsagina hisobga olinadi.
    final requiredRules = src['required_rules'] ?? j['required_rules'];
    final executorRequired = requiredRules is List && _rules(requiredRules).any((r) => !_clientRule(r));
    final state = _rulesState([
      src['rules_accepted'],
      j['rules_accepted'],
      src['rules_acceptance'],
      j['rules_acceptance'],
      executorRequired ? requiredRules : null,
      src['rules'],
      j['rules'],
    ]);
    final flatMissing = _ids(firstNonNull([src['missing_rule_ids'], j['missing_rule_ids']]));
    final rulesAccepted = state.accepted ?? (flatMissing.isNotEmpty ? false : null);
    final requiredMissing = rulesAccepted == false && requiredRules is List
        ? _rules(requiredRules)
              .where((r) => !_clientRule(r) && !_acceptedOf(r))
              .map((r) => str(firstNonNull([r['id'], r['rule_id']])).trim())
              .where((id) => id.isNotEmpty)
              .toList()
        : const <String>[];
    final ownId = str(firstNonNull([src['service_id'], j['service_id']])).trim();
    return ServiceConfig(
      serviceId: ownId.isNotEmpty ? ownId : serviceId,
      enabled: _bool(firstNonNull([src['enabled'], src['is_enabled'], src['is_active']])),
      rulesPending:
          rulesStatus == 'pending' ||
          _rulesPendingStatus.hasMatch(rulesStatus) ||
          _rulesPendingStatus.hasMatch(status) ||
          rulesAccepted == false,
      missingRuleIds: state.missing.isNotEmpty
          ? state.missing
          : (flatMissing.isNotEmpty ? flatMissing : requiredMissing),
    );
  }

  static bool? _bool(Object? v) => v is bool ? v : null;

  static bool _acceptedOf(Map<String, dynamic> r) =>
      r['accepted'] is bool ? r['accepted'] as bool : str(r['accepted_at']).trim().isNotEmpty;

  /// Web `rulesStateOf`: birinchi aniq javob — bool, qoidalar ro'yxati
  /// (hammasi qabul qilinganmi + qabul qilinmaganlar) yoki `{all_accepted|
  /// accepted|rules_accepted, missing_rule_ids}`.
  static ({bool? accepted, List<String> missing}) _rulesState(List<Object?> values) {
    for (final v in values) {
      if (v is bool) return (accepted: v, missing: const []);
      if (v is List) {
        final rules = _rules(v);
        if (rules.isEmpty) continue;
        final missing = rules
            .where((r) => !_acceptedOf(r))
            .map((r) => str(firstNonNull([r['id'], r['rule_id']])).trim())
            .where((id) => id.isNotEmpty)
            .toList();
        return (accepted: rules.every(_acceptedOf), missing: missing);
      }
      final d = dict(v);
      if (d.isEmpty) continue;
      final flag = _bool(firstNonNull([d['all_accepted'], d['accepted'], d['rules_accepted']]));
      final missing = _ids(firstNonNull([d['missing_rule_ids'], d['pending_rule_ids'], d['missing']]));
      if (flag != null || missing.isNotEmpty) return (accepted: flag ?? missing.isEmpty, missing: missing);
    }
    return (accepted: null, missing: const []);
  }

  /// Id yoki nomi bor qoidalar.
  static List<Map<String, dynamic>> _rules(List<dynamic> v) => v
      .whereType<Map>()
      .map(dict)
      .where(
        (r) =>
            str(firstNonNull([r['id'], r['rule_id']])).trim().isNotEmpty ||
            str(firstNonNull([r['title'], r['name']])).trim().isNotEmpty,
      )
      .toList();

  static bool _clientRule(Map<String, dynamic> r) =>
      ruleAudienceOf(firstNonNull([r['audience'], r['rule_audience']])) == RuleAudience.client;

  /// Takrorsiz id lar (son, matn yoki `{id|rule_id}`).
  static List<String> _ids(Object? v) {
    final out = <String>[];
    for (final x in listOf(v)) {
      final id = (x is Map ? str(firstNonNull([dict(x)['id'], dict(x)['rule_id']])) : str(x)).trim();
      if (id.isNotEmpty && !out.contains(id)) out.add(id);
    }
    return out;
  }
}
