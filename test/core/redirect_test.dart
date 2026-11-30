import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart' show routerRefreshKey;
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

AppUser _user(String role, {String status = 'active'}) =>
    AppUser.fromJson({'id': 'u1', 'role': role, 'account_status': status, 'phone': '+998901234567'});

SessionState _signedIn(AppUser u, {RolePolicyState policy = const RolePolicyState.off(), SellerAccess? seller}) =>
    SessionState(status: AuthStatus.signedIn, user: u, policy: policy, seller: seller);

String? _go(SessionState s, String path, {bool consent = false}) =>
    appRedirect(session: s, consentRequired: consent, path: path);

void main() {
  test('intro animation keeps everyone on splash until it finishes', () {
    final client = _signedIn(_user('client'));
    expect(
      appRedirect(session: client, consentRequired: false, path: Routes.clientHome, introDone: false),
      Routes.splash,
    );
    expect(appRedirect(session: client, consentRequired: false, path: Routes.splash, introDone: false), isNull);
    expect(
      appRedirect(session: client, consentRequired: false, path: Routes.splash, introDone: true),
      Routes.clientHome,
    );
    const out = SessionState(status: AuthStatus.signedOut);
    expect(appRedirect(session: out, consentRequired: false, path: Routes.login, introDone: false), Routes.splash);
  });

  test('unknown session goes to splash', () {
    expect(_go(const SessionState(), Routes.clientHome), Routes.splash);
    expect(_go(const SessionState(), Routes.splash), isNull);
  });

  test('signed out: welcome, auth, legal, pending and guest AI are open; the rest goes to welcome', () {
    const s = SessionState(status: AuthStatus.signedOut);
    expect(Routes.welcome, '/auth');
    expect(_go(s, Routes.welcome), isNull);
    expect(_go(s, Routes.login), isNull);
    expect(_go(s, Routes.register), isNull);
    expect(_go(s, Routes.forgot), isNull);
    expect(_go(s, Routes.twoFactor), isNull);
    expect(_go(s, Routes.legal('privacy')), isNull);
    expect(_go(s, Routes.guestAi), isNull);
    expect(_go(s, Routes.pending), isNull);
    // Kirish animatsiyasidan keyin (splash) va yopiq sahifalardan — xush kelibsiz.
    expect(_go(s, Routes.splash), Routes.welcome);
    expect(_go(s, Routes.clientHome), Routes.welcome);
    expect(_go(s, Routes.cabinet), Routes.welcome);
  });

  test('signed-in users never see the welcome page', () {
    expect(_go(_signedIn(_user('client')), Routes.welcome), Routes.clientHome);
    expect(_go(_signedIn(_user('advokat')), Routes.welcome), Routes.cabinet);
    expect(_go(_signedIn(_user('call_center')), Routes.welcome), Routes.useWeb);
    expect(_go(_signedIn(_user('client')), Routes.welcome, consent: true), Routes.consents);
  });

  test('roles land on their homes', () {
    expect(_go(_signedIn(_user('client')), Routes.login), Routes.clientHome);
    expect(_go(_signedIn(_user('yurist')), Routes.splash), Routes.cabinet);
    expect(_go(_signedIn(_user('advokat_tashkiloti')), Routes.splash), Routes.cabinet);
    expect(_go(_signedIn(_user('call_center')), Routes.clientHome), Routes.useWeb);
    expect(_go(_signedIn(_user('client')), Routes.guestAi), Routes.ai);
  });

  test('consent gate blocks everything but legal pages', () {
    final s = _signedIn(_user('client'));
    expect(_go(s, Routes.clientHome, consent: true), Routes.consents);
    expect(_go(s, Routes.legal('privacy'), consent: true), isNull);
  });

  test('consent gate never blocks calls, chats or urgent help', () {
    final client = _signedIn(_user('client'));
    expect(_go(client, Routes.call, consent: true), isNull);
    expect(_go(client, Routes.incomingCall, consent: true), isNull);
    expect(_go(client, Routes.clientChat('r1'), consent: true), isNull);
    expect(_go(client, Routes.urgentNew('express_video_consultation'), consent: true), isNull);
    // Shoshilinch yordam (SOS) — web `ConsentGate` kabi rozilikni kutmaydi.
    expect(_go(client, Routes.sos, consent: true), isNull);
    final seller = _signedIn(_user('advokat'));
    expect(_go(seller, Routes.sellerChat('r1'), consent: true), isNull);
    expect(_go(seller, Routes.cabinet, consent: true), Routes.consents);
    expect(_go(seller, Routes.sos, consent: true), Routes.consents);
  });

  test('SOS is a client page', () {
    expect(Routes.sos, '/c/sos');
    expect(_go(_signedIn(_user('client')), Routes.sos), isNull);
    expect(_go(_signedIn(_user('advokat')), Routes.sos), Routes.cabinet);
    expect(_go(_signedIn(_user('yurist', status: 'pending')), Routes.sos), Routes.cabinet);
    expect(_go(const SessionState(status: AuthStatus.signedOut), Routes.sos), Routes.welcome);
  });

  test('roles cannot open each other\'s areas', () {
    expect(_go(_signedIn(_user('client')), Routes.cabinet), Routes.clientHome);
    expect(_go(_signedIn(_user('advokat')), Routes.lawyers), Routes.cabinet);
  });

  test('pending seller is limited until the cabinet says otherwise', () {
    final pending = _signedIn(_user('yurist', status: 'pending'));
    expect(_go(pending, Routes.cabinet), isNull);
    expect(_go(pending, Routes.sellerProfile), isNull);
    expect(_go(pending, Routes.services), isNull); // yurist uchun xizmatlar ochiq
    expect(_go(pending, Routes.sellerRequests), Routes.cabinet);
    final advocate = _signedIn(_user('advokat', status: 'pending'));
    // 2026-11-21: "Xizmatlarim" — pastki menyu bo'limi, qulflanmaydi: sahifa
    // tasdiqlanmagan advokatga "tasdiq kutilmoqda" ko'rinishini chizadi.
    expect(_go(advocate, Routes.services), isNull);
    expect(_go(advocate, Routes.sellerChats), Routes.cabinet);
    expect(_go(advocate, Routes.sellerUrgentList), Routes.cabinet);
    expect(_go(advocate, Routes.sellerDocumentsList), Routes.cabinet);
    // Web profil sahifasidagi panellar pending'da ham ochiq.
    expect(_go(advocate, Routes.license), isNull);
    expect(_go(advocate, Routes.experience), isNull);
    expect(_go(advocate, Routes.availability), isNull);
    expect(_go(advocate, Routes.cases), Routes.cabinet);
    // Qo'ng'iroqlar cheklangan rejimda ham ochiladi.
    expect(_go(advocate, Routes.incomingCall), isNull);
    final approved = _signedIn(
      _user('advokat', status: 'pending'),
      seller: SellerAccess.fromJson({'limited_access': false}),
    );
    expect(_go(approved, Routes.sellerRequests), isNull);
  });

  test('seller tabs (2026-11-23): home, orders, AI, my services, profile; chats are a page above the tabs', () {
    expect(Routes.sellerTabs, [
      Routes.cabinet,
      Routes.sellerRequests,
      Routes.sellerAi,
      Routes.services,
      Routes.sellerProfile,
    ]);
    for (final tab in Routes.sellerTabs) {
      expect(Routes.isTabRoot(tab), isTrue, reason: tab);
    }
    for (final page in [
      Routes.sellerChats,
      Routes.sellerChat('r1'),
      Routes.sellerUrgentList,
      Routes.sellerDocumentsList,
      Routes.sellerUrgent('u1'),
      Routes.sellerDocument('d1'),
      Routes.sellerOrder('o1'),
      Routes.cases,
      // "Vazifalarim" va ish bilan TH AI — menyu ustidagi sahifalar.
      Routes.sellerTasks,
      Routes.sellerAiAbout,
    ]) {
      expect(Routes.isTabRoot(page), isFalse, reason: page);
    }
    expect(Routes.isTabRoot(Routes.sellerRequestsAt(Routes.sectionNew)), isTrue);
    // Bitta so'rov — ro'yxat sahifasining ostida (yo'llar o'zgarmagan).
    expect(Routes.sellerUrgent('u 1'), '/s/requests/urgent/u%201');
    expect(Routes.sellerDocument('d1'), '/s/requests/documents/d1');
    final seller = _signedIn(_user('yurist'));
    expect(_go(seller, Routes.sellerChats), isNull);
    expect(_go(seller, Routes.services), isNull);
    expect(_go(seller, Routes.sellerUrgentList), isNull);
    expect(_go(seller, Routes.sellerDocumentsList), isNull);
    // Mijozga advokat sahifalari yopiq.
    expect(_go(_signedIn(_user('client')), Routes.services), Routes.clientHome);
  });

  // 2026-11-21 (INT-1): "So'ralgan hujjatlar" (mijoz), "Mijozlardan hujjatlar"
  // (advokat/yurist) va "Uchrashuv yozuvlari" (hamma rol) — menyu ustidagi sahifalar.
  test('doc requests: the client page is the client\'s, the seller page needs a verified seller', () {
    expect(Routes.requestedDocs, '/c/requested-documents');
    expect(Routes.requestedDoc('w1'), '/c/requested-documents?focus=w1');
    expect(Routes.requestedDoc('w 2'), '/c/requested-documents?focus=w+2');
    expect(Routes.requestedDoc('  '), Routes.requestedDocs);
    expect(Routes.sellerDocRequests, '/s/doc-requests');
    expect(Routes.sellerDocRequestsFor(), Routes.sellerDocRequests);
    expect(Routes.sellerDocRequestsFor(client: 'u-c'), '/s/doc-requests?client=u-c');
    expect(Routes.sellerDocRequestsFor(client: ' u-c ', focus: 'w1'), '/s/doc-requests?client=u-c&focus=w1');
    expect(Routes.sellerDocRequestsFor(focus: 'w1'), '/s/doc-requests?focus=w1');
    for (final page in [Routes.requestedDocs, Routes.requestedDoc('x'), Routes.sellerDocRequests]) {
      expect(Routes.isTabRoot(page), isFalse, reason: page);
    }

    final client = _signedIn(_user('client'));
    expect(_go(client, Routes.requestedDocs), isNull);
    expect(_go(client, Uri.parse(Routes.requestedDoc('x')).path), isNull);
    expect(_go(client, Routes.sellerDocRequests), Routes.clientHome, reason: 'a seller page');

    for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
      final seller = _signedIn(_user(role), seller: SellerAccess.fromJson({'limited_access': false}));
      expect(_go(seller, Routes.sellerDocRequests), isNull, reason: role);
      expect(_go(seller, Routes.requestedDocs), Routes.cabinet, reason: '$role: a client page');
    }
    // Tasdiqlanmagan hisob mijozdan hujjat so'ramaydi — bosh sahifaga.
    expect(_go(_signedIn(_user('advokat', status: 'pending')), Routes.sellerDocRequests), Routes.cabinet);
    expect(_go(_signedIn(_user('yurist', status: 'pending')), Routes.sellerDocRequests), Routes.cabinet);
    expect(_go(const SessionState(status: AuthStatus.signedOut), Routes.requestedDocs), Routes.welcome);
    expect(_go(client, Routes.requestedDocs, consent: true), Routes.consents);
  });

  test('meeting recordings: every signed-in role, limited sellers too; not for staff or signed-out', () {
    expect(Routes.recordings, '/recordings');
    expect(Routes.isTabRoot(Routes.recordings), isFalse);
    expect(_go(_signedIn(_user('client')), Routes.recordings), isNull);
    for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
      expect(_go(_signedIn(_user(role)), Routes.recordings), isNull, reason: role);
      expect(_go(_signedIn(_user(role, status: 'pending')), Routes.recordings), isNull, reason: '$role pending');
      expect(sellerLimitedAllows(Routes.recordings, _user(role).appRole), isTrue, reason: role);
    }
    expect(_go(_signedIn(_user('call_center')), Routes.recordings), Routes.useWeb);
    expect(_go(const SessionState(status: AuthStatus.signedOut), Routes.recordings), Routes.welcome);
    expect(_go(_signedIn(_user('client')), Routes.recordings, consent: true), Routes.consents);
  });

  // 2026-11-21 (egasi): TH AI va "Natijalarim" — tasdiqlangan advokat/yuristning
  // menyu ustidagi sahifalari; tasdiqlanmagan hisob va mijoz — bosh sahifaga.
  test('TH AI and "Natijalarim": verified sellers only; limited sellers and clients go home', () {
    expect(Routes.sellerAi, '/s/ai');
    expect(Routes.sellerAiAbout, '/s/assistant');
    expect(Routes.sellerResults, '/s/results');
    expect(Routes.sellerResultsAt('rating'), '/s/results?tab=rating');
    final ask = Uri.parse(Routes.sellerAiAsk("Muddat qachon? & 50% bo'lsa"));
    expect(ask.path, Routes.sellerAi);
    expect(ask.queryParameters['q'], "Muddat qachon? & 50% bo'lsa");
    expect(ask.queryParameters['t'], matches(RegExp(r'^\d+$')));
    // TH AI — pastki menyudagi tab (2026-11-23); ish bilan TH AI va Natijalarim — sahifalar.
    expect(Routes.isTabRoot(Routes.sellerAi), isTrue);
    for (final page in [Routes.sellerAi, Routes.sellerAiAbout, Routes.sellerResults]) {
      if (page != Routes.sellerAi) expect(Routes.isTabRoot(page), isFalse, reason: page);
      expect(sellerPageIdOf(page), isNull, reason: '$page: not a role-policy page');
      for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
        final seller = _signedIn(_user(role), seller: SellerAccess.fromJson({'limited_access': false}));
        expect(_go(seller, page), isNull, reason: '$role $page');
        expect(_go(_signedIn(_user(role, status: 'pending')), page), Routes.cabinet, reason: '$role pending $page');
        expect(sellerLimitedAllows(page, _user(role).appRole), isFalse, reason: '$role $page');
      }
      expect(_go(_signedIn(_user('client')), page), Routes.clientHome, reason: 'a seller page');
      expect(_go(const SessionState(status: AuthStatus.signedOut), page), Routes.welcome);
    }
  });

  // 2026-11-23 (web bilan tenglik): ish joyi sahifalari — menyu ustida, faqat
  // tasdiqlangan advokat/yuristga; Shablonlar — yurist, Tashkilot — advokat va siyosat.
  test('workspace pages: verified sellers only; templates — lawyer, organization — advocate and the policy', () {
    expect(Routes.sellerClients, '/s/clients');
    expect(Routes.sellerClient('a/b'), '/s/clients/a%2Fb');
    expect(Routes.sellerCalendarAt(), Routes.sellerCalendar);
    expect(
      Routes.sellerCalendarAt(day: '2026-11-25', caseId: 'c1', create: true),
      '/s/calendar?day=2026-11-25&case=c1&new=1',
    );
    expect(Routes.sellerCalendarAt(day: ' '), Routes.sellerCalendar);
    expect(Routes.sellerTasksAt(), Routes.sellerTasks);
    expect(Routes.sellerTasksAt(caseId: 'c 1', create: true, focus: 'today'), '/s/tasks?case=c+1&new=1&focus=today');
    expect(Routes.sellerFilesAt(), Routes.sellerFiles);
    expect(Routes.sellerFilesAt(folderId: 'f1', caseId: 'c1'), '/s/files?folder=f1&case=c1');
    expect(Routes.organization('o 1'), '/s/organization/o%201');

    final shared = [
      Routes.sellerClients,
      Routes.sellerClient('c1'),
      Routes.sellerCalendar,
      Routes.sellerTasks,
      Routes.sellerFiles,
      Routes.meetings,
    ];
    final all = [...shared, Routes.sellerTemplates, Routes.organizations, Routes.organization('o1')];
    final client = _signedIn(_user('client'));
    for (final page in all) {
      expect(Routes.isTabRoot(page), isFalse, reason: page);
      expect(_go(client, page), Routes.clientHome, reason: 'a seller page: $page');
      expect(_go(const SessionState(status: AuthStatus.signedOut), page), Routes.welcome, reason: page);
      for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
        expect(sellerLimitedAllows(page, _user(role).appRole), isFalse, reason: '$role $page');
        expect(_go(_signedIn(_user(role, status: 'pending')), page), Routes.cabinet, reason: '$role pending $page');
      }
    }
    SessionState verified(String role, {RolePolicyState policy = const RolePolicyState.off()}) =>
        _signedIn(_user(role), policy: policy, seller: SellerAccess.fromJson({'limited_access': false}));
    for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
      for (final page in shared) {
        expect(_go(verified(role), page), isNull, reason: '$role $page');
      }
    }
    // Shablonlar — faqat yurist.
    expect(_go(verified('yurist'), Routes.sellerTemplates), isNull);
    expect(_go(verified('advokat'), Routes.sellerTemplates), Routes.cabinet);
    expect(_go(verified('advokat_tashkiloti'), Routes.sellerTemplates), Routes.cabinet);
    // Tashkilot — advokat (egasi); oddiy advokatga siyosat yopadi, yuklanayotganda kutadi.
    expect(sellerPageIdOf(Routes.organization('o1')), PageIds.organization);
    expect(_go(verified('advokat_tashkiloti'), Routes.organizations), isNull);
    expect(_go(verified('advokat_tashkiloti'), Routes.organization('o1')), isNull);
    expect(_go(verified('yurist'), Routes.organizations), Routes.cabinet);
    final plain = RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_page_ids': [PageIds.organization],
      }),
    );
    expect(_go(verified('advokat', policy: plain), Routes.organizations), Routes.cabinet);
    expect(_go(verified('advokat', policy: const RolePolicyState.loading()), Routes.organizations), Routes.cabinet);
    // Profilni tahrirlash tasdiqlanmagan hisobga ham ochiq.
    expect(_go(_signedIn(_user('yurist', status: 'pending')), Routes.sellerProfileEdit), isNull);
  });

  test('meetings: closed without the calls right; joining an invite is open to every signed-in role', () {
    final noCalls = SellerAccess.fromJson({
      'limited_access': false,
      'available_actions': {'calls': false},
    });
    expect(_go(_signedIn(_user('advokat'), seller: noCalls), Routes.meetings), Routes.cabinet);
    final manager = AppUser.fromJson({
      ..._user('advokat').raw,
      'permissions': ['meetings.manage'],
    });
    expect(_go(_signedIn(manager, seller: noCalls), Routes.meetings), isNull);
    expect(_go(_signedIn(_user('yurist')), Routes.meetings), isNull, reason: 'cabinet not loaded: verified');

    expect(Routes.meetingJoin('r 1', 'c&2'), '/calls/join?room=r+1&call=c%262');
    final join = Uri.parse(Routes.meetingJoin('r1', 'c1'));
    expect(join.path, Routes.meetingJoinPath);
    expect((join.queryParameters['room'], join.queryParameters['call']), ('r1', 'c1'));
    for (final s in [
      _signedIn(_user('client')),
      _signedIn(_user('advokat')),
      _signedIn(_user('yurist', status: 'pending')),
      _signedIn(_user('advokat', status: 'pending')),
    ]) {
      expect(_go(s, Routes.meetingJoinPath), isNull, reason: s.user!.role);
      expect(_go(s, Routes.meetingJoinPath, consent: true), isNull, reason: '${s.user!.role}: like a call');
    }
    expect(_go(_signedIn(_user('call_center')), Routes.meetingJoinPath), Routes.useWeb);
    expect(_go(const SessionState(status: AuthStatus.signedOut), Routes.meetingJoinPath), Routes.welcome);
  });

  // 2026-11-24: «Sozlamalar» (yon menyudan) va uning ichki sahifalari — hamma kirgan rol, tasdiqlanmagan advokat ham.
  test('settings hub: every signed-in role, limited sellers too; not for staff, signed-out or before consent', () {
    expect(Routes.settings, '/settings');
    expect(Routes.isTabRoot(Routes.settings), isFalse);
    final inner = [
      Routes.settings,
      Routes.settingsProfile,
      Routes.settingsSecurity,
      Routes.settingsOtpChannel,
      Routes.settingsSessions,
      Routes.settingsLanguage,
      Routes.settingsNotifications,
      Routes.settingsLegal,
    ];
    for (final path in inner) {
      expect(path == Routes.settings || path.startsWith('${Routes.settings}/'), isTrue, reason: path);
      expect(_go(_signedIn(_user('client')), path), isNull, reason: 'client $path');
      for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
        expect(_go(_signedIn(_user(role)), path), isNull, reason: '$role $path');
        expect(_go(_signedIn(_user(role, status: 'pending')), path), isNull, reason: '$role pending $path');
        expect(sellerLimitedAllows(path, _user(role).appRole), isTrue, reason: '$role $path');
      }
    }
    // Advokat va yuristning "Shaxsiy ma'lumotlar"i — o'z profil muharriri (tasdiqlanmaganda ham ochiq).
    expect(_go(_signedIn(_user('advokat', status: 'pending')), Routes.sellerProfileEdit), isNull);
    expect(_go(_signedIn(_user('call_center')), Routes.settings), Routes.useWeb);
    expect(_go(const SessionState(status: AuthStatus.signedOut), Routes.settings), Routes.welcome);
    expect(_go(_signedIn(_user('client')), Routes.settings, consent: true), Routes.consents);
  });

  test('"Xato va takliflar": the support form with kind=feedback, open to every role (limited sellers too)', () {
    expect(Routes.supportFeedback, '/support/new?kind=feedback');
    final path = Uri.parse(Routes.supportFeedback).path;
    expect(Uri.parse(Routes.supportFeedback).queryParameters['kind'], 'feedback');
    for (final s in [
      _signedIn(_user('client')),
      _signedIn(_user('advokat')),
      _signedIn(_user('yurist', status: 'pending')),
    ]) {
      expect(_go(s, path), isNull, reason: s.user!.role);
    }
  });

  test('hidden_routes (/me/navigation): a web route prefix hides the matching app page', () {
    final policy = RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_routes': ['/portal/advocate/clients', '/uz/portal/lawyer/tasks/', 'not-a-path', '/'],
        'hidden_pages': [
          {
            'page_id': 'calendar_page',
            'routes': ['/portal/advocate/calendar?x=1'],
          },
        ],
      }),
    );
    expect(policy.policy!.hiddenRoutes, {
      '/portal/advocate/clients',
      '/portal/lawyer/tasks',
      '/portal/advocate/calendar',
    });
    expect(policy.policy!.hiddenPageIds, contains('calendar_page'));
    SessionState as(String role, RolePolicyState p) =>
        _signedIn(_user(role), policy: p, seller: SellerAccess.fromJson({'limited_access': false}));
    final advocate = as('advokat', policy);
    expect(_go(advocate, Routes.sellerClients), Routes.cabinet);
    expect(_go(advocate, Routes.sellerClient('c1')), Routes.cabinet);
    expect(_go(advocate, Routes.sellerCalendar), Routes.cabinet);
    expect(_go(advocate, Routes.sellerTasks), isNull, reason: 'a lawyer route');
    expect(_go(advocate, Routes.sellerFiles), isNull);
    final lawyer = as('yurist', policy);
    expect(_go(lawyer, Routes.sellerTasks), Routes.cabinet);
    expect(_go(lawyer, Routes.sellerClients), isNull);
    // Siyosat yuklanmaguncha yo'l bo'yicha yopilmaydi (faqat page_id li sahifalar kutadi).
    expect(_go(as('advokat', const RolePolicyState.loading()), Routes.sellerClients), isNull);
    // Buyurtmalar tabi ostidagi sahifa — tabga.
    final urgent = RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_routes': ['/portal/lawyer/urgent'],
      }),
    );
    expect(_go(as('yurist', urgent), Routes.sellerUrgent('u1')), Routes.sellerRequests);
    // Web yo'li: tab ildizlari va web'da yo'q sahifalar — null.
    expect(sellerWebPathOf(Routes.sellerClient('c1'), AppRole.advocate), '/portal/advocate/clients/c1');
    expect(sellerWebPathOf(Routes.sellerTemplates, AppRole.lawyer), '/portal/lawyer/documents');
    expect(sellerWebPathOf(Routes.sellerDocument('d1'), AppRole.lawyer), '/portal/lawyer/document-requests/d1');
    expect(sellerWebPathOf(Routes.sellerOffer('o1'), AppRole.advocate), '/portal/advocate/opportunities/o1');
    for (final p in [Routes.cabinet, Routes.sellerRequests, Routes.services, Routes.sellerProfile]) {
      expect(sellerWebPathOf(p, AppRole.advocate), isNull, reason: p);
    }
    expect(navPath('/ru/portal/advocate/clients/?a=1#b'), '/portal/advocate/clients');
    expect(navPath(''), '/');
  });

  test('old "?section=" links: urgent and documents go to their own pages, the rest stays on the tab', () {
    Uri at(String s) => Uri.parse(Routes.sellerRequestsAt(s));
    expect(sellerSectionRedirect(at(Routes.sectionUrgent)), Routes.sellerUrgentList);
    expect(sellerSectionRedirect(at(Routes.sectionDocuments)), Routes.sellerDocumentsList);
    for (final s in [
      Routes.sectionOffers,
      Routes.sectionOrders,
      Routes.sectionNew,
      Routes.sectionActive,
      Routes.sectionDone,
      'bogus',
    ]) {
      expect(sellerSectionRedirect(at(s)), isNull, reason: s);
    }
    expect(sellerSectionRedirect(Uri.parse(Routes.sellerRequests)), isNull);
    // Ichki sahifalar (ro'yxat, bitta so'rov) — o'zgarmaydi.
    expect(sellerSectionRedirect(Uri.parse('${Routes.sellerUrgentList}?section=documents')), isNull);
    expect(sellerSectionRedirect(Uri.parse(Routes.sellerOrder('o1'))), isNull);
  });

  test('role policy hides pages', () {
    final policy = RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_page_ids': ['urgent_jobs', 'lawyer_works'],
      }),
    );
    final s = _signedIn(_user('advokat'), policy: policy);
    expect(_go(s, Routes.sellerUrgent('1')), Routes.sellerRequests);
    // Ro'yxat sahifasi ham (yon menyu va bosh sahifa to'ri uni ko'rsatmaydi).
    expect(_go(s, Routes.sellerUrgentList), Routes.sellerRequests);
    expect(_go(s, Routes.sellerDocumentsList), isNull);
    expect(_go(s, Routes.cases), Routes.cabinet);
    expect(_go(s, Routes.sellerOrder('1')), isNull);
    // Siyosat yuklanayotganda rolga bog'liq sahifalar yopiq.
    final loading = _signedIn(_user('advokat'), policy: const RolePolicyState.loading());
    expect(_go(loading, Routes.sellerDocument('1')), Routes.sellerRequests);
    expect(_go(loading, Routes.sellerDocumentsList), Routes.sellerRequests);
  });

  // Router faqat yo'naltirishga ta'sir qiladigan narsa o'zgarsa yangilanadi
  // (2026-11-21): 403 dan keyingi `/auth/me`, yangi buyurtmadagi kabinet yoki
  // bir xil rol siyosati — router qayta qurilmaydi (qo'ng'iroq va boshqa
  // `push` qilingan sahifalar joyida).
  group('router refresh key', () {
    RolePolicyState policyOf(List<String> hidden, {PolicyStatus status = PolicyStatus.ready}) =>
        RolePolicyState(status, RolePolicy.fromJson({'hidden_page_ids': hidden}));
    const cabinet = {
      'limited_access': false,
      'available_actions': {'accept_orders': true, 'secure_chat': true},
    };
    final base = _signedIn(
      _user('advokat'),
      policy: policyOf(const ['urgent_jobs', 'academy']),
      seller: SellerAccess.fromJson(cabinet),
    );

    test('the same values re-read (new objects) are the same key', () {
      final again = _signedIn(
        AppUser.fromJson({..._user('advokat').raw, 'name': 'Boshqa ism'}),
        policy: policyOf(const ['academy', 'urgent_jobs']),
        seller: SellerAccess.fromJson({
          ...cabinet,
          'new_orders': [
            {'id': 'o1'},
          ],
        }),
      );
      expect(routerRefreshKey(again), routerRefreshKey(base));
      expect(routerRefreshKey(base.copyWith(notice: SessionNotice.accessChanged)), routerRefreshKey(base));
    });

    test('everything appRedirect reads changes the key', () {
      final variants = <String, SessionState>{
        'signed out': const SessionState(status: AuthStatus.signedOut),
        'another user': _signedIn(
          AppUser.fromJson({..._user('advokat').raw, 'id': 'u2'}),
          policy: base.policy,
          seller: base.seller,
        ),
        'role': _signedIn(_user('client'), policy: base.policy, seller: base.seller),
        'account status': _signedIn(
          _user('advokat', status: 'pending'),
          policy: base.policy,
          seller: base.seller,
        ),
        'limited cabinet': _signedIn(
          _user('advokat'),
          policy: base.policy,
          seller: SellerAccess.fromJson({...cabinet, 'limited_access': true}),
        ),
        'policy loading': _signedIn(_user('advokat'), policy: const RolePolicyState.loading(), seller: base.seller),
        'hidden pages': _signedIn(_user('advokat'), policy: policyOf(const ['academy']), seller: base.seller),
        'chat closed': _signedIn(
          _user('advokat'),
          policy: base.policy,
          seller: SellerAccess.fromJson({
            ...cabinet,
            'available_actions': {'accept_orders': true, 'secure_chat': false},
          }),
        ),
        'cabinet not loaded': _signedIn(_user('advokat'), policy: base.policy),
        // 2026-11-23: `hidden_routes` va "Uchrashuvlar" ruxsati ham yo'naltirishga ta'sir qiladi.
        'hidden routes': _signedIn(
          _user('advokat'),
          policy: RolePolicyState(
            PolicyStatus.ready,
            RolePolicy.fromJson({
              'hidden_page_ids': ['urgent_jobs', 'academy'],
              'hidden_routes': ['/portal/advocate/clients'],
            }),
          ),
          seller: base.seller,
        ),
        'calls closed': _signedIn(
          _user('advokat'),
          policy: base.policy,
          seller: SellerAccess.fromJson({
            ...cabinet,
            'available_actions': {'accept_orders': true, 'secure_chat': true, 'calls': false},
          }),
        ),
      };
      for (final MapEntry(:key, :value) in variants.entries) {
        expect(routerRefreshKey(value), isNot(routerRefreshKey(base)), reason: key);
      }
    });
  });
}
