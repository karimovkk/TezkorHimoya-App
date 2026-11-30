import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xotira: har tasdiqlangan advokat/yuristga 1 GB (`GET /workspace/tree` →
/// `quota`, yoki `GET /workspace/quota`).
///
/// Web: `normQuota` (`law/lib/services/backend.ts`).
@immutable
class WorkspaceQuota {
  const WorkspaceQuota({this.quotaBytes = 0, this.usedBytes = 0, int? remainingBytes, this.limitGb = 1})
    : _remaining = remainingBytes;

  static const empty = WorkspaceQuota();

  final int quotaBytes;
  final int usedBytes;

  /// Backend bergan qolgan joy (null — bermagan).
  final int? _remaining;

  /// Chegara (GB) — `quota_bytes` kelmasa shundan hisoblanadi.
  final num limitGb;

  factory WorkspaceQuota.fromJson(Map<String, dynamic> j) {
    final gb = numOf(j['limit_gb'], 1);
    return WorkspaceQuota(
      quotaBytes: math.max(0, intOf(j['quota_bytes'])),
      usedBytes: math.max(0, intOf(j['used_bytes'])),
      remainingBytes: intOrNull(j['remaining_bytes']),
      limitGb: gb > 0 ? gb : 1,
    );
  }

  /// Chegara (bayt).
  int get totalBytes => quotaBytes > 0 ? quotaBytes : (limitGb * 1024 * 1024 * 1024).round();

  /// Qolgan joy (bayt): backend bergani (chegara ham kelgan bo'lsa), aks holda hisoblanadi.
  int get remainingBytes {
    final r = _remaining;
    if (r != null && quotaBytes > 0) return math.max(0, r);
    return math.max(0, totalBytes - usedBytes);
  }

  /// Ishlatilgan ulush (0..1).
  double get fraction => totalBytes <= 0 ? 0 : (usedBytes / totalBytes).clamp(0, 1).toDouble();

  /// Joy qolmadi — yangi fayl yuklanmaydi (413).
  bool get full => totalBytes > 0 && remainingBytes <= 0;

  /// 90 % dan ko'pi band (lekin hali to'lmagan).
  bool get almostFull => !full && fraction >= 0.9;
}
