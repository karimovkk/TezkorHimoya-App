import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_local.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_tile.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

SecureRoom _room(String id, String name, {int unread = 0, int minutesAgo = 0}) => SecureRoom.fromJson({
  'id': id,
  'status': 'active',
  'participants': [
    {'user_id': 'me', 'name': 'Men', 'role': 'client'},
    {'user_id': 'u-$id', 'name': name, 'role': 'advokat'},
  ],
  'unread_count': unread,
  'last_message': {
    'id': 'm-$id',
    'sender_user_id': 'u-$id',
    'filtered_content': 'Salom',
    'created_at': DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)).toIso8601String(),
  },
});

void main() {
  group('ChatLocalState', () {
    test('json round trip keeps pins order, mutes, archive and hidden ids', () {
      final s = ChatLocalState(
        pinned: const ['b', 'a'],
        muted: {'a': null, 'b': DateTime.utc(2030, 1, 1)},
        archived: const {'c'},
        hidden: const {
          'a': {'m1', 'm2'},
        },
      );
      final back = ChatLocalState.fromJson(s.toJson());
      expect(back.pinned, ['b', 'a']);
      expect(back.isMuted('a', DateTime(2099)), isTrue, reason: 'forever');
      expect(back.isMuted('b', DateTime(2029)), isTrue);
      expect(back.isMuted('b', DateTime(2031)), isFalse, reason: 'expired');
      expect(back.isArchived('c'), isTrue);
      expect(back.isHidden('a', 'm2'), isTrue);
      expect(ChatLocalState.fromJson('junk'), const ChatLocalState());
    });

    test('pin limit 5; pinning unarchives; archiving unpins; forget clears', () {
      final c = ProviderContainer(overrides: [sessionProvider.overrideWith(() => FakeSession(signedIn()))]);
      addTearDown(c.dispose);
      final n = c.read(chatLocalProvider.notifier);
      n.setArchived('x', true);
      expect(n.togglePin('x'), ChatPinResult.pinned);
      expect(c.read(chatLocalProvider).isArchived('x'), isFalse);
      for (final id in ['a', 'b', 'c', 'd']) {
        n.togglePin(id);
      }
      expect(n.togglePin('e'), ChatPinResult.full);
      expect(c.read(chatLocalProvider).pinned.first, 'd', reason: 'newest pin on top');
      n.setArchived('a', true);
      expect(c.read(chatLocalProvider).isPinned('a'), isFalse);
      n.mute('b', ChatMuteFor.forever);
      n.hideMessages('b', ['m1']);
      n.forget('b');
      final s = c.read(chatLocalProvider);
      expect(s.isPinned('b') || s.muted.containsKey('b') || s.hidden.containsKey('b'), isFalse);
    });

    test('a new message takes a chat out of the archive unless it is muted', () {
      final c = ProviderContainer(overrides: [sessionProvider.overrideWith(() => FakeSession(signedIn()))]);
      addTearDown(c.dispose);
      final n = c.read(chatLocalProvider.notifier)
        ..setArchived('a', true)
        ..setArchived('b', true)
        ..mute('b', ChatMuteFor.forever)
        ..unarchiveOnMessage('a')
        ..unarchiveOnMessage('b');
      expect(c.read(chatLocalProvider).isArchived('a'), isFalse);
      expect(c.read(chatLocalProvider).isArchived('b'), isTrue);
      expect(n, isNotNull);
    });
  });

  group('server sync', () {
    test('room me-settings are parsed; server state wins on load; changes are sent', () async {
      final repo = _SyncRepo()
        ..roomList = [
          SecureRoom.fromJson({'id': 'a', 'pinned': true, 'pin_order': 1}),
          SecureRoom.fromJson({'id': 'b', 'pinned': true, 'pin_order': 0, 'muted_until': '2099-01-01T00:00:00Z'}),
          SecureRoom.fromJson({'id': 'c', 'archived': true}),
        ];
      expect(repo.roomList[1].me!.pinOrder, 0);
      final c = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(() => FakeSession(signedIn())),
          chatRepositoryProvider.overrideWithValue(repo),
          badgesProvider.overrideWith(FakeBadges.new),
          userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
        ],
      );
      addTearDown(c.dispose);
      await c.read(chatRoomsProvider.future);
      await Future<void>.delayed(Duration.zero);
      final s = c.read(chatLocalProvider);
      expect(s.pinned, ['b', 'a'], reason: 'pin_order');
      expect(s.isMuted('b', DateTime(2030)), isTrue);
      expect(s.muted['b'], isNull, reason: 'far future = forever');
      expect(s.isArchived('c'), isTrue);

      final n = c.read(chatLocalProvider.notifier)..mute('a', ChatMuteFor.hour);
      n.unmute('a');
      n.setArchived('c', false);
      await Future<void>.delayed(Duration.zero);
      expect(repo.settings.map((e) => e.$1), containsAll(['a', 'c']));
      expect(repo.settings.firstWhere((e) => e.$1 == 'a').$2.containsKey('muted_until'), isTrue);
      expect(repo.settings.lastWhere((e) => e.$1 == 'a').$2, {'muted_until': null});
      expect(repo.settings.lastWhere((e) => e.$1 == 'c').$2, {'archived': false});

      await c.read(chatRoomsProvider.notifier).markRead('a');
      expect(repo.reads, ['a'], reason: 'POST /read, no history fetch');
    });
  });

  group('ChatsScreen', () {
    late FakeChatRepository repo;
    late FakeBadges badges;

    Widget app(Widget child) => appHarness(
      child,
      overrides: [
        sessionProvider.overrideWith(() => FakeSession(signedIn())),
        badgesProvider.overrideWith(() => badges),
        userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
        chatRepositoryProvider.overrideWithValue(repo),
        chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
      ],
    );

    setUp(() {
      repo = FakeChatRepository()
        ..roomList = [
          _room('r1', 'Dilnoza Rahimova', unread: 2),
          _room('r2', 'Bobur Aliyev', minutesAgo: 5),
          _room('r3', 'Sardor Qodirov', unread: 4, minutesAgo: 10),
        ];
      badges = FakeBadges();
    });

    List<String> order(WidgetTester tester) =>
        tester.widgetList<ChatRoomTile>(find.byType(ChatRoomTile)).map((t) => t.room.id).toList();

    testWidgets('long press → lifted row and menu; Pin moves the chat to the top with a pin mark', (tester) async {
      await tester.pumpWidget(app(const ChatsScreen()));
      await tester.pumpAndSettle();
      expect(order(tester), ['r1', 'r2', 'r3']);
      await tester.longPress(find.text('Sardor Qodirov'));
      await tester.pumpAndSettle();
      for (final label in [
        "O'qilgan deb belgilash",
        'Qadash',
        'Ovozsiz qilish',
        'Arxivga',
        'Tanlash',
        "Chatni o'chirish",
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await tester.tap(find.text('Qadash'));
      await tester.pumpAndSettle();
      expect(order(tester).first, 'r3');
      expect(tester.widget<ChatRoomTile>(find.byType(ChatRoomTile).first).pinned, isTrue);
    });

    testWidgets('mute: grey badge, bell mark, not counted in the header total', (tester) async {
      await tester.pumpWidget(app(const ChatsScreen()));
      await tester.pumpAndSettle();
      expect(badges.state.chats, 6);
      await tester.longPress(find.text('Sardor Qodirov'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ovozsiz qilish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Doim'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-tile-muted')), findsOneWidget);
      expect(badges.state.chats, 2);
    });

    testWidgets('archive: chat leaves the list, "Arxiv" row appears and opens the archive; undo returns it', (
      tester,
    ) async {
      await tester.pumpWidget(app(const ChatsScreen()));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Bobur Aliyev'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arxivga'));
      await tester.pumpAndSettle();
      expect(order(tester), ['r1', 'r3']);
      expect(find.byKey(const ValueKey('chat-archive-row')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-archive-row')));
      await tester.pumpAndSettle();
      expect(order(tester), ['r2']);
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Sardor Qodirov'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arxivga'));
      await tester.pumpAndSettle();
      expect(order(tester), ['r1']);
      await tester.tap(find.text('Qaytarish'));
      await tester.pumpAndSettle();
      expect(order(tester), contains('r3'));
    });

    testWidgets('swipe left shows Mute · Delete · Archive; swipe right shows Read · Pin', (tester) async {
      await tester.pumpWidget(app(const ChatsScreen()));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Dilnoza Rahimova'), const Offset(-160, 0));
      await tester.pumpAndSettle();
      for (final id in ['mute', 'delete', 'archive']) {
        expect(find.byKey(ValueKey('chat-swipe-$id')), findsOneWidget, reason: id);
      }
      await tester.tap(find.byKey(const ValueKey('chat-swipe-archive')));
      await tester.pumpAndSettle();
      expect(order(tester), isNot(contains('r1')));

      await tester.drag(find.text('Sardor Qodirov'), const Offset(140, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-swipe-read')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-swipe-pin')), findsOneWidget);
    });

    testWidgets('select mode: several chats, bulk archive, "Tayyor" leaves the mode', (tester) async {
      await tester.pumpWidget(app(const ChatsScreen()));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Dilnoza Rahimova'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tanlash'));
      await tester.pumpAndSettle();
      expect(find.text('1 ta tanlandi'), findsOneWidget);
      await tester.tap(find.text('Bobur Aliyev'));
      await tester.pumpAndSettle();
      expect(find.text('2 ta tanlandi'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-bulk-archive')));
      await tester.pumpAndSettle();
      expect(order(tester), ['r3']);
      expect(find.textContaining('tanlandi'), findsNothing);
    });

    for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (430.0, 1.3)]) {
      testWidgets('menu and swipe fit at $width pt × $scale', (tester) async {
        tester.view.physicalSize = Size(width * 3, 900 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(app(const ChatsScreen()));
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Sardor Qodirov'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        await tester.drag(find.text('Dilnoza Rahimova'), const Offset(-200, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}

/// MD 2026-11-26 §10–11: shaxsiy sozlamalar serverda — qurilmalar orasida bir xil.
class _SyncRepo extends FakeChatRepository {
  final settings = <(String, Map<String, dynamic>)>[];
  final reads = <String>[];

  @override
  Future<void> setMeSettings(String roomId, Map<String, dynamic> body) async => settings.add((roomId, body));

  @override
  Future<int> markRead(String roomId, {String upToMessageId = ''}) async {
    reads.add(roomId);
    return 0;
  }
}
