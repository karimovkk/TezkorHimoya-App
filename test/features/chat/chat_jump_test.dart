// Iqtibosdan asl xabarga o'tish: tasma dangasa quriladi — asl xabar hali
// chizilmagan bo'lsa ro'yxat u tomonga suriladi, topilgach markazga keladi
// va 1,2 s yoritiladi ("Harakatni kamaytirish"da — so'nishsiz); tasmada yo'q
// bo'lsa tarix bir marta qayta o'qiladi, baribir yo'q — qisqa xabar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_jump.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

class _CountingRepo extends FakeChatRepository {
  int historyLoads = 0;

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    historyLoads++;
    return history;
  }
}

/// Ekrandagidek tasma: teskari ro'yxat, iqtibos — tasmadagi asl xabardan yoki o'zidagi nusxadan.
class _Thread extends ConsumerWidget {
  const _Thread();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(chatRoomProvider('r1')).value;
    if (d == null) return const SizedBox();
    final msgs = d.entries.whereType<MessageEntry>().toList();
    final byId = {for (final e in msgs) e.message.id: e.message};
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(12),
      itemCount: msgs.length,
      itemBuilder: (context, index) {
        final e = msgs[msgs.length - 1 - index];
        final m = e.message;
        final q = m.replyTo ?? (m.replyToId.isNotEmpty ? byId[m.replyToId]?.asReply() : null);
        return ChatMessageBubble(
          key: ValueKey(e.key),
          roomId: 'r1',
          entry: e,
          mine: m.senderId == 'me',
          quoteName: q == null ? null : 'Dilnoza Rahimova',
          quoteText: q?.content,
        );
      },
    );
  }
}

void main() {
  late _CountingRepo repo;

  setUp(() {
    final start = DateTime.utc(2026, 11, 23, 8);
    repo = _CountingRepo()
      ..roomList = [
        SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
      ]
      ..history = [
        for (var i = 0; i < 60; i++)
          SecureMessage.fromJson({
            'id': 'h$i',
            'sender_user_id': i.isEven ? 'u2' : 'me',
            'content': 'Xabar $i: shartnomaning bandlari, muddatlar va hujjatlar haqida batafsil izoh',
            'created_at': start.add(Duration(minutes: i)).toIso8601String(),
            if (i == 59)
              'reply_to': {'id': 'h10', 'sender_user_id': 'u2', 'content': 'Xabar 10: shartnomaning bandlari'},
            if (i == 58) 'reply_to': {'id': 'gone', 'sender_user_id': 'u2', 'content': "O'chirilgan xabar"},
          }),
      ];
  });

  List<Override> overrides() => [
    sessionProvider.overrideWith(() => FakeSession(signedIn())),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
  ];

  Future<void> frames(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Finder anchor(String id) => find.byWidgetPredicate((w) => w is ChatJumpAnchor && w.messageId == id);

  /// Langar orqasidagi yoritish (yo'q bo'lsa — 0).
  double glow(WidgetTester tester, String id) {
    final boxes = find.descendant(of: anchor(id), matching: find.byType(DecoratedBox));
    for (final e in boxes.evaluate()) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.borderRadius == null && d.color != null) return d.color!.a;
    }
    return 0;
  }

  Future<void> pump(WidgetTester tester, {bool still = false}) async {
    await tester.pumpWidget(
      appHarness(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: const Scaffold(body: _Thread()),
          ),
        ),
        overrides: overrides(),
      ),
    );
    await frames(tester);
  }

  testWidgets('tap the quote → the list runs up to the original, centres it and lights it for 1,2 s', (tester) async {
    await pump(tester);
    expect(anchor('h10'), findsNothing, reason: 'far above — not built yet');
    await tester.tap(find.text('Xabar 10: shartnomaning bandlari'));
    await frames(tester, 40);
    expect(anchor('h10').hitTestable(), findsOneWidget);
    final box = tester.getRect(anchor('h10'));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(box.center.dy, closeTo(screen.height / 2, screen.height / 3), reason: 'roughly centred');
    expect(glow(tester, 'h10'), greaterThan(0.1));
    await tester.pump(const Duration(milliseconds: 1300));
    await frames(tester, 3);
    expect(glow(tester, 'h10'), 0, reason: 'the light fades away');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduce motion: the jump and the light are instant (no fading)', (tester) async {
    await pump(tester, still: true);
    await tester.tap(find.text('Xabar 10: shartnomaning bandlari'));
    await frames(tester, 30);
    expect(anchor('h10').hitTestable(), findsOneWidget);
    expect(glow(tester, 'h10'), closeTo(0.16, 0.001));
    await tester.pump(const Duration(milliseconds: 1300));
    await frames(tester, 2);
    expect(glow(tester, 'h10'), 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('original deleted: history is read once more, then "Asl xabar topilmadi"', (tester) async {
    await pump(tester);
    expect(repo.historyLoads, 1);
    await tester.tap(find.text("O'chirilgan xabar"));
    await frames(tester, 10);
    expect(repo.historyLoads, 2);
    expect(find.text("Asl xabar topilmadi. U o'chirilgan bo'lishi mumkin"), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
