import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

SessionState _signedIn(String role, {String status = 'active'}) => SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({'id': 'u1', 'role': role, 'account_status': status}),
    );

String? _go(SessionState s, String path) => appRedirect(session: s, consentRequired: false, path: path);

void main() {
  test('support paths', () {
    expect(Routes.support, '/support');
    expect(Routes.supportNew, '/support/new');
    expect(Routes.supportTicket('a/b c'), '/support/a%2Fb%20c');
  });

  test('every signed-in role can open support', () {
    for (final role in ['client', 'yurist', 'advokat', 'advokat_tashkiloti']) {
      final s = _signedIn(role);
      expect(_go(s, Routes.support), isNull, reason: role);
      expect(_go(s, Routes.supportNew), isNull, reason: role);
      expect(_go(s, Routes.supportTicket('t1')), isNull, reason: role);
    }
  });

  test('pending (limited) sellers keep support', () {
    for (final role in ['yurist', 'advokat']) {
      final s = _signedIn(role, status: 'pending');
      expect(s.sellerLimited, isTrue);
      expect(_go(s, Routes.support), isNull, reason: role);
      expect(_go(s, Routes.supportTicket('t1')), isNull, reason: role);
      // Boshqa yopiq sahifalar yopiqligicha.
      expect(_go(s, Routes.sellerRequests), Routes.cabinet, reason: role);
    }
    expect(sellerLimitedAllows(Routes.supportNew, AppRole.advocate), isTrue);
  });

  test('signed out and staff cannot open support', () {
    const out = SessionState(status: AuthStatus.signedOut);
    expect(_go(out, Routes.support), Routes.welcome);
    expect(_go(_signedIn('call_center'), Routes.support), Routes.useWeb);
  });
}
