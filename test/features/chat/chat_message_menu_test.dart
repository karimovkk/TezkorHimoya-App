import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

/// Xabar ustida bosib turish (ko'tarilgan pufakcha va menyu), "faqat o'zimda o'chirish" va
/// chapga surib javob berish — Telegram'dagidek (2026-11-26).
/// Xabar amallari serverda (MD 2026-11-26 §12–13).
class _Repo extends FakeChatRepository {
  final deletes = <(String, bool)>[];
  final edits = <(String, String)>[];
  final reacts = <(String, String, bool)>[];

  @override
  Future<void> deleteMessage(String roomId, String messageId, {required bool everyone}) async =>
      deletes.add((messageId, everyone));

  @override
  Future<SecureMessage> editMessage(String roomId, String messageId, String content) async {
    edits.add((messageId, content));
    return SecureMessage.fromJson({
      'id': messageId,
      'sender_user_id': 'me',
      'content': content,
      'edited_at': '2026-11-26T12:00:00Z',
      'can_edit': true,
      'can_delete_for_everyone': true,
    });
  }

  @override
  Future<List<MessageReaction>?> react(String roomId, String messageId, String emoji, {required bool add}) async {
    reacts.add((messageId, emoji, add));
    return null;
  }

  @override
  Future<List<String>> allowedReactions() async => const ['👍', '❤️'];
}

void main() {
  late _Repo repo;
  final now = DateTime.now().toUtc();

  setUp(() {
    repo = _Repo()
      ..roomList = [
        SecureRoom.fromJson({
          'id': 'r2',
          'status': 'active',
          'participants': [
            {'user_id': 'me', 'name': 'Men', 'role': 'client'},
            {'user_id': 'u3', 'name': 'Bobur Aliyev', 'role': 'yurist'},
          ],
        }),
        SecureRoom.fromJson({
          'id': 'r1',
          'status': 'active',
          'participants': [
            {'user_id': 'me', 'name': 'Men', 'role': 'client'},
            {'user_id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
          ],
        }),
      ]
      ..history = [
        SecureMessage.fromJson({
          'id': 'h1',
          'sender_user_id': 'u2',
          'content': 'Shartnomani yuboring',
          'created_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
        }),
        SecureMessage.fromJson({
          'id': 'h2',
          'sender_user_id': 'me',
          'content': 'Hozir yuboraman',
          'can_edit': true,
          'can_delete_for_everyone': true,
          'created_at': now.subtract(const Duration(minutes: 2)).toIso8601String(),
        }),
      ];
  });

  Widget app() => appHarness(
    const ChatRoomScreen(roomId: 'r1'),
    overrides: [
      sessionProvider.overrideWith(() => FakeSession(signedIn())),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
    ],
  );

  testWidgets('long press → menu; "Faqat o\'zimda o\'chirish" hides the message after confirming', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Shartnomani yuboring'));
    await tester.pumpAndSettle();
    expect(find.text('Javob berish'), findsOneWidget);
    expect(find.text('Nusxa olish'), findsOneWidget);
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    expect(find.text('Xabarni o\'chirasizmi?'), findsOneWidget);
    expect(find.text("Hamma uchun o'chirish"), findsNothing, reason: 'suhbatdoshniki — faqat o\'zimda');
    await tester.tap(find.text("Faqat o'zimda o'chirish"));
    await tester.pumpAndSettle();
    expect(repo.deletes, [('h1', false)]);
    expect(find.text('Shartnomani yuboring'), findsNothing);
    expect(find.text('Hozir yuboraman'), findsOneWidget);
  });

  testWidgets('swipe a message left → reply strip', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final g = await tester.startGesture(tester.getCenter(find.text('Shartnomani yuboring')));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('ga javob'), findsOneWidget);
  });

  testWidgets('pin a message: bar on top with its text; × unpins', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Shartnomani yuboring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xabarni qadash'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-pinned-bar')), findsOneWidget);
    expect(find.text('Qadalgan xabar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-pinned-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-pinned-bar')), findsNothing);
  });

  testWidgets('select several messages → delete for me hides both', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Shartnomani yuboring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tanlash'));
    await tester.pumpAndSettle();
    expect(find.text('1 ta xabar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-pick-h2')));
    await tester.pumpAndSettle();
    expect(find.text('2 ta xabar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-pick-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Faqat o'zimda o'chirish"));
    await tester.pumpAndSettle();
    expect(repo.deletes.map((d) => d.$1).toSet(), {'h1', 'h2'});
    expect(find.text('Shartnomani yuboring'), findsNothing);
    expect(find.text('Hozir yuboraman'), findsNothing);
    expect(find.textContaining('ta xabar'), findsNothing, reason: 'selection mode left');
  });

  testWidgets('forward a text message to another chat', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Shartnomani yuboring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boshqa chatga yuborish'));
    await tester.pumpAndSettle();
    expect(find.text('Qaysi chatga yuborasiz?'), findsOneWidget);
    await tester.tap(find.text('Bobur Aliyev'));
    await tester.pumpAndSettle();
    expect(repo.restTexts, ['Shartnomani yuboring']);
    expect(find.text('Xabar yuborildi'), findsOneWidget);
  });

  testWidgets('own message: edit in the composer → "tahrirlangan"; delete for everyone → placeholder', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Hozir yuboraman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahrirlash'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-edit-strip')), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ertaga yuboraman');
    await tester.pump();
    await tester.tap(find.byTooltip('Yuborish'));
    await tester.pumpAndSettle();
    expect(repo.edits, [('h2', 'Ertaga yuboraman')]);
    expect(find.text('Ertaga yuboraman'), findsOneWidget);
    expect(find.textContaining('tahrirlangan'), findsWidgets);

    await tester.longPress(find.text('Ertaga yuboraman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Hamma uchun o'chirish"));
    await tester.pumpAndSettle();
    expect(repo.deletes, [('h2', true)]);
    // Pufakcha o'rnida va qisqa xabarda.
    expect(
      find.descendant(of: find.byType(ChatMessageBubble), matching: find.text("Xabar o'chirildi")),
      findsOneWidget,
    );
  });

  testWidgets('reaction from the menu bar shows a chip; tapping the chip removes it', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Shartnomani yuboring'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-react-👍')));
    await tester.pumpAndSettle();
    expect(repo.reacts, [('h1', '👍', true)]);
    expect(find.text('👍 1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-reaction-👍')));
    await tester.pumpAndSettle();
    expect(repo.reacts.last, ('h1', '👍', false));
    expect(find.text('👍 1'), findsNothing);
  });
}
