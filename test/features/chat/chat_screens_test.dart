import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_folder_tabs.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

/// Filtr kapsulasi (ro'yxat ustidagi qatorda — xona kartalaridagi matn emas).
Finder _filter(String label) => find.descendant(of: find.byType(ChatFolderTabs<String>), matching: find.text(label));

void main() {
  late FakeChatRepository repo;
  late FakeWs ws;
  late FakeUserSocket userSocket;

  Widget app(Widget child, {SessionState? session}) => appHarness(
    child,
    overrides: [
      sessionProvider.overrideWith(() => FakeSession(session ?? signedIn())),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(userSocket),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
    ],
  );

  final now = DateTime.now().toUtc();
  SecureRoom room1({bool readOnly = false, String? orderId}) => SecureRoom.fromJson({
    'id': 'r1',
    'status': 'active',
    'read_only': readOnly,
    'order_id': ?orderId,
    'participants': [
      {'user_id': 'me', 'name': 'Men', 'role': 'client'},
      {'user_id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
    ],
    'unread_count': 2,
    'last_message': {
      'id': 'm1',
      'sender_user_id': 'u2',
      'filtered_content': 'Menga yozing: +998901234567',
      'created_at': now.toIso8601String(),
    },
  });

  setUp(() {
    repo = FakeChatRepository();
    ws = FakeWs();
    userSocket = FakeUserSocket(offlineApi());
  });

  testWidgets('ChatsScreen lists rooms with masked previews and filters', (tester) async {
    repo.roomList = [
      room1(),
      SecureRoom.fromJson({
        'id': 'r2',
        'status': 'completed',
        'participants': [
          {'user_id': 'me', 'name': 'Men'},
          {'user_id': 'u3', 'name': 'Bobur Aliyev', 'role': 'yurist'},
        ],
        'last_message': {
          'id': 'm2',
          'sender_user_id': 'me',
          'is_mine': true,
          'message_type': 'file',
          'content': 'ariza.pdf',
          'created_at': now.subtract(const Duration(days: 3)).toIso8601String(),
        },
      }),
    ];
    await tester.pumpWidget(app(const ChatsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text('Bobur Aliyev'), findsOneWidget);
    expect(find.textContaining('+998901234567'), findsNothing);
    expect(find.textContaining('•••'), findsOneWidget);
    expect(find.textContaining('Yakunlangan'), findsOneWidget);
    expect(find.textContaining('ariza.pdf'), findsOneWidget);
    // Ikkala xona ham "boshqa" turida — tur chiplari chiqmaydi.
    expect(find.textContaining('Boshqa'), findsNothing);

    await tester.enterText(find.byType(TextField), 'bobur');
    await tester.pump();
    expect(find.text('Dilnoza Rahimova'), findsNothing);
    expect(find.text('Bobur Aliyev'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    // Filtrlar — ilovaning kapsula filtri (Material ChoiceChip emas); son nom yonida.
    expect(find.byType(ChoiceChip), findsNothing);
    final bar = tester.widget<ChatFolderTabs<String>>(find.byType(ChatFolderTabs<String>));
    expect([for (final f in bar.items) (f.label, f.count)], [('Hammasi', null), ('O‘qilmagan', 1)]);
    await tester.tap(_filter('O‘qilmagan'));
    await tester.pump();
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text('Bobur Aliyev'), findsNothing);
  });

  testWidgets('ChatsScreen labels Tezkor advokat rooms and filters by kind', (tester) async {
    repo.roomList = [
      room1(),
      SecureRoom.fromJson({
        'id': 'r3',
        'order_id': 'o-7',
        'participants': [
          {'user_id': 'me', 'name': 'Men'},
          {'user_id': 'u4', 'name': 'Sardor Karimov', 'role': 'yurist'},
        ],
        'last_message_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
      }),
    ];
    repo.records = {'r1': urgentRecord(roomId: 'r1')};
    await tester.pumpWidget(app(const ChatsScreen()));
    await tester.pumpAndSettle();
    // Mijoz o'z so'rovlarini o'qiydi (`/me`), biriktirilganlarni emas.
    expect(repo.recordLoads, [(mine: true, assigned: false)]);
    expect(find.textContaining('Chat orqali konsultatsiya'), findsOneWidget);
    expect(find.textContaining('#LGT-20261112-AB12CD34'), findsOneWidget);

    final bar = tester.widget<ChatFolderTabs<String>>(find.byType(ChatFolderTabs<String>));
    expect([for (final f in bar.items) (f.label, f.count)], containsAll([('Tezkor advokat', 1), ('Buyurtmalar', 1)]));
    await tester.tap(_filter('Buyurtmalar'));
    await tester.pump();
    expect(find.text('Dilnoza Rahimova'), findsNothing);
    expect(find.text('Sardor Karimov'), findsOneWidget);

    await tester.tap(_filter('Tezkor advokat'));
    await tester.pump();
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text('Sardor Karimov'), findsNothing);

    await tester.tap(_filter('Hammasi'));
    await tester.enterText(find.byType(TextField), 'lgt-2026');
    await tester.pump();
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text('Sardor Karimov'), findsNothing);
  });

  testWidgets('ChatsScreen is closed for a pending seller and open for an active one', (tester) async {
    await tester.pumpWidget(
      app(
        const ChatsScreen(),
        session: SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson({'id': 'me', 'role': 'advokat', 'account_status': 'pending'}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Xabarlar profilingiz tasdiqlangandan keyin ochiladi.'), findsOneWidget);
    expect(repo.roomLoads, 0);
    expect(repo.recordLoads, isEmpty);

    repo = FakeChatRepository();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const ChatsScreen(), session: signedIn(role: 'yurist')));
    await tester.pumpAndSettle();
    expect(find.text('Xabarlar profilingiz tasdiqlangandan keyin ochiladi.'), findsNothing);
    expect(repo.roomLoads, 1);
  });

  testWidgets('an empty list invites a client to find a specialist (a seller gets no such button)', (tester) async {
    await tester.pumpWidget(app(const ChatsScreen()));
    await tester.pumpAndSettle();
    expect(find.text("Hozircha suhbat yo'q"), findsOneWidget);
    expect(find.text('Mutaxassis topish'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const ChatsScreen(), session: signedIn(role: 'yurist')));
    await tester.pumpAndSettle();
    expect(find.text("Hozircha suhbat yo'q"), findsOneWidget);
    expect(find.text('Mutaxassis topish'), findsNothing);
  });

  testWidgets('ChatRoomScreen shows history, masks contacts and sends over the socket', (tester) async {
    repo.roomList = [room1()];
    repo.history = [
      SecureMessage.fromJson({
        'id': 'h1',
        'sender_user_id': 'u2',
        'sender': {'id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
        'content': 'Telefonim 90 123 45 67',
        'created_at': now.subtract(const Duration(minutes: 30)).toIso8601String(),
      }),
      SecureMessage.fromJson({
        'id': 'h2',
        'sender_user_id': 'u2',
        'message_type': 'system',
        'content': 'Tezkor Advokat so‘rovi qabul qilindi',
        'created_at': now.subtract(const Duration(minutes: 20)).toIso8601String(),
      }),
      SecureMessage.fromJson({
        'id': 'h3',
        'sender_user_id': 'me',
        'message_type': 'file',
        'meta': {'file_name': 'ariza.pdf', 'download_url': '/x', 'size': 2048, 'mime_type': 'application/pdf'},
        'created_at': now.subtract(const Duration(minutes: 10)).toIso8601String(),
      }),
    ];
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    expect(find.text('Telefonim •••'), findsOneWidget);
    expect(find.text('Tizim xabari'), findsOneWidget);
    expect(find.text('ariza.pdf'), findsOneWidget);
    expect(find.text('2 KB'), findsOneWidget);
    // Oddiy (yozuvsiz) xona: yakunlash amali yo'q.
    expect(find.byTooltip('Chatni yakunlash'), findsNothing);

    ws.setOpen(true);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Rahmat, ko‘rib chiqaman');
    await tester.pump();
    await tester.tap(find.byTooltip('Yuborish'));
    await tester.pump();
    // Yozayotganda — "yozmoqda" (matnsiz), yuborilgach maydon bo'shaydi — `stop` (MD 2026-11-26 §8).
    expect(ws.sent.where((m) => m['event'] == 'typing').map((m) => m['state']), ['start', 'stop']);
    expect(ws.sent.where((m) => m['event'] != 'typing').single['content'], 'Rahmat, ko‘rib chiqaman');
    expect(find.text('Rahmat, ko‘rib chiqaman'), findsOneWidget);
    expect(find.byIcon(AppIcons.schedule), findsOneWidget);
  });

  testWidgets('scrolling past the "scroll down" mark shows the button without rebuilding the messages '
      '(iPhone 11 Pro, 2026-11-21: the whole room used to rebuild mid-scroll)', (tester) async {
    repo.roomList = [room1()];
    repo.history = [
      for (var i = 0; i < 40; i++)
        SecureMessage.fromJson({
          'id': 'h$i',
          'sender_user_id': i.isEven ? 'u2' : 'me',
          'content': 'Xabar $i: shartnoma bandlari va muddatlar haqida',
          'created_at': now.subtract(Duration(minutes: 200 - i)).toIso8601String(),
        }),
    ];
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    double down() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: find.byTooltip("So'nggi xabarlar"), matching: find.byType(AnimatedOpacity)).first,
        )
        .opacity;
    expect(down(), 0);
    // Ikkala holatda ham qurilgan pufakcha (pastdan ~7-xabar): sahifa qayta qurilsa — yangi vidjet bo'lardi.
    final bubble = find.byWidgetPredicate(
      (w) => w is ChatMessageBubble && w.entry.message.id == 'h33',
      skipOffstage: false,
    );
    final before = tester.widget<ChatMessageBubble>(bubble);
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    // Teskari tasma: 400 pt dan sal oshib (eski xabarlarga) — tugma chiqadi.
    position.jumpTo(420);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(down(), 1);
    expect(identical(tester.widget<ChatMessageBubble>(bubble), before), isTrue, reason: 'messages are not rebuilt');
    // Qaytish: tugma yo'qoladi, pufakchalar yana qayta qurilmaydi.
    position.jumpTo(380);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(down(), 0);
    expect(identical(tester.widget<ChatMessageBubble>(bubble), before), isTrue);
  });

  testWidgets('read-only room hides the composer', (tester) async {
    repo.roomList = [room1(readOnly: true)];
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    expect(
      find.text("Bu chat yopilgan. Tarixni o'qish mumkin, lekin yangi xabar, fayl va qo'ng'iroq yo'q"),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('an advocate completes an urgent chat with a summary', (tester) async {
    repo.roomList = [room1()];
    repo.records = {'r1': urgentRecord(roomId: 'r1')};
    await tester.pumpWidget(
      app(
        const ChatRoomScreen(roomId: 'r1'),
        session: signedIn(role: 'advokat'),
      ),
    );
    await tester.pumpAndSettle();
    // Advokat biriktirilganlarni o'qiydi (rol siyosati `urgent_jobs` ni yopmagan).
    expect(repo.recordLoads, [(mine: false, assigned: true)]);
    expect(find.textContaining('#LGT-20261112-AB12CD34'), findsOneWidget);
    expect(find.text('Jarayonda'), findsOneWidget);

    // Yakunlash — "⋮" oynasidagi qator (2026-11-23: sarlavhada nom siqilmasin),
    // so'ng pastki oyna (Tezkor sahifasidagi bilan bitta: ReasonSheet), Material dialog emas.
    expect(find.byTooltip('Chatni yakunlash'), findsNothing, reason: 'sarlavhada alohida tugma yo‘q');
    await tester.tap(find.byTooltip('Chat amallari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chatni yakunlash'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ReasonSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('sheet-handle')), findsNothing, reason: 'a sheet with text does not drag away');
    final summary = find.descendant(of: find.byType(ActionSheet), matching: find.byType(TextField));
    await tester.enterText(summary, '  Maslahat berildi  ');
    await tester.tap(find.widgetWithText(WideButton, 'Yakunlash'));
    await tester.pumpAndSettle();
    expect(repo.completed, [('u-1', 'Maslahat berildi')]);
    expect(find.byType(ActionSheet), findsNothing);
    expect(find.text('Chat yakunlandi. Yangi xabar yuborib bo\'lmaydi'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    // Yakunlangan chatda "⋮" da yakunlash qatori yo'q.
    await tester.tap(find.byTooltip('Chat amallari'));
    await tester.pumpAndSettle();
    expect(find.text('Chatni yakunlash'), findsNothing);
  });

  testWidgets('the client of a finished urgent chat gets the rating link', (tester) async {
    repo.roomList = [room1()];
    repo.records = {
      'r1': urgentRecord(
        roomId: 'r1',
        status: 'completed',
        clientUserId: 'me',
        extra: {
          'rating': {'available': true, 'submitted': false, 'deadline_at': '2026-11-12T10:15:00Z'},
        },
      ),
    };
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    expect(find.text('Chat yakunlandi. Yangi xabar yuborib bo\'lmaydi'), findsOneWidget);
    expect(find.text('Ishni baholang'), findsOneWidget);
    expect(find.byTooltip('Chatni yakunlash'), findsNothing);
  });

  testWidgets('an order room locked by its order is read-only from the start', (tester) async {
    repo.roomList = [room1(orderId: 'o-1')];
    repo.lock = const ChatOrderLock(chatReadOnly: true, callsAllowed: false);
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    expect(repo.lockLoads, ['o-1']);
    expect(find.text('Chat yakunlandi. Yangi xabar yuborib bo\'lmaydi'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('an open order room locks as soon as its order is completed', (tester) async {
    repo.roomList = [room1(orderId: 'o-1')];
    repo.lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
    await tester.pumpWidget(app(const ChatRoomScreen(roomId: 'r1')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    // Boshqa buyurtmaning yakuni — xona ochiq qoladi.
    userSocket.frames.add({'event': 'marketplace.order_completed', 'order_id': 'o-2'});
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    userSocket.frames.add({'event': 'marketplace.order_completed', 'order_id': 'o-1'});
    await tester.pumpAndSettle();
    expect(find.text('Chat yakunlandi. Yangi xabar yuborib bo\'lmaydi'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(repo.lockLoads, ['o-1']);
  });
}
