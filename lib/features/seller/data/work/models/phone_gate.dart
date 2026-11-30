import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Mijoz telefoni ko'rsatilishi mumkinmi.
///
/// `phone_visible == false` yoki `phone_hidden_reason` bo'lsa — yashirin
/// (ota obyektda `client_phone_visible` / `client_phone_hidden_reason`).
/// [pendingReason] — buyurtma tasdiqlangach ochiladi; `service_closed`
/// (2026-11-21, MOBILE §6) — buyurtma yakunlangan yoki bekor qilingan: raqam
/// endi ko'rsatilmaydi.
///
/// Web: `phoneGateOf`, `gatedPhone` (`law/lib/services/clientPhone.ts`).
class PhoneGate {
  const PhoneGate({required this.visible, required this.reason});

  /// null — server aytmagan.
  final bool? visible;
  final String reason;

  /// Buyurtma tasdiqlanguncha yashirilgan sabab (backend kodi).
  static const pendingReason = 'payment_pending';

  /// Xizmat yakunlangach yashirilgan sabab.
  static const serviceClosed = 'service_closed';

  bool get hidden => visible == false;

  /// Sabab yo'q yoki [pendingReason] — buyurtma tasdiqlangach ochiladi.
  bool get waitsForConfirmation => reason.isEmpty || reason == pendingReason;

  /// Xizmat yakunlangan (`service_closed`) — raqam yashirildi, endi ochilmaydi.
  bool get closed => hidden && reason == serviceClosed;

  static PhoneGate? _read(Map<String, dynamic> d, String visibleKey, String reasonKey) {
    final reason = str(d[reasonKey]).trim();
    final flag = d[visibleKey];
    if (flag == false || (flag != true && reason.isNotEmpty)) return PhoneGate(visible: false, reason: reason);
    if (flag == true) return const PhoneGate(visible: true, reason: '');
    return null;
  }

  /// [people] — shaxs obyektlari (`phone_visible`), [parents] — ota obyektlar
  /// (`client_phone_visible`).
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
      return PhoneGate(
        visible: false,
        reason: hidden.firstWhere((g) => g.reason.isNotEmpty, orElse: () => hidden.first).reason,
      );
    }
    return PhoneGate(visible: gates.isEmpty ? null : true, reason: '');
  }

  /// Yashirin bo'lmasa — birinchi bo'sh bo'lmagan raqam, aks holda ''.
  String phoneOf(List<Object?> candidates) {
    if (visible == false) return '';
    for (final c in candidates) {
      final s = c is String || c is num ? '$c'.trim() : '';
      if (s.isNotEmpty) return s;
    }
    return '';
  }
}
