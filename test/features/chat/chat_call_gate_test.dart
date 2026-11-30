// Chatdagi qo'ng'iroq darvozasi (2026-11-21 backend, MOBILE §2 va §6):
// - tashqi advokat (`meetings.manage` yo'q) — qo'ng'iroq tugmalari faqat
//   to'langan, faol buyurtma xonasida (buyurtma qulfi: `CallGate.ok`);
// - SOS daqiqalari tugagan (402 `feature_limit_exhausted`) — yangilanish sanasi
//   bilan xabar, tugmalar yashirilmaydi (rad etilgan xona emas);
// - kodli rad etish (`external_seller_*`) — aniq sabab, umumiy xabar emas.
//
// Tarmoq yo'q: repozitoriy va socketlar soxta.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

/// Qo'ng'iroq yaratish [startError] bilan tugaydi (berilsa).
class _Repo extends FakeChatRepository {
  Object? startError;
  int starts = 0;

  @override
  Future<ChatCall> startCall(
    String roomId, {
    required bool video,
    required String title,
    List<String> invite = const [],
  }) async {
    starts++;
    final e = startError;
    if (e != null) throw e;
    return ChatCall.fromJson({
      'id': 'new-1',
      'room_id': roomId,
      'caller_user_id': 'me',
      'call_type': video ? 'video' : 'audio',
      'status': 'ringing',
      'livekit_url': 'wss://lk.test',
      'livekit_room': 'lk-room',
      'livekit_token': 'tok',
    });
  }
}

/// Buyurtma xonasi (`order_id`): mijoz va advokat.
SecureRoom _orderRoom() => SecureRoom.fromJson({
  'id': 'r1',
  'status': 'active',
  'order_id': 'o1',
  'participants': [
    {'user_id': 'me', 'name': 'Men', 'role': 'advokat'},
    {'user_id': 'u2', 'name': 'Aziz Karimov', 'role': 'client'},
  ],
});

/// To'langan, faol buyurtma (`can_create_call`) — qo'ng'iroq mumkin.
final _paid = ChatOrderLock.fromOrder(const {
  'id': 'o1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'secure_chat_room_id': 'r1',
  'can_create_call': true,
});

void main() {
  late _Repo repo;
  late FakeWs ws;

  List<Override> overrides({String role = 'advokat', List<String> permissions = const []}) => [
    sessionProvider.overrideWith(() => FakeSession(signedIn(role: role, permissions: permissions))),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
  ];

  Widget app({String role = 'advokat', List<String> permissions = const []}) => appHarness(
    const ChatRoomScreen(roomId: 'r1'),
    overrides: overrides(role: role, permissions: permissions),
  );

  AppLocalizations l10n(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(ChatRoomScreen)));

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(ChatRoomScreen)));

  setUp(() {
    repo = _Repo()..roomList = [_orderRoom()];
    ws = FakeWs();
  });

  group('external lawyer (MOBILE §6)', () {
    testWidgets('call buttons in a paid, active order room — without meetings.manage', (tester) async {
      repo.lock = _paid;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final l = l10n(tester);
      expect(find.byTooltip(l.chatAudioCall), findsOneWidget);
      expect(find.byTooltip(l.chatVideoCall), findsOneWidget);
      expect(repo.lockLoads, ['o1']);
    });

    // 2026-11-23 (egasi): mijoz bilan chatda qo'ng'iroq belgilari doim turadi — ilova o'zi "buyurtma kerak" deb
    // to'xtatmaydi, backend hal qiladi (MOBILE §6). Faqat chat yopilganda (yakunlangan buyurtma) belgilar yo'q;
    // qaytarilgan buyurtmada chat ochiq — belgilar turadi, backend rad etsa sababini aytadi.
    testWidgets('call icons stay while the chat is open (the backend decides); none once the chat is closed', (
      tester,
    ) async {
      for (final (order, shown) in const [
        ({'id': 'o1', 'status': 'in_progress', 'payment_status': 'pending', 'can_start_chat': true}, true),
        ({'id': 'o1', 'status': 'completed', 'payment_status': 'paid', 'secure_chat_room_id': 'r1'}, false),
        ({'id': 'o1', 'status': 'refunded', 'payment_status': 'paid', 'secure_chat_room_id': 'r1'}, true),
        (
          {
            'id': 'o1',
            'status': 'in_progress',
            'payment_status': 'paid',
            'secure_chat_room_id': 'r1',
            'can_create_call': false,
          },
          true,
        ),
      ]) {
        repo.lock = ChatOrderLock.fromOrder(order);
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        final l = l10n(tester);
        expect(find.byTooltip(l.chatAudioCall), shown ? findsOneWidget : findsNothing, reason: '$order');
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a code refusal shows its reason; the chat keeps the icons, the order page hides them', (tester) async {
      repo
        ..lock = _paid
        ..startError = ApiError.fromResponse(403, {
          'detail': {'code': 'external_seller_call_requires_paid_order'},
        });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final l = l10n(tester);
      await tester.tap(find.byTooltip(l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(find.text(l.commonErrCallNeedsActiveOrder), findsOneWidget);
      expect(find.text(l.chatCallFailed), findsNothing);
      expect(
        find.byTooltip(l.chatAudioCall),
        findsOneWidget,
        reason: '2026-11-23: the icons stay, the backend decides',
      );
      expect(container(tester).read(callRefusalsProvider), contains('r1'));
    });

    testWidgets('"only this order\'s client" (invite refused) keeps the buttons; the reason is shown', (tester) async {
      repo
        ..lock = _paid
        ..startError = ApiError.fromResponse(403, {'code': 'external_seller_invite_forbidden'});
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final l = l10n(tester);
      await tester.tap(find.byTooltip(l.chatVideoCall));
      await tester.pumpAndSettle();
      expect(find.text(l.commonErrInviteOrderClientOnly), findsOneWidget);
      expect(find.byTooltip(l.chatVideoCall), findsOneWidget, reason: 'calls with the client are still possible');
      expect(container(tester).read(callRefusalsProvider), isEmpty);
    });
  });

  group('402 — the feature is not enabled', () {
    testWidgets('a calm neutral line, no other message', (tester) async {
      repo.startError = ApiError.fromResponse(402, {
        'detail': {'code': 'feature_limit_exhausted', 'feature_key': 'sos_call_minutes', 'remaining_seconds': 0},
      });
      await tester.pumpWidget(app(role: 'client', permissions: const ['meetings.manage']));
      await tester.pumpAndSettle();
      final l = l10n(tester);
      await tester.tap(find.byTooltip(l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(find.text(l.commonFeatureUnavailable), findsOneWidget);
      expect(find.text(l.chatCallFailed), findsNothing);
      expect(repo.starts, 1);
    });

    testWidgets('another error — the usual message', (tester) async {
      repo.startError = ApiError(500);
      await tester.pumpWidget(app(role: 'client', permissions: const ['meetings.manage']));
      await tester.pumpAndSettle();
      final l = l10n(tester);
      await tester.tap(find.byTooltip(l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(find.text(l.chatCallFailed), findsOneWidget);
    });
  });
}
