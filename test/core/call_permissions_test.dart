import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Qo'ng'iroq boshlash va «Uchrashuvlar» bo'limi huquqlari (web `canMakeCalls`,
/// `PortalShell.PENDING_ALLOWED`).
SessionState _s({
  String role = 'advokat',
  List<String> permissions = const [],
  List<String> roles = const [],
  String status = 'active',
  Map<String, dynamic>? cabinet,
  bool signedIn = true,
}) => SessionState(
  status: signedIn ? AuthStatus.signedIn : AuthStatus.signedOut,
  user: AppUser.fromJson({
    'id': 'u-1',
    'role': role,
    'roles': roles,
    'permissions': permissions,
    'account_status': status,
  }),
  seller: cabinet == null ? null : SellerAccess.fromJson(cabinet),
);

Map<String, dynamic> _cabinet({bool limited = false, bool? calls}) => {
  'limited_access': limited,
  'available_actions': {'calls': ?calls},
};

void main() {
  group('canStartCallsFor (unchanged chat rule)', () {
    test('meetings.manage or a call-center role is required', () {
      expect(canStartCallsFor(_s(role: 'client')), isFalse);
      expect(canStartCallsFor(_s(role: 'client', permissions: ['meetings.manage'])), isTrue);
      expect(canStartCallsFor(_s(role: 'call_center')), isTrue);
      expect(canStartCallsFor(_s(role: 'manager', roles: ['call_center_lawyer'])), isTrue);
      expect(canStartCallsFor(_s(role: 'admin', permissions: ['*'])), isTrue);
      expect(canStartCallsFor(_s(permissions: ['meetings.manage'], signedIn: false)), isFalse);
    });

    test('a seller also needs the cabinet calls action (or, before it loads, a verified account)', () {
      const p = ['meetings.manage'];
      expect(canStartCallsFor(_s(permissions: p, cabinet: _cabinet(calls: true))), isTrue);
      expect(canStartCallsFor(_s(permissions: p, cabinet: _cabinet(calls: false))), isFalse);
      expect(canStartCallsFor(_s(permissions: p, cabinet: _cabinet(limited: true))), isFalse);
      expect(canStartCallsFor(_s(permissions: p)), isTrue, reason: 'cabinet not loaded, account active');
      expect(canStartCallsFor(_s(permissions: p, status: 'pending')), isFalse);
      expect(canStartCallsFor(_s(cabinet: _cabinet(calls: true))), isFalse, reason: 'no meetings.manage');
    });
  });

  group('meetingsOpenFor', () {
    test('verified sellers with meetings.manage or the cabinet calls action', () {
      expect(meetingsOpenFor(_s(cabinet: _cabinet(calls: true))), isTrue);
      expect(meetingsOpenFor(_s(role: 'yurist', cabinet: _cabinet(calls: true))), isTrue);
      expect(meetingsOpenFor(_s(permissions: ['meetings.manage'], cabinet: _cabinet(calls: false))), isTrue);
      expect(meetingsOpenFor(_s(cabinet: _cabinet(calls: false))), isFalse);
      expect(meetingsOpenFor(_s()), isTrue, reason: 'cabinet not loaded yet, account active');
    });

    test('closed for an unverified seller, a client, staff and a signed-out session', () {
      expect(meetingsOpenFor(_s(permissions: ['meetings.manage'], cabinet: _cabinet(limited: true))), isFalse);
      expect(meetingsOpenFor(_s(permissions: ['meetings.manage'], status: 'pending')), isFalse);
      expect(meetingsOpenFor(_s(role: 'client', permissions: ['meetings.manage'])), isFalse);
      expect(meetingsOpenFor(_s(role: 'call_center', permissions: ['meetings.manage'])), isFalse);
      expect(meetingsOpenFor(_s(cabinet: _cabinet(calls: true), signedIn: false)), isFalse);
    });
  });
}
