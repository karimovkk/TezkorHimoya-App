import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Mijoz telefoni ko'rsatilishi mumkinmi (backend darvozasi).
///
/// `phone_visible == false` yoki `phone_hidden_reason` bo'lsa — yashirin
/// (ota obyektda `client_phone_visible` / `client_phone_hidden_reason`).
/// Sabab yo'q yoki [pendingReason] — buyurtma tasdiqlangach ochiladi.
///
/// Web: `phoneGateOf`, `gatedPhone` (`law/lib/services/clientPhone.ts`).
@immutable
class ClientPhoneGate {
  const ClientPhoneGate({required this.visible, required this.reason});

  /// null — server aytmagan.
  final bool? visible;
  final String reason;

  bool get hidden => visible == false;

  /// Buyurtma tasdiqlanguncha yashirilgan sabab (backend kodi).
  static const pendingReason = 'payment_pending';

  /// Sabab yo'q yoki [pendingReason] — buyurtma tasdiqlangach ochiladi.
  bool get waitsForConfirmation => reason.isEmpty || reason == pendingReason;

  static ClientPhoneGate? _read(Map<String, dynamic> d, String visibleKey, String reasonKey) {
    final reason = str(d[reasonKey]).trim();
    final flag = d[visibleKey];
    if (flag == false || (flag != true && reason.isNotEmpty)) return ClientPhoneGate(visible: false, reason: reason);
    if (flag == true) return const ClientPhoneGate(visible: true, reason: '');
    return null;
  }

  /// [people] — shaxs obyektlari (`phone_visible`), [parents] — ota obyektlar
  /// (`client_phone_visible`). Bittasi yashirsa — yashirin.
  factory ClientPhoneGate.of(List<Object?> people, [List<Object?> parents = const []]) {
    final gates = <ClientPhoneGate>[];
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
    final hidden = gates.where((g) => g.hidden).toList();
    if (hidden.isNotEmpty) {
      return ClientPhoneGate(
        visible: false,
        reason: hidden.firstWhere((g) => g.reason.isNotEmpty, orElse: () => hidden.first).reason,
      );
    }
    return ClientPhoneGate(visible: gates.isEmpty ? null : true, reason: '');
  }

  /// Yashirin bo'lmasa — birinchi bo'sh bo'lmagan raqam, aks holda ''.
  String phoneOf(List<Object?> candidates) {
    if (hidden) return '';
    for (final c in candidates) {
      final s = c is String || c is num ? '$c'.trim() : '';
      if (s.isNotEmpty) return s;
    }
    return '';
  }

  @override
  bool operator ==(Object other) => other is ClientPhoneGate && other.visible == visible && other.reason == reason;

  @override
  int get hashCode => Object.hash(visible, reason);
}
