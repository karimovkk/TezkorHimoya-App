import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/activity_entry.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/client_profile.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/my_review.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_settings.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/totp_setup.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/user_session.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ProfileApi(ref.watch(apiClientProvider))),
);

/// Profil ma'lumotlari: API javobi → model, so'rov tanasi → API.
class ProfileRepository {
  const ProfileRepository(this._api);

  final ProfileApi _api;

  // ── Hisob ─────────────────────────────────────────────────────────
  Future<ClientProfile> account() async => ClientProfile.fromJson(dict(await _api.getAccount()));

  /// Faqat berilgan maydonlar yuboriladi. '' — email yoki rasmni o'chiradi.
  /// [avatarUrl] faqat rasm o'zgarganda beriladi.
  Future<void> updateAccount({String? name, String? email, String? avatarUrl}) async {
    await _api.updateAccount({'name': ?name, 'email': ?email, 'avatar_url': ?avatarUrl});
  }

  // ── Onlayn holat (MD 2026-11-26 §9) ───────────────────────────────
  /// Suhbatdoshlarga onlayn holatim ko'rinadimi (maydon yo'q — ko'rinadi).
  Future<bool> presenceVisible() async => dict(await _api.presenceSettings())['presence_visible'] != false;

  Future<bool> setPresenceVisible(bool visible) async {
    final body = dict(await _api.setPresenceVisible(visible));
    return body.containsKey('presence_visible') ? body['presence_visible'] != false : visible;
  }

  // ── Himoyalangan rasm ─────────────────────────────────────────────
  /// Nisbiy yo'ldagi rasm baytlari; rasm bo'lmasa null.
  Future<Uint8List?> protectedImage(String path) async {
    final f = await _api.downloadImage(path);
    final type = (f.contentType ?? '').toLowerCase();
    if (f.bytes.isEmpty || (type.isNotEmpty && !type.startsWith('image/'))) return null;
    return Uint8List.fromList(f.bytes);
  }

  // ── Sharhlar ──────────────────────────────────────────────────────
  Future<List<ReviewTarget>> pendingReviews() async =>
      mapList(listFrom(await _api.listPendingReviews(), const ['items', 'data']), ReviewTarget.fromJson);

  Future<List<MyReview>> myReviews() async =>
      mapList(listFrom(await _api.listMyReviews(), const ['items', 'data']), MyReview.fromJson);

  /// Bo'sh izoh va yo'q ID lar yuborilmaydi (web: `undefined` maydonlar tushib qoladi).
  Future<void> submitReview({String? caseId, String? lawyerUserId, required int rating, String? comment}) async {
    final c = comment?.trim() ?? '';
    await _api.submitReview({
      'case_id': ?caseId,
      'lawyer_user_id': ?lawyerUserId,
      'rating': rating.clamp(1, 5),
      if (c.isNotEmpty) 'comment': c,
    });
  }

  // ── 2FA ───────────────────────────────────────────────────────────
  Future<OtpChallenge> start2fa() async => OtpChallenge.fromJson(await _api.start2fa());

  Future<void> verify2fa(String verificationId, String code) async => _api.verify2fa(verificationId, code);

  Future<void> disable2fa() async => _api.disable2fa();

  Future<TotpSetup> setupTotp() async => TotpSetup.fromJson(dict(await _api.setupTotp()));

  Future<void> enableTotp(String setupId, String code) async => _api.enableTotp(setupId, code);

  // ── OTP kanali ────────────────────────────────────────────────────
  Future<OtpDeliverySettings> otpDelivery() async => OtpDeliverySettings.fromJson(dict(await _api.getOtpDelivery()));

  /// [language] — backend OTP tili: `uz_latn` | `ru` | `en`.
  Future<OtpChallenge> startOtpDeliveryChange(OtpDeliveryMethod method, String language) async =>
      OtpChallenge.fromJson(await _api.startOtpDeliveryChange(method.wire, language));

  Future<void> verifyOtpDeliveryChange(String verificationId, String code) async =>
      _api.verifyOtpDeliveryChange(verificationId, code);

  // ── Sessiyalar ────────────────────────────────────────────────────
  Future<List<UserSession>> sessions() async =>
      mapList(listFrom(await _api.listSessions(), const ['items', 'data', 'sessions']), UserSession.fromJson);

  Future<void> revokeSession(String id) async => _api.revokeSession(id);

  // ── Xavfsizlik jurnali ────────────────────────────────────────────
  Future<List<ActivityEntry>> securityEvents() async => ActivityEntry.listFromBody(await _api.securityEvents());
}
