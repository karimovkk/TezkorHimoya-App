import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';

/// Kod soatlari: amal qilish muddati, qayta yuborish kutishi va noto'g'ri kod
/// bloki — hammasi mahalliy vaqtdagi muddatlar (null — yo'q).
///
/// Web manbasi: `law/lib/useOtpTimer.ts`, `otpExpiresAt` (`backend.ts`).
class OtpClock {
  const OtpClock({this.expiresAt, this.resendAt, this.blockedUntil});

  /// null — muddat noma'lum (TOTP, server aytmagan).
  final DateTime? expiresAt;
  final DateTime? resendAt;
  final DateTime? blockedUntil;

  /// Har yangi koddan keyin standart qayta yuborish kutishi.
  static const resendSec = 60;

  /// Yangi kod: muddat va qayta yuborish kutishi qayta boshlanadi, blok
  /// olib tashlanadi (yangi kodda urinishlar yangi). Server kutish aytgan
  /// bo'lsa — o'sha, bo'lmasa 60 soniya.
  factory OtpClock.issued({required DateTime? expiresAt, required int resendWaitSec, required DateTime now}) =>
      OtpClock(
        expiresAt: expiresAt,
        resendAt: now.add(Duration(seconds: resendWaitSec > 0 ? resendWaitSec : resendSec)),
      );

  /// Yuborilgan kod uchun soatlar ([OtpChallenge] dan).
  factory OtpClock.forChallenge(OtpChallenge c, {bool totp = false, DateTime? now}) {
    final t = now ?? DateTime.now();
    return OtpClock.issued(
      expiresAt: totp ? totpExpiry(c) : sentCodeExpiry(c),
      resendWaitSec: serverResendWait(c, t),
      now: t,
    );
  }

  /// Yuborilgan kod: server muddati (0 < x ≤ 60 daqiqa) ishlatiladi, lekin
  /// 2 daqiqadan oshmaydi; bo'lmasa 2 daqiqa.
  static DateTime sentCodeExpiry(OtpChallenge c) =>
      otpExpiry(serverExpiresAt: c.serverExpiresAt, expiresInSec: c.expiresInSec);

  /// TOTP: server muddat aytmasa taymer yo'q; aytsa — ko'pi bilan 10 daqiqa.
  static DateTime? totpExpiry(OtpChallenge c) => c.hasServerExpiry
      ? otpExpiry(serverExpiresAt: c.serverExpiresAt, expiresInSec: c.expiresInSec, cap: const Duration(minutes: 10))
      : null;

  /// Server aytgan qayta yuborish kutishi (soniya, 0 — aytilmagan; ko'pi bilan 3600).
  static int serverResendWait(OtpChallenge c, DateTime now) {
    if (c.resendAfterSec > 0) return c.resendAfterSec;
    final at = c.resendAvailableAt;
    if (at == null) return 0;
    final left = _ceilSec(at.difference(now));
    return left <= 0 ? 0 : (left > 3600 ? 3600 : left);
  }

  /// Server yangi kodni hozircha rad etdi: [sec] soniyadan keyin.
  OtpClock cooldown(int sec, DateTime now) =>
      OtpClock(expiresAt: expiresAt, resendAt: now.add(Duration(seconds: sec < 0 ? 0 : sec)), blockedUntil: blockedUntil);

  /// Juda ko'p noto'g'ri kod: [sec] soniya kod kiritib bo'lmaydi.
  OtpClock block(int sec, DateTime now) =>
      OtpClock(expiresAt: expiresAt, resendAt: resendAt, blockedUntil: now.add(Duration(seconds: sec < 0 ? 0 : sec)));

  /// Server kod muddati tugaganini aytdi.
  OtpClock expire(DateTime now) {
    final at = expiresAt;
    return OtpClock(
      expiresAt: at == null || at.isAfter(now) ? now : at,
      resendAt: resendAt,
      blockedUntil: blockedUntil,
    );
  }

  bool isExpired(DateTime now) => expiresAt != null && !expiresAt!.isAfter(now);

  /// Qolgan soniyalar (0 — tugagan yoki yo'q).
  int expiresIn(DateTime now) => _left(expiresAt, now);
  int resendIn(DateTime now) => _left(resendAt, now);
  int blockedIn(DateTime now) => _left(blockedUntil, now);

  static int _left(DateTime? at, DateTime now) {
    if (at == null) return 0;
    final s = _ceilSec(at.difference(now));
    return s < 0 ? 0 : s;
  }

  static int _ceilSec(Duration d) => (d.inMilliseconds / 1000).ceil();
}
