import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `POST /auth/password/verify {verification_id, code}` javobi (2026-11-23):
/// `{valid, reset_token, expires_at}`. Kod ishlatib yuborilmaydi — yangi parol
/// `reset_token` bilan saqlanadi (u 10 daqiqa amal qiladi).
///
/// Ruxsat faqat xotirada turadi, log qilinmaydi ([toString] uni chiqarmaydi).
class ResetCodeCheck {
  const ResetCodeCheck({required this.valid, required this.resetToken, this.expiresAt});

  final bool valid;

  /// Bir martalik ruxsat (bo'sh — kelmadi).
  final String resetToken;

  /// Ruxsat muddati (null — server aytmadi).
  final DateTime? expiresAt;

  /// Kod to'g'ri va ruxsat keldi.
  bool get usable => valid && resetToken.isNotEmpty;

  factory ResetCodeCheck.fromJson(Map<String, dynamic> j) => ResetCodeCheck(
    valid: j['valid'] == true,
    resetToken: str(j['reset_token']).trim(),
    expiresAt: dateOf(j['expires_at']),
  );

  @override
  String toString() => 'ResetCodeCheck(valid: $valid)';
}
