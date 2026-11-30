import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Telefonni ko'rsatish ruxsati: `phone_visible` / `phone_hidden_reason`
/// (shaxsda) va `client_phone_visible` / `client_phone_hidden_reason`
/// (yozuvda). `false` bo'lsa telefon qiymat bo'lsa ham yashiriladi.
///
/// Web: `phoneGateOf`, `gatedPhone` (`lib/services/clientPhone.ts`).
class PhoneGate {
  const PhoneGate({required this.visible, required this.reason});

  /// `null` — backend hech narsa demagan.
  final bool? visible;
  final String reason;

  static PhoneGate? _read(Map<String, dynamic> d, String visibleKey, String reasonKey) {
    final reason = str(d[reasonKey]).trim();
    final flag = d[visibleKey];
    if (flag == false || (flag != true && reason.isNotEmpty)) return PhoneGate(visible: false, reason: reason);
    if (flag == true) return const PhoneGate(visible: true, reason: '');
    return null;
  }

  /// [people] — shaxs obyektlari, [parents] — yozuv va uning `payload` i.
  factory PhoneGate.of(List<Object?> people, [List<Object?> parents = const []]) {
    final gates = <PhoneGate>[];
    for (final p in people) {
      if (p is! Map) continue;
      final g = _read(dict(p), 'phone_visible', 'phone_hidden_reason');
      if (g != null) gates.add(g);
    }
    for (final p in parents) {
      if (p is! Map) continue;
      final g = _read(dict(p), 'client_phone_visible', 'client_phone_hidden_reason');
      if (g != null) gates.add(g);
    }
    final hidden = gates.where((g) => g.visible == false).toList();
    if (hidden.isNotEmpty) {
      final withReason = hidden.where((g) => g.reason.isNotEmpty);
      return PhoneGate(visible: false, reason: withReason.isEmpty ? '' : withReason.first.reason);
    }
    return PhoneGate(visible: gates.isEmpty ? null : true, reason: '');
  }

  /// Ruxsat bo'lsa birinchi bo'sh bo'lmagan telefon, aks holda ''.
  String phoneFrom(List<Object?> candidates) {
    if (visible == false) return '';
    for (final c in candidates) {
      if (c is String || c is num) {
        final s = '$c'.trim();
        if (s.isNotEmpty) return s;
      }
    }
    return '';
  }
}
