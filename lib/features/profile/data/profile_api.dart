import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Profil va hisob sozlamalari HTTP chaqiruvlari (faqat [ApiClient] orqali).
/// Javob JSON ko'rinishida qaytadi, modelga [ProfileRepository] aylantiradi.
///
/// Web manbasi: `law/lib/services/backend.ts` (`/clients/me`, sharhlar,
/// 2FA, OTP kanali, sessiyalar).
class ProfileApi {
  const ProfileApi(this._api);

  final ApiClient _api;

  static String _id(String id) => Uri.encodeComponent(id);

  // ── Hisob (barcha rollar) ─────────────────────────────────────────
  Future<dynamic> getAccount() => _api.get('/clients/me');

  /// Qisman yangilash: `{name?, email?, avatar_url?}`.
  Future<dynamic> updateAccount(Map<String, dynamic> patch) => _api.put('/clients/me', body: patch);

  // ── Onlayn holat (MD 2026-11-26 §9) ───────────────────────────────
  /// `{presence_visible: bool}` — hamma qurilmada bir xil.
  Future<dynamic> presenceSettings() => _api.get('/secure-chat-presence/settings');

  Future<dynamic> setPresenceVisible(bool visible) =>
      _api.patch('/secure-chat-presence/settings', body: {'presence_visible': visible});

  // ── Himoyalangan rasm ─────────────────────────────────────────────
  /// Backendning nisbiy yo'lidagi rasm (QR) — Bearer bilan.
  Future<DownloadedFile> downloadImage(String path) => _api.download(path.startsWith('/') ? path : '/$path');

  // ── Sharhlar ──────────────────────────────────────────────────────
  Future<dynamic> listPendingReviews() => _api.get('/reviews/pending');

  Future<dynamic> listMyReviews() => _api.get('/reviews/me');

  /// `{case_id?, lawyer_user_id?, rating (1-5), comment?}`.
  Future<dynamic> submitReview(Map<String, dynamic> body) => _api.post('/reviews', body: body);

  // ── 2FA ───────────────────────────────────────────────────────────
  /// Bir martalik kod bilan yoqish, 1-qadam (qayta chaqirish — qayta yuborish).
  Future<dynamic> start2fa() => _api.post('/auth/2fa/start', body: const <String, dynamic>{});

  Future<dynamic> verify2fa(String verificationId, String code) =>
      _api.post('/auth/2fa/verify', body: {'verification_id': verificationId, 'code': code});

  /// 403 — 2FA rol uchun majburiy.
  Future<dynamic> disable2fa() => _api.delete('/auth/2fa');

  Future<dynamic> setupTotp() => _api.post('/auth/2fa/totp/setup', body: const <String, dynamic>{});

  Future<dynamic> enableTotp(String setupId, String code) =>
      _api.post('/auth/2fa/totp/enable', body: {'setup_id': setupId, 'code': code});

  // ── OTP kanali ────────────────────────────────────────────────────
  Future<dynamic> getOtpDelivery() => _api.get('/auth/otp-delivery');

  /// Kod YANGI kanal orqali yuboriladi (qayta chaqirish — qayta yuborish).
  Future<dynamic> startOtpDeliveryChange(String method, String language) =>
      _api.post('/auth/otp-delivery/change/start', body: {'method': method, 'language': language});

  Future<dynamic> verifyOtpDeliveryChange(String verificationId, String code) =>
      _api.post('/auth/otp-delivery/change/verify', body: {'verification_id': verificationId, 'code': code});

  // ── Sessiyalar ────────────────────────────────────────────────────
  Future<dynamic> listSessions() => _api.get('/auth/sessions');

  Future<dynamic> revokeSession(String id) => _api.delete('/auth/sessions/${_id(id)}');

  // ── Xavfsizlik jurnali (web `AccountAudit`) ───────────────────────
  /// `GET /auth/security-events` — yangi qurilma/IP'dan kirish, kod urinishlari.
  Future<dynamic> securityEvents() => _api.get('/auth/security-events');
}
