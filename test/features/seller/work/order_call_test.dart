import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_call_flags.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_call_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_call_buttons.dart';

import '../../../helpers/app_harness.dart';
import 'work_fakes.dart';

// Buyurtmadan mijozga audio/video qo'ng'iroq (2026-11-23, web bilan
// tenglik): bayroqlar (`can_create_call`, `calls_allowed`, `allowed_call_types`,
// `calls_enabled`, `calls_disabled`, `contact_unlocked`, xona,
// `call_create_url`), `POST /secure-chats/{room}/calls` (mijoz taklif
// qilinadi) va qo'ng'iroq ekrani; 403 — shu buyurtmada tugmalar yo'q;
// to'lovgacha — qulf izohi.

final _l = lookupAppLocalizations(const Locale('uz'));

Map<String, dynamic> _order(Map<String, dynamic> extra) => {
  'id': 'o1',
  'work_id': 'MP-1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Ekspertiza',
  'client': {'id': 'c-1', 'name': 'Karimova Dilnoza'},
  'started_at': '2026-11-20T07:00:00Z',
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
  ...extra,
};

/// Xabarlari yopiq advokat (`secure_chat` yopiq).
class _ChatsClosed extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat', 'name': 'A'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson(const {'hidden_page_ids': <String>[]})),
    seller: SellerAccess.fromJson(const {
      'limited_access': false,
      'available_actions': {'secure_chat': false, 'accept_orders': true},
    }),
  );
}

void main() {
  group('call flags (web normMarketOrder)', () {
    // (bayroqlar, canCreateCall, callsAllowed, turlar)
    final table = <(Map<String, dynamic>, bool, bool, List<String>)>[
      (const {'can_create_call': true}, true, true, ['audio', 'video']),
      (const {'can_create_call': false, 'calls_allowed': true}, false, true, ['audio', 'video']),
      (const {'calls_enabled': true}, true, true, ['audio', 'video']),
      (
        const {
          'allowed_call_types': ['VIDEO'],
        },
        true,
        true,
        ['video'],
      ),
      (const {'allowed_call_types': <String>[]}, false, false, ['audio', 'video']),
      (
        const {
          'calls_allowed': ['audio'],
        },
        true,
        true,
        ['audio'],
      ),
      (const {'can_create_call': true, 'calls_disabled': true}, true, false, ['audio', 'video']),
      (
        const {
          'can_create_call': true,
          'chat_state': {'calls_allowed': false},
        },
        true,
        false,
        ['audio', 'video'],
      ),
      (
        const {
          'can_create_call': true,
          'details': {'calls_allowed': false},
        },
        true,
        false,
        ['audio', 'video'],
      ),
      (const {'can_create_call': true, 'contact_unlocked': false}, false, true, ['audio', 'video']),
      (const {'can_create_call': true, 'call_create_url': ''}, false, true, ['audio', 'video']),
      (
        const {'can_create_call': true, 'call_create_url': '/secure-chats/room-1/calls'},
        true,
        true,
        ['audio', 'video'],
      ),
      (const <String, dynamic>{}, false, true, ['audio', 'video']),
    ];
    for (final (extra, create, allowed, types) in table) {
      test('$extra', () {
        final f = SellerOrder.fromJson(_order(extra)).callFlags;
        expect((f.canCreateCall, f.callsAllowed), (create, allowed));
        expect(f.types, types);
      });
    }

    test('no room — no calls; a closed order is not allowed by default', () {
      expect(
        SellerOrder.fromJson(_order(const {'secure_chat_room_id': '', 'can_create_call': true}))
            .callFlags
            .canCreateCall,
        isFalse,
      );
      final done = SellerOrder.fromJson(_order(const {'status': 'completed'})).callFlags;
      expect(done.callsAllowed, isFalse);
      expect(done.explicit, isFalse);
      expect(OrderCallFlags.kinds, ['audio', 'video']);
    });
  });

  group('OrderCalls.viewOf', () {
    SellerOrder o(Map<String, dynamic> extra) => SellerOrder.fromJson(_order({'can_create_call': true, ...extra}));

    test('buttons, the lock before confirmation, or nothing', () {
      expect(OrderCalls.viewOf(o(const {})), OrderCallView.buttons);
      expect(OrderCalls.viewOf(o(const {}), refused: true), OrderCallView.none, reason: '403 on this order');
      expect(OrderCalls.viewOf(o(const {}), chatLocked: true), OrderCallView.none);
      expect(OrderCalls.viewOf(o(const {'status': 'completed'})), OrderCallView.none, reason: 'closed');
      expect(OrderCalls.viewOf(o(const {'status': 'cancelled'})), OrderCallView.none);
      final waiting = o(const {'status': 'pending', 'payment_status': 'pending', 'contact_unlocked': false});
      expect(OrderCalls.viewOf(waiting), OrderCallView.notYet);
      expect(OrderCalls.viewOf(o(const {'can_create_call': false})), OrderCallView.none, reason: 'ready, switched off');
    });
  });

  group('starting a call', () {
    test('POST with the call type, a title and the client invited; the creator gets the token in the answer', () async {
      final api = FakeWorkApi({
        'POST /secure-chats/room-1/calls': (_, _) => const {
          'id': 'call-1',
          'call_type': 'video',
          'livekit_url': 'https://lk.example',
          'livekit_room': 'r1',
          'livekit_token': 'tok',
        },
      });
      final repo = workContainer(api).read(sellerOrdersRepositoryProvider);
      final s = await repo.startCall(SellerOrder.fromJson(_order(const {})), video: true, title: 'Karimova D.');
      expect(api.bodies['POST /secure-chats/room-1/calls'], {
        'call_type': 'video',
        'title': 'Ekspertiza',
        'participant_user_ids': ['c-1'],
      });
      expect((s.sessionId, s.url, s.token, s.room, s.roomId), ('call-1', 'wss://lk.example', 'tok', 'r1', 'room-1'));
      expect((s.isCaller, s.isVideo, s.title), (true, true, 'Karimova D.'));
      expect(api.count('GET /secure-chats/room-1/calls/call-1/join-token'), 0);
    });

    test('title falls back to the work number, then "Tezkor Himoya"; no token — join-token', () async {
      final api = FakeWorkApi({
        'POST /secure-chats/room-1/calls': (_, _) => const {'id': 'call-2', 'call_type': 'audio'},
        'GET /secure-chats/room-1/calls/call-2/join-token': (_, _) => const {
          'url': 'wss://lk',
          'token': 't2',
          'room': 'r2',
        },
      });
      final repo = workContainer(api).read(sellerOrdersRepositoryProvider);
      final s = await repo.startCall(
        SellerOrder.fromJson(_order(const {'service_title': ''})),
        video: false,
        title: 'Mijoz',
      );
      expect((api.bodies['POST /secure-chats/room-1/calls']! as Map)['title'], 'MP-1');
      expect((s.sessionId, s.token, s.canJoin, s.isCaller), ('call-2', 't2', true, true));
      await repo.startCall(
        SellerOrder.fromJson(_order(const {'service_title': '', 'work_id': ''})),
        video: false,
        title: 'Mijoz',
      );
      expect((api.bodies['POST /secure-chats/room-1/calls']! as Map)['title'], 'Tezkor Himoya');
    });

    test('a backend that refuses the invite list (422) still starts the call; 403 is thrown', () async {
      var first = true;
      final api = FakeWorkApi({
        'POST /secure-chats/room-1/calls': (body, _) {
          if (first) {
            first = false;
            throw ApiError(422);
          }
          return const {'id': 'call-3', 'livekit_token': 'x'};
        },
      });
      final repo = workContainer(api).read(sellerOrdersRepositoryProvider);
      await repo.startCall(SellerOrder.fromJson(_order(const {})), video: false, title: 'M');
      expect(api.count('POST /secure-chats/room-1/calls'), 2);
      expect((api.bodies['POST /secure-chats/room-1/calls']! as Map).containsKey('participant_user_ids'), isFalse);

      final refused = FakeWorkApi({'POST /secure-chats/room-1/calls': (_, _) => throw ApiError(403)});
      final r2 = workContainer(refused).read(sellerOrdersRepositoryProvider);
      await expectLater(
        r2.startCall(SellerOrder.fromJson(_order(const {})), video: false, title: 'M'),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)),
      );
      expect(refused.count('POST /secure-chats/room-1/calls'), 1, reason: 'no retry on 403');
    });

    test('a live call in the room (the client started it): joins it as a participant, no new call', () async {
      final api = FakeWorkApi({
        'GET /secure-chats/room-1/calls': (_, _) => const [
          {'id': 'call-9', 'status': 'active', 'caller_user_id': 'c-1', 'call_type': 'video'},
        ],
        'GET /secure-chats/room-1/calls/call-9/join-token': (_, _) => const {
          'livekit_url': 'https://lk.example',
          'livekit_room': 'r9',
          'livekit_token': 't9',
        },
      });
      final repo = workContainer(api).read(sellerOrdersRepositoryProvider);
      final s = await repo.startCall(SellerOrder.fromJson(_order(const {})), video: false, title: 'K', me: 'u-adv');
      expect(api.count('POST /secure-chats/room-1/calls'), 0, reason: 'no second call in the same room');
      expect((s.sessionId, s.token, s.isCaller, s.callType), ('call-9', 't9', false, 'video'));
    });

    test('my own stale call (nobody joined) is ended first, then a new one is created', () async {
      final api = FakeWorkApi({
        'GET /secure-chats/room-1/calls': (_, _) => const [
          {'id': 'old', 'status': 'ringing', 'caller_user_id': 'u-adv', 'started_at': '2020-01-01T00:00:00Z'},
        ],
        'POST /secure-chats/room-1/calls/old/end': (_, _) => const <String, dynamic>{},
        'POST /secure-chats/room-1/calls': (_, _) => const {'id': 'new', 'livekit_token': 'x'},
      });
      final repo = workContainer(api).read(sellerOrdersRepositoryProvider);
      final s = await repo.startCall(SellerOrder.fromJson(_order(const {})), video: true, title: 'K', me: 'u-adv');
      expect(api.count('POST /secure-chats/room-1/calls/old/end'), 1);
      expect((s.sessionId, s.isCaller), ('new', true));
    });
  });

  group('OrderCallButtons', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      FakeWorkApi api,
      Map<String, dynamic> json, {
      SessionController Function()? session,
    }) async {
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: OrderCallButtons(order: SellerOrder.fromJson(json)),
            ),
          ),
          overrides: workOverrides(api, session: session),
        ),
      );
      await tester.pump();
      return ProviderScope.containerOf(tester.element(find.byType(OrderCallButtons)));
    }

    testWidgets('Audio · Video: the call is created and its screen opens (caller)', (tester) async {
      final api = FakeWorkApi({
        'POST /secure-chats/room-1/calls': (_, _) => const {
          'id': 'call-1',
          'call_type': 'audio',
          'livekit_token': 'tok',
        },
      });
      final c = await pump(tester, api, _order(const {'can_create_call': true}));
      expect(find.widgetWithText(WideButton, _l.sellerOrdersCallAudio), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.sellerOrdersCallVideo), findsOneWidget);
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersCallAudio));
      await tester.pump();
      await tester.pump();
      expect(api.count('POST /secure-chats/room-1/calls'), 1);
      final active = c.read(activeCallProvider);
      expect(active, isNotNull);
      expect((active!.session.sessionId, active.session.isCaller, active.session.callType), ('call-1', true, 'audio'));
      expect(active.session.title, 'Karimova Dilnoza');
    });

    testWidgets('only the allowed type is offered, full width', (tester) async {
      await pump(
        tester,
        FakeWorkApi({}),
        _order(const {
          'can_create_call': true,
          'allowed_call_types': ['video'],
        }),
      );
      expect(find.widgetWithText(WideButton, _l.sellerOrdersCallVideo), findsOneWidget);
      expect(find.widgetWithText(WideButton, _l.sellerOrdersCallAudio), findsNothing);
    });

    testWidgets('403: the buttons go for this order and the reason is told', (tester) async {
      final api = FakeWorkApi({'POST /secure-chats/room-1/calls': (_, _) => throw ApiError(403)});
      final c = await pump(tester, api, _order(const {'can_create_call': true}));
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersCallVideo));
      await tester.pump();
      await tester.pump();
      expect(find.byType(WideButton), findsNothing);
      expect(c.read(orderCallRefusalsProvider), {'o1'});
      // Xona umumiy ro'yxatda ham — chatda ham tugma chiqmaydi.
      expect(c.read(callRefusalsProvider), {'room-1'});
      expect(find.text(_l.sellerOrdersCallRefused), findsOneWidget);
    });

    testWidgets('a room refused elsewhere (the chat) — no buttons here either', (tester) async {
      final c = await pump(tester, FakeWorkApi({}), _order(const {'can_create_call': true}));
      expect(find.byType(WideButton), findsNWidgets(2));
      c.read(callRefusalsProvider.notifier).refuse('room-1');
      await tester.pump();
      expect(find.byType(WideButton), findsNothing);
    });

    testWidgets('a server error: a short message, the buttons stay', (tester) async {
      final api = FakeWorkApi({'POST /secure-chats/room-1/calls': (_, _) => throw ApiError(502)});
      await pump(tester, api, _order(const {'can_create_call': true}));
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersCallAudio));
      await tester.pump();
      await tester.pump();
      expect(find.text(_l.sellerOrdersCallFailed), findsOneWidget);
      expect(find.byType(WideButton), findsNWidgets(2));
    });

    testWidgets('before confirmation — the lock note instead of buttons; messages closed — nothing', (tester) async {
      await pump(tester, FakeWorkApi({}), _order(const {'status': 'pending', 'payment_status': 'pending'}));
      expect(find.text(_l.sellerOrdersCallNotYet), findsOneWidget);
      expect(find.byType(WideButton), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, FakeWorkApi({}), _order(const {'can_create_call': true}), session: _ChatsClosed.new);
      expect(find.byType(WideButton), findsNothing);
      expect(find.text(_l.sellerOrdersCallNotYet), findsNothing);
    });

    testWidgets('another call is live — asked first; "back" starts nothing', (tester) async {
      final api = FakeWorkApi({
        'POST /secure-chats/room-1/calls': (_, _) => const {'id': 'call-9', 'livekit_token': 't'},
      });
      final c = await pump(tester, api, _order(const {'can_create_call': true}));
      c
          .read(activeCallProvider.notifier)
          .open(
            const CallSession(
              sessionId: 'other',
              url: 'wss://x',
              token: 't',
              room: 'r',
              callType: 'audio',
              roomId: 'room-9',
            ),
          )
          .ignore();
      await tester.pump();
      await tester.tap(find.widgetWithText(WideButton, _l.sellerOrdersCallAudio));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerOrdersCallEndTitle), findsOneWidget);
      await tester.tap(find.text(_l.commonBack).last);
      await tester.pumpAndSettle();
      expect(api.count('POST /secure-chats/room-1/calls'), 0);
      expect(c.read(activeCallProvider)!.session.sessionId, 'other');
    });
  });
}
