import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Xizmatlar API xatosining turi (web `serviceErrorOf`).
enum ServiceErrorKind {
  /// Xizmatni yoqish uchun sozlamalar yetarli emas (422): ular veb-kabinetda
  /// yakunlanadi.
  setup,
  advocateOnly,
  pendingAccount,
  forbidden,
  notFound,
  contact,
  rulesRequired,
  other,
}

/// Xizmat holatini o'zgartirish yoki o'chirish xatosi.
class ServiceError {
  const ServiceError(this.kind, {this.error, this.missingRuleIds = const []});

  final ServiceErrorKind kind;

  /// Asl xato (umumiy matn uchun).
  final Object? error;

  /// [ServiceErrorKind.rulesRequired]: qabul qilinmagan qoidalar id lari
  /// (web `marketErrorInfo.missingRuleIds`: `missing_rule_ids`, `rule_ids`
  /// yoki `missing_rules` — `detail` ichida yoki tepada). Bo'lmasa — bo'sh.
  final List<String> missingRuleIds;

  static List<String> _ruleIdsOf(ApiError e) {
    final detail = dict(e.data['detail']);
    for (final k in const ['missing_rule_ids', 'rule_ids', 'missing_rules']) {
      final v = detail[k] ?? e.data[k];
      if (v is! List) continue;
      return v
          .map((x) => x is String || x is num ? '$x' : str(firstNonNull([dict(x)['id'], dict(x)['rule_id']])))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory ServiceError.of(Object? e) {
    if (e is! ApiError) return ServiceError(ServiceErrorKind.other, error: e);
    final detail = dict(e.data['detail']);
    final code = (e.errorCode.isNotEmpty ? e.errorCode : str(firstNonNull([detail['code'], e.data['code']])))
        .trim()
        .toLowerCase();
    if (code == 'service_rules_acceptance_required') {
      return ServiceError(ServiceErrorKind.rulesRequired, error: e, missingRuleIds: _ruleIdsOf(e));
    }
    if (code == 'platform_contact_blocked' || code.contains('contact')) {
      return ServiceError(ServiceErrorKind.contact, error: e);
    }
    // Holat o'zgarishidagi qolgan 422 — xizmat sozlamalari hali yakunlanmagan.
    if (e.status == 422) return ServiceError(ServiceErrorKind.setup, error: e);
    if (e.status == 400 && detail['advokat_only_services'] is List) {
      return ServiceError(ServiceErrorKind.advocateOnly, error: e);
    }
    if (e.status == 403) {
      return ServiceError(
        detail['account_status'] != null ? ServiceErrorKind.pendingAccount : ServiceErrorKind.forbidden,
        error: e,
      );
    }
    if (e.status == 404) return ServiceError(ServiceErrorKind.notFound, error: e);
    return ServiceError(ServiceErrorKind.other, error: e);
  }
}
