// Sarlavhadagi "⋮" (pastki tanlash oynasi): avtomatik o'chirish (O'chiq /
// 24 soat / 7 kun / 30 kun — darhol, xatoda qaytadi, 403 — band yashiriladi)
// va chatni o'chirish (qizil tasdiq, "30 kun arxivda", xato oyna ichida,
// o'chgach chat yopiladi va ro'yxatdan olinadi).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_menu.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';
import 'chat_room_settings_test.dart' show SettingsRepo;

/// Chat sahifasi (bosh sahifa ustida ochilgan) — "⋮" sarlavhada.
class _Home extends StatelessWidget {
  const _Home({this.extra = const []});

  final List<ChatRoomMenuItem> extra;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(
                title: const Text('Dilnoza Rahimova'),
                actions: [ChatRoomMenuButton(roomId: 'r1', extra: extra)],
              ),
              body: const Center(child: Text('chat-body')),
            ),
          ),
        ),
        child: const Text('open-chat'),
      ),
    ),
  );
}

void main() {
  late SettingsRepo repo;
  setUp(() {
    repo = SettingsRepo()
      ..roomList = [
        SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
      ];
  });

  List<Override> overrides() => [
    sessionProvider.overrideWith(() => FakeSession(signedIn())),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
  ];

  Future<void> settle(WidgetTester tester, [int frames = 6]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<ProviderContainer> openChat(WidgetTester tester, {List<ChatRoomMenuItem> extra = const []}) async {
    await tester.pumpWidget(appHarness(_Home(extra: extra), overrides: overrides()));
    await settle(tester);
    await tester.tap(find.text('open-chat'));
    await settle(tester);
    return ProviderScope.containerOf(tester.element(find.text('chat-body')));
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
  }

  testWidgets('auto-delete: current value under the item, pick 7 kun → PATCH 168, a short note', (tester) async {
    await openChat(tester);
    await openMenu(tester);
    expect(find.text('Chat amallari'), findsOneWidget);
    expect(find.text("Avtomatik o'chirish"), findsOneWidget);
    expect(find.text("O'chiq"), findsOneWidget, reason: 'unknown → off, like the web');
    expect(find.text("Chatni o'chirish"), findsOneWidget);
    await tester.tap(find.text("Avtomatik o'chirish"));
    await settle(tester);
    for (final o in ["O'chiq", '24 soat', '7 kun', '30 kun']) {
      expect(find.text(o), findsOneWidget, reason: o);
    }
    await tester.tap(find.text('7 kun'));
    await settle(tester);
    expect(repo.ttl, [168]);
    expect(find.text("Xabarlar 7 kundan keyin o'chadi"), findsOneWidget);
    // Keyingi ochilishda — joriy qiymat.
    await openMenu(tester);
    expect(find.text('7 kun'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('auto-delete error: "Sozlama saqlanmadi" and the old value; 403 hides the item', (tester) async {
    await openChat(tester);
    repo.ttlError = ApiError(500);
    await openMenu(tester);
    await tester.tap(find.text("Avtomatik o'chirish"));
    await settle(tester);
    await tester.tap(find.text('24 soat'));
    await settle(tester);
    expect(find.text('Sozlama saqlanmadi'), findsOneWidget);
    await openMenu(tester);
    expect(find.text("O'chiq"), findsOneWidget, reason: 'reverted');
    await tester.tap(find.text("Avtomatik o'chirish"));
    await settle(tester);
    repo.ttlError = ApiError(403);
    await tester.tap(find.text('30 kun'));
    await settle(tester);
    await openMenu(tester);
    expect(find.text("Avtomatik o'chirish"), findsNothing);
    expect(find.text("Chatni o'chirish"), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('delete: red confirm "30 kun arxivda" → DELETE → the chat closes and leaves the list', (tester) async {
    final c = await openChat(tester);
    expect(c.read(chatRoomsProvider).value!.map((r) => r.id), ['r1']);
    await openMenu(tester);
    await tester.tap(find.text("Chatni o'chirish"));
    await settle(tester);
    expect(find.text("Chatni o'chirasizmi?"), findsOneWidget);
    expect(find.textContaining('30 kun arxivda'), findsOneWidget);
    final sheet = tester.widget<ActionSheet>(find.byType(ActionSheet));
    expect(sheet.danger, isTrue);
    expect(sheet.icon, AppIcons.duoWarning);
    await tester.tap(find.descendant(of: find.byType(ActionSheet), matching: find.text("Chatni o'chirish")));
    await settle(tester, 8);
    expect(repo.deletes, 1);
    expect(find.text('chat-body'), findsNothing, reason: 'the chat page is closed');
    expect(find.text('open-chat'), findsOneWidget);
    expect(find.text("Chat o'chirildi"), findsOneWidget);
    expect(c.read(chatRoomsProvider).value, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('delete error stays inside the sheet; 403 closes it and hides the item', (tester) async {
    await openChat(tester);
    repo.deleteError = ApiError.network();
    await openMenu(tester);
    await tester.tap(find.text("Chatni o'chirish"));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(ActionSheet), matching: find.text("Chatni o'chirish")));
    await settle(tester);
    expect(find.byType(ActionSheet), findsOneWidget);
    expect(
      find.descendant(of: find.byType(ActionSheet), matching: find.text("Chatni o'chirib bo'lmadi")),
      findsOneWidget,
    );
    repo.deleteError = ApiError(403);
    await tester.tap(find.descendant(of: find.byType(ActionSheet), matching: find.text("Chatni o'chirish")));
    await settle(tester);
    expect(find.byType(ActionSheet), findsNothing);
    expect(find.text('chat-body'), findsOneWidget, reason: 'the chat stays open');
    await openMenu(tester);
    expect(find.text("Chatni o'chirish"), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an extra item (TH AI later) is offered first and runs its action', (tester) async {
    var extraTaps = 0;
    await openChat(
      tester,
      extra: [ChatRoomMenuItem(label: 'TH AI', icon: AppIcons.aiFill, onSelected: () => extraTaps++)],
    );
    await openMenu(tester);
    final ai = tester.getTopLeft(find.text('TH AI'));
    expect(ai.dy, lessThan(tester.getTopLeft(find.text("Avtomatik o'chirish")).dy));
    await tester.tap(find.text('TH AI'));
    await settle(tester);
    expect(extraTaps, 1);
    expect(repo.ttl, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('both refused (403) → the "⋮" button disappears', (tester) async {
    repo
      ..ttlError = ApiError(403)
      ..deleteError = ApiError(403);
    await openChat(tester);
    await openMenu(tester);
    await tester.tap(find.text("Avtomatik o'chirish"));
    await settle(tester);
    await tester.tap(find.text('24 soat'));
    await settle(tester);
    await openMenu(tester);
    await tester.tap(find.text("Chatni o'chirish"));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(ActionSheet), matching: find.text("Chatni o'chirish")));
    await settle(tester);
    expect(find.byTooltip('Chat amallari'), findsNothing);
    expect(find.text('chat-body'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
