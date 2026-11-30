import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_live_content.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_content.dart';

SessionState _session(String role, {List<String> hidden = const [], bool limited = false}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'me', 'role': role, 'account_status': limited ? 'pending' : 'active'}),
  policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: role == 'client'
      ? null
      : SellerAccess.fromJson({
          'limited_access': limited,
          'available_actions': {'accept_orders': true, 'secure_chat': true},
        }),
);

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final offer = CabinetOrder.fromJson(const {'id': 'of-1'});
  final marketplace = CabinetOrder.fromJson(const {'id': 'mo-1', 'source': 'marketplace'});

  test('every Live Activity the app shows opens its own page — the deadline of an offer too', () {
    final pages = [
      urgentLiveHeader(l, 'u-1').route,
      supportLiveHeader(l, 't-1').route,
      DeadlineLive.header(l, marketplace).route,
      // Navigatsiya tekshiruvi (2026-11-18): `GET /orders` taklifi ro'yxatda yo'q edi — bosish hech narsa ochmasdi.
      DeadlineLive.header(l, offer).route,
    ];
    expect(pages, [
      Routes.urgentRequest('u-1'),
      Routes.supportTicket('t-1'),
      Routes.sellerOrder('mo-1'),
      Routes.sellerOffer('of-1'),
    ]);
    for (final p in pages) {
      expect(isLiveRoute(p), isTrue, reason: p);
    }
    // Ilovaniki bo'lmagan havola ochilmaydi.
    for (final p in [
      '',
      '/c/home',
      '/s/cabinet',
      'https://example.com/support/1',
      // Ro'yxatlar (ID yo'q) va so'rovli sahifalar.
      Routes.orders,
      Routes.sellerUrgentList,
      Routes.orderRate('o-1'),
      Routes.chatFor(seller: false, roomId: 'r1'),
    ]) {
      expect(isLiveRoute(p), isFalse, reason: p);
      expect(liveRouteTarget(p, _session('client')), isNull, reason: p);
    }
  });

  test('new kinds (2026-11-21): a client order and a duty request open their own pages', () {
    expect(isLiveRoute(Routes.order('o-1')), isTrue);
    expect(isLiveRoute(Routes.sellerUrgent('u-9')), isTrue);
    expect(liveRouteTarget(Routes.order('o-1'), _session('client')), (location: '/c/orders/o-1', push: true));
    expect(liveRouteTarget(Routes.sellerUrgent('u-9'), _session('yurist')), (
      location: '/s/requests/urgent/u-9',
      push: true,
    ));
    // Oddiy advokatda Tezkor so'rovlar yopiq — "Buyurtmalar" tabi (`go`).
    expect(liveRouteTarget(Routes.sellerUrgent('u-9'), _session('advokat', hidden: const ['urgent_jobs'])), (
      location: Routes.sellerRequests,
      push: false,
    ));
    // Boshqa rolning sahifasi — o'z bosh sahifasi.
    expect(liveRouteTarget(Routes.order('o-1'), _session('advokat')), (location: Routes.cabinet, push: false));
    expect(liveRouteTarget(Routes.sellerUrgent('u-9'), _session('client')), (location: Routes.clientHome, push: false));
    // Rozilik darvozasi: buyurtma roziliklardan keyin (hech narsa ochilmaydi).
    expect(liveRouteTarget(Routes.order('o-1'), _session('client'), consentRequired: true), isNull);
  });

  test('a crafted route cannot escape the allowlist: dot segments, query, fragment, extra segments', () {
    for (final p in [
      // `Uri.parse` (va router) nuqtali bo'laklarni olib tashlaydi: /c/ai?q=… — savolni o'zi yuboradi.
      '/support/../c/ai?q=x',
      '/support/%2E%2E/c/ai',
      '/support/%2e%2e/c/ai',
      '/c/urgent/requests/../../ai',
      '/s/requests/offers/../../../c/chats/r1?join=c1',
      '/support/..',
      '/support/.',
      '/support/%2E',
      // So'rov va fragment: sahifa o'zi biror amal qilmasin (`?join=`, `?q=`).
      '/support/t1?join=1',
      '/c/urgent/requests/u1?call=1',
      '/support/t1#x',
      // Bitta ID bo'lagi.
      '/support/',
      '/support/t1/',
      '/support//t1',
      '/support/t1/messages',
      '//evil/support/t1',
      'tezkorhimoya:/support/t1',
      ' /support/t1',
      // Yangi prefikslar ham xuddi shunday qat'iy.
      '/c/orders/../ai?q=x',
      '/c/orders/%2E%2E/ai',
      '/c/orders/o1?focus=rate',
      '/c/orders/o1/',
      '/c/orders/o1#x',
      '/c/orders//o1',
      '/s/requests/urgent/../../c/ai',
      '/s/requests/urgent/u1?join=c1',
      '/s/requests/urgent/u1/chat',
      '/s/requests/urgent/%2e%2e',
    ]) {
      expect(isLiveRoute(p), isFalse, reason: p);
      expect(liveRouteTarget(p, _session('client')), isNull, reason: p);
      expect(liveRouteTarget(p, _session('advokat')), isNull, reason: p);
    }
    // Kodlangan ID (bo'shliq, "/") — bitta bo'lak, ochiladi.
    for (final id in ['a b', 'a/b', 't-1', '42']) {
      expect(isLiveRoute(Routes.supportTicket(id)), isTrue, reason: id);
    }
  });

  test('an allowed page opens above the current one (push, back stays)', () {
    expect(liveRouteTarget(Routes.sellerOffer('of-1'), _session('advokat')), (
      location: '/s/requests/offers/of-1',
      push: true,
    ));
    expect(liveRouteTarget(Routes.sellerOrder('mo-1'), _session('yurist')), (
      location: '/s/requests/orders/mo-1',
      push: true,
    ));
    expect(liveRouteTarget(Routes.urgentRequest('u-1'), _session('client')), (
      location: '/c/urgent/requests/u-1',
      push: true,
    ));
    expect(liveRouteTarget(Routes.supportTicket('t-1'), _session('client')), (location: '/support/t-1', push: true));
  });

  test('a page the account cannot open: the tab the router would show, opened with go (push would break it)', () {
    // Oddiy advokatda takliflar yopiq — "So'rovlar" tabi.
    expect(liveRouteTarget(Routes.sellerOffer('of-1'), _session('advokat', hidden: const ['opportunities'])), (
      location: Routes.sellerRequests,
      push: false,
    ));
    // Tasdiqlanmagan advokat — kabinet.
    expect(liveRouteTarget(Routes.sellerOrder('mo-1'), _session('advokat', limited: true)), (
      location: Routes.cabinet,
      push: false,
    ));
    // Boshqa rolning eski Live Activity'si (chiqishda yopiladi, lekin baribir).
    expect(liveRouteTarget(Routes.urgentRequest('u-1'), _session('advokat')), (location: Routes.cabinet, push: false));
    expect(liveRouteTarget(Routes.sellerOrder('mo-1'), _session('client')), (location: Routes.clientHome, push: false));
  });

  test('consent gate: urgent help still opens, other pages wait for the consents (nothing opens)', () {
    final s = _session('client');
    expect(liveRouteTarget(Routes.urgentRequest('u-1'), s, consentRequired: true), (
      location: Routes.urgentRequest('u-1'),
      push: true,
    ));
    expect(liveRouteTarget(Routes.supportTicket('t-1'), s, consentRequired: true), isNull);
  });
}
