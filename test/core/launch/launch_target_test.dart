import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/launch/launch_target.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

SessionState _session(
  String role, {
  List<String> hidden = const [],
  bool limited = false,
  bool secureChat = true,
  PolicyStatus policy = PolicyStatus.ready,
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'me', 'role': role, 'account_status': limited ? 'pending' : 'active'}),
  policy: RolePolicyState(policy, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: role == 'client'
      ? null
      : SellerAccess.fromJson({
          'limited_access': limited,
          'available_actions': {'accept_orders': true, 'secure_chat': secureChat},
        }),
);

LaunchDecision _open(LaunchKey key, SessionState s, {bool consent = false, String? question}) => resolveLaunch(
  LaunchRequest.open(key, source: question == null ? LaunchSource.widget : LaunchSource.intent, question: question),
  s,
  consentRequired: consent,
);

const _wait = LaunchWait();
const _ignore = LaunchIgnore();

void main() {
  group('client', () {
    final s = _session('client');

    test('tab roots are opened with go, other pages above the current one', () {
      expect(_open(LaunchKey.ai, s), const LaunchOpen(Routes.ai, push: false));
      expect(_open(LaunchKey.orders, s), const LaunchOpen(Routes.orders, push: false));
      expect(_open(LaunchKey.profile, s), const LaunchOpen(Routes.clientProfile, push: false));
      expect(_open(LaunchKey.sos, s), const LaunchOpen(Routes.sos, push: true));
      expect(_open(LaunchKey.urgent, s), const LaunchOpen(Routes.urgent, push: true));
      expect(_open(LaunchKey.chats, s), const LaunchOpen(Routes.clientChats, push: true));
    });

    test('a Siri question opens the AI tab, which asks it in a new chat', () {
      final d = _open(LaunchKey.ai, s, question: "Ishdan bo'shatishdi, nima qilay?");
      expect(d, isA<LaunchOpen>());
      final open = d as LaunchOpen;
      expect(open.push, isFalse);
      expect(open.notice, isFalse);
      final uri = Uri.parse(open.location);
      expect(uri.path, Routes.ai);
      expect(uri.queryParameters['q'], "Ishdan bo'shatishdi, nima qilay?");
    });

    test('seller-only keys land on Home with the "closed for your account" notice', () {
      for (final key in [LaunchKey.requests, LaunchKey.cases, LaunchKey.onboarding, LaunchKey.services]) {
        expect(_open(key, s), const LaunchOpen(Routes.clientHome, push: false, notice: true), reason: key.name);
      }
    });

    test('Home (widget background, unknown key) only brings the app forward — open pages stay', () {
      expect(_open(LaunchKey.home, s), _ignore);
      expect(
        resolveLaunch(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open?to=bogus'))!, s, consentRequired: false),
        _ignore,
      );
      // Rol siyosati yuklanayotgan mijoz uchun hech narsa kutmaydi.
      expect(
        _open(LaunchKey.orders, _session('client', policy: PolicyStatus.loading)),
        const LaunchOpen(Routes.orders, push: false),
      );
    });

    test('consents required: urgent help still opens, the rest waits, Home is dropped', () {
      expect(_open(LaunchKey.sos, s, consent: true), const LaunchOpen(Routes.sos, push: true));
      expect(_open(LaunchKey.urgent, s, consent: true), const LaunchOpen(Routes.urgent, push: true));
      expect(_open(LaunchKey.chats, s, consent: true), const LaunchOpen(Routes.clientChats, push: true));
      expect(_open(LaunchKey.orders, s, consent: true), _wait);
      expect(_open(LaunchKey.ai, s, consent: true), _wait);
      expect(_open(LaunchKey.ai, s, consent: true, question: 'savol'), _wait);
      expect(_open(LaunchKey.home, s, consent: true), _ignore);
    });
  });

  group('seller', () {
    test('verified yurist: own sections; client-only keys go to the cabinet with a notice', () {
      final s = _session('yurist');
      expect(_open(LaunchKey.home, s), _ignore);
      expect(_open(LaunchKey.requests, s), const LaunchOpen(Routes.sellerRequests, push: false));
      // 2026-11-21: chatlar — menyu ustidagi sahifa (`push`), "Xizmatlarim" — tab.
      expect(_open(LaunchKey.chats, s), const LaunchOpen(Routes.sellerChats, push: true));
      expect(_open(LaunchKey.services, s), const LaunchOpen(Routes.services, push: false));
      expect(_open(LaunchKey.profile, s), const LaunchOpen(Routes.sellerProfile, push: false));
      expect(_open(LaunchKey.cases, s), const LaunchOpen(Routes.cases, push: true));
      expect(_open(LaunchKey.onboarding, s), const LaunchOpen(Routes.onboarding, push: true));
      // "Buyurtmalar" — butun tab (filtrni tab o'zi tanlaydi).
      expect(_open(LaunchKey.orders, s), const LaunchOpen(Routes.sellerRequests, push: false));
      for (final key in [LaunchKey.sos, LaunchKey.ai, LaunchKey.urgent]) {
        expect(_open(key, s), const LaunchOpen(Routes.cabinet, push: false, notice: true), reason: key.name);
      }
      // Savol ham advokatga AI ochmaydi.
      expect(_open(LaunchKey.ai, s, question: 'x'), const LaunchOpen(Routes.cabinet, push: false, notice: true));
    });

    test('pages the role policy or the cabinet closes: the cabinet with a notice (no broken push)', () {
      expect(
        _open(LaunchKey.cases, _session('advokat', hidden: const [PageIds.lawyerWorks])),
        const LaunchOpen(Routes.cabinet, push: false, notice: true),
      );
      expect(
        _open(LaunchKey.chats, _session('advokat', secureChat: false)),
        const LaunchOpen(Routes.cabinet, push: false, notice: true),
      );
    });

    test('role policy still loading: a page it may open waits (no false "closed"); other reasons do not', () {
      final loading = _session('yurist', policy: PolicyStatus.loading);
      expect(_open(LaunchKey.cases, loading), _wait);
      // Siyosatga bog'liq bo'lmagan sahifalar darhol.
      expect(_open(LaunchKey.requests, loading), const LaunchOpen(Routes.sellerRequests, push: false));
      expect(_open(LaunchKey.profile, loading), const LaunchOpen(Routes.sellerProfile, push: false));
      // Yopiqligi siyosatdan emas (tasdiqlanmagan, yopiq chat) — kutilmaydi.
      expect(
        _open(LaunchKey.requests, _session('advokat', limited: true, policy: PolicyStatus.loading)),
        const LaunchOpen(Routes.cabinet, push: false, notice: true),
      );
      expect(
        _open(LaunchKey.chats, _session('advokat', secureChat: false, policy: PolicyStatus.loading)),
        const LaunchOpen(Routes.cabinet, push: false, notice: true),
      );
      // Siyosat kelib bo'lmadi (kesh ham yo'q) — avvalgidek kabinet va xabar.
      expect(
        _open(LaunchKey.cases, _session('advokat', policy: PolicyStatus.unavailable)),
        const LaunchOpen(Routes.cabinet, push: false, notice: true),
      );
    });

    test('limited (not yet verified) seller: onboarding and profile only', () {
      final s = _session('advokat', limited: true);
      expect(_open(LaunchKey.onboarding, s), const LaunchOpen(Routes.onboarding, push: true));
      expect(_open(LaunchKey.profile, s), const LaunchOpen(Routes.sellerProfile, push: false));
      // "Xizmatlarim" tabi qulflanmaydi (sahifa "tasdiq kutilmoqda" ko'rinishini chizadi).
      expect(_open(LaunchKey.services, s), const LaunchOpen(Routes.services, push: false));
      for (final key in [LaunchKey.requests, LaunchKey.chats, LaunchKey.cases, LaunchKey.orders]) {
        expect(_open(key, s), const LaunchOpen(Routes.cabinet, push: false, notice: true), reason: key.name);
      }
    });

    test('consents required: chats open (exempt), the rest waits', () {
      final s = _session('advokat');
      expect(_open(LaunchKey.chats, s, consent: true), const LaunchOpen(Routes.sellerChats, push: true));
      expect(_open(LaunchKey.requests, s, consent: true), _wait);
      expect(_open(LaunchKey.home, s, consent: true), _ignore);
    });
  });

  test('staff: nothing opens (the app shows "use the website")', () {
    final s = _session('admin');
    for (final key in LaunchKey.values) {
      expect(_open(key, s), _ignore, reason: key.name);
    }
    expect(resolveLaunch(LaunchRequest.live(Routes.supportTicket('t1')), s, consentRequired: false), _ignore);
  });

  test('not signed in (or still unknown): the request waits for the sign-in', () {
    for (final status in [AuthStatus.unknown, AuthStatus.signedOut]) {
      final s = SessionState(status: status);
      expect(_open(LaunchKey.sos, s), _wait, reason: '$status');
      expect(resolveLaunch(LaunchRequest.live(Routes.urgentRequest('u1')), s, consentRequired: false), _wait);
    }
  });

  group('Live Activity (unchanged rules)', () {
    LaunchDecision live(String route, SessionState s, {bool consent = false}) =>
        resolveLaunch(LaunchRequest.live(route), s, consentRequired: consent);

    test('an allowed page above the current one; a closed one — the tab the router shows; others — nothing', () {
      expect(
        live(Routes.urgentRequest('u-1'), _session('client')),
        const LaunchOpen('/c/urgent/requests/u-1', push: true),
      );
      expect(live(Routes.supportTicket('t-1'), _session('yurist')), const LaunchOpen('/support/t-1', push: true));
      expect(
        live(Routes.sellerOffer('of-1'), _session('advokat', hidden: const [PageIds.opportunities])),
        const LaunchOpen(Routes.sellerRequests, push: false),
      );
      expect(live(Routes.sellerOrder('mo-1'), _session('client')), const LaunchOpen(Routes.clientHome, push: false));
      // Ilovaning Live Activity sahifasi bo'lmagan yo'l — hech narsa.
      expect(live('/c/home', _session('client')), _ignore);
      expect(live('https://example.com/support/1', _session('client')), _ignore);
    });

    test('consent gate: urgent help opens, the rest is dropped (as before)', () {
      final s = _session('client');
      expect(
        live(Routes.urgentRequest('u-1'), s, consent: true),
        const LaunchOpen('/c/urgent/requests/u-1', push: true),
      );
      expect(live(Routes.supportTicket('t-1'), s, consent: true), _ignore);
    });

    test('a crafted link cannot leave the allowlist (dot segments, query, fragment)', () {
      final s = _session('client');
      for (final route in [
        '/support/../c/ai?q=x',
        '/support/%2E%2E/c/ai',
        '/support/%2e%2e/c/ai',
        '/c/urgent/requests/../../ai',
        '/support/t1?join=1',
        '/support/t1#x',
        '/support/..',
        '/support/.',
        '/support/',
        '/support/t1/',
        '/support//t1',
        '//evil/support/t1',
      ]) {
        expect(live(route, s), _ignore, reason: route);
        expect(live(route, _session('yurist')), _ignore, reason: route);
      }
      // Havoladan ham (tezkorhimoya://live?route=…).
      final uri = Uri.parse('tezkorhimoya://live').replace(queryParameters: {'route': '/support/../c/ai?q=savol'});
      expect(resolveLaunch(LaunchRequest.fromUri(uri)!, s, consentRequired: false), _ignore);
    });

    test('role policy still loading: an offer waits instead of falling back to the Requests tab', () {
      expect(live(Routes.sellerOffer('of-1'), _session('advokat', policy: PolicyStatus.loading)), _wait);
      expect(
        live(Routes.sellerOrder('mo-1'), _session('advokat', policy: PolicyStatus.loading)),
        const LaunchOpen('/s/requests/orders/mo-1', push: true),
      );
      // Boshqa rolning eski Live Activity'si — kutmaydi.
      expect(
        live(Routes.urgentRequest('u-1'), _session('advokat', policy: PolicyStatus.loading)),
        const LaunchOpen(Routes.cabinet, push: false),
      );
    });
  });

  test('launchRouteFor: unknown roles have no pages; homeOf follows the role', () {
    final staff = AppUser.fromJson(const {'id': 'x', 'role': 'call_center'});
    for (final key in LaunchKey.values) {
      expect(launchRouteFor(key, staff), isNull);
    }
    expect(homeOf(_session('client')), Routes.clientHome);
    expect(homeOf(_session('advokat_tashkiloti')), Routes.cabinet);
    // Bo'sh savol — oddiy AI sahifasi.
    expect(
      launchRouteFor(LaunchKey.ai, AppUser.fromJson(const {'id': 'c', 'role': 'client'}), question: ''),
      Routes.ai,
    );
  });
}
