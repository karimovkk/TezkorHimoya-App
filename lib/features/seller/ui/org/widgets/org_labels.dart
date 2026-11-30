/// Tashkilot sahifalari matnlari: holatlar, turlar, ish holati (web
/// `portal.org.statusMap`, `orgOwner.*`). Noma'lum qiymat — backend matni
/// (tag ko'rinishida emas, odamga tushunarli: pastki chiziq — bo'shliq).
library;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

String _human(BuildContext context, String raw) => raw.isEmpty ? '' : serverText(context, raw.replaceAll('_', ' '));

/// Tashkilot yoki a'zolik holati.
String orgStatusLabel(BuildContext context, String status) {
  final l = AppLocalizations.of(context);
  return switch (status) {
    '' || 'pending' => l.organizationStatusPending,
    'verified' || 'approved' => l.organizationStatusVerified,
    'rejected' => l.organizationStatusRejected,
    'active' => l.organizationStatusActive,
    'inactive' => l.organizationStatusInactive,
    'suspended' => l.organizationStatusSuspended,
    'owner' => l.organizationStatusOwner,
    'member' => l.organizationStatusMember,
    'admin' => l.organizationStatusAdmin,
    _ => _human(context, status),
  };
}

/// Mutaxassis turi.
String orgSellerTypeLabel(BuildContext context, String type) {
  final l = AppLocalizations.of(context);
  return switch (type) {
    'advokat' => l.organizationTypeAdvokat,
    'yurist' => l.organizationTypeYurist,
    'advokat_tashkiloti' => l.organizationTypeAdvocates,
    _ => _human(context, type),
  };
}

/// A'zo tasdig'i.
String orgVerificationLabel(BuildContext context, String status) {
  final l = AppLocalizations.of(context);
  return switch (status) {
    'approved' || 'verified' => l.organizationVerApproved,
    'pending' => l.organizationVerPending,
    'rejected' => l.organizationVerRejected,
    _ => _human(context, status),
  };
}

/// Ish turi.
String orgWorkKindLabel(BuildContext context, String kindKey, String raw) {
  final l = AppLocalizations.of(context);
  return switch (kindKey) {
    'order' => l.organizationKindOrder,
    'case' => l.organizationKindCase,
    'urgent' => l.organizationKindUrgent,
    'document' => l.organizationKindDocument,
    _ => _human(context, raw),
  };
}

/// Ish holati.
String orgWorkStatusLabel(BuildContext context, String status) {
  final l = AppLocalizations.of(context);
  return switch (status) {
    'pending' => l.organizationWorkPending,
    'in_progress' => l.organizationWorkInProgress,
    'active' => l.organizationWorkActive,
    'completed' => l.organizationWorkCompleted,
    'cancelled' || 'canceled' => l.organizationWorkCancelled,
    'claimed' => l.organizationWorkClaimed,
    'open' => l.organizationWorkOpen,
    _ => _human(context, status),
  };
}

final _numberSpace = RegExp(r'(\d) ');

/// Son o'z so'zidan, "·" esa oldingi bo'lakdan ajralmaydi (bo'linmas bo'shliq):
/// "3 ish" va "· 1 Tezkor" qatorlar orasida bo'linib qolmaydi, yolg'iz "·" yo'q.
String keepTogether(String s) => s.replaceAllMapped(_numberSpace, (m) => '${m[1]}\u00a0').replaceAll(' · ', '\u00a0· ');

/// Bo'laklarni " · " bilan qo'shadi ([keepTogether] qoidasi bilan).
String joinFacts(Iterable<String> parts) => keepTogether(parts.where((s) => s.isNotEmpty).join(' · '));
