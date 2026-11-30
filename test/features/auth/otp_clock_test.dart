import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';

void main() {
  final now = DateTime(2026, 11, 13, 12);

  test('issued: 60 s resend by default, the server wait replaces it', () {
    final a = OtpClock.issued(expiresAt: now.add(const Duration(minutes: 2)), resendWaitSec: 0, now: now);
    expect(a.resendIn(now), 60);
    expect(a.expiresIn(now), 120);
    expect(a.blockedIn(now), 0);
    final b = OtpClock.issued(expiresAt: null, resendWaitSec: 30, now: now);
    expect(b.resendIn(now), 30);
    expect(b.isExpired(now), isFalse);
  });

  test('cooldown, block and expire', () {
    final c = OtpClock.issued(expiresAt: now.add(const Duration(minutes: 2)), resendWaitSec: 0, now: now);
    expect(c.cooldown(90, now).resendIn(now), 90);
    final blocked = c.block(900, now);
    expect(blocked.blockedIn(now), 900);
    expect(blocked.isExpired(now), isFalse);
    final expired = c.expire(now);
    expect(expired.isExpired(now), isTrue);
    expect(expired.resendIn(now), 60);
    // Muddati yo'q (TOTP) challenge ham "tugadi" deb belgilanadi.
    expect(const OtpClock().expire(now).isExpired(now), isTrue);
  });

  test('sent code expiry is capped at 2 minutes; TOTP has none unless the server says', () {
    final sent = OtpChallenge.fromJson({'verification_id': 'x', 'expires_in': 600});
    final at = OtpClock.sentCodeExpiry(sent);
    expect(at.difference(DateTime.now()).inSeconds, inInclusiveRange(118, 120));
    final totp = OtpChallenge.fromJson({'verification_id': 'x'});
    expect(OtpClock.totpExpiry(totp), isNull);
    final totpTimed = OtpChallenge.fromJson({'verification_id': 'x', 'expires_in': 3000});
    expect(OtpClock.totpExpiry(totpTimed)!.difference(DateTime.now()).inSeconds, inInclusiveRange(598, 600));
  });

  test('server resend wait from seconds or a timestamp', () {
    expect(OtpClock.serverResendWait(OtpChallenge.fromJson({'verification_id': 'x', 'resend_in': 20}), now), 20);
    final at = OtpChallenge.fromJson({
      'verification_id': 'x',
      'resend_available_at': now.add(const Duration(seconds: 42)).toUtc().toIso8601String(),
    });
    expect(OtpClock.serverResendWait(at, now), 42);
    expect(OtpClock.serverResendWait(OtpChallenge.fromJson({'verification_id': 'x'}), now), 0);
  });
}
