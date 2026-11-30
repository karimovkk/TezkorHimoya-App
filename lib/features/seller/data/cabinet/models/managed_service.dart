import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';

final _rulesPending = RegExp(r'^(rules?_pending|pending_rules?|rules?_acceptance_required)$');

/// Sotuvchi boshqaradigan xizmat (`/lawyers/me/services/manage` elementi,
/// web `normManaged`).
class ManagedService {
  const ManagedService({
    required this.service,
    required this.capabilityId,
    required this.status,
    required this.experienceNote,
    required this.visible,
    required this.rulesPending,
    this.setupDone = true,
  });

  final CatalogService service;
  final String capabilityId;

  /// [ServiceStatuses] dan biri (qoidalar kutilayotgan bo'lsa — `paused`).
  final String status;
  final String experienceNote;

  /// Marketplace'da ko'rinadi.
  final bool visible;

  /// Yangi xizmat qoidalari hali qabul qilinmagan.
  final bool rulesPending;

  /// Xizmat sozlamalari veb-kabinetda yakunlangan (backend xizmatni mijozlarga
  /// ko'rsatishga tayyor deb hisoblaydi). Yakunlanmagan xizmatni ilovada
  /// yoqib bo'lmaydi.
  final bool setupDone;

  String get id => service.id;

  factory ManagedService.fromJson(Map<String, dynamic> j) {
    final service = CatalogService.fromJson(j);
    return ManagedService(
      service: service,
      capabilityId: str(j['capability_id']),
      status: _statusOf(j['status']),
      experienceNote: str(j['experience_note']),
      visible: j['is_marketplace_visible'] == true || j['marketplace_visible'] == true || j['visible'] == true,
      rulesPending: _rulesPendingOf(j),
      // Sozlama yakunlangani — backend hisoblagan yakuniy qiymat bor-yo'qligidan (qiymatning o'zi o'qilmaydi).
      setupDone: numOf(j['effective_price']) > 0,
    );
  }

  static String _statusOf(Object? v) {
    final s = str(v).trim().toLowerCase();
    if (_rulesPending.hasMatch(s)) return ServiceStatuses.paused;
    return s == ServiceStatuses.active || s == ServiceStatuses.paused ? s : ServiceStatuses.inactive;
  }

  static bool _rulesPendingOf(Map<String, dynamic> j) {
    final rules = str(firstNonNull([j['rules_status'], j['rules_state']])).trim().toLowerCase();
    return j['rules_pending'] == true ||
        j['rules_accepted'] == false ||
        _rulesPending.hasMatch(str(j['status']).trim().toLowerCase()) ||
        rules == 'pending' ||
        _rulesPending.hasMatch(rules);
  }
}
