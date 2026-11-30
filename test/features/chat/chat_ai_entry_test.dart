import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import 'chat_fakes.dart';

// Chat sarlavhasidagi "⋮" → "TH AI'dan so'rash" (2026-11-23, w3-ai-work):
// tasdiqlangan advokat/yuristda — oynaning boshida, bosilsa TH AI chat
// konteksti bilan ochiladi (`/s/ai?page=lawyer_chat&entity=secure_chat&id=…&room=…`);
// mijozda bu qator yo'q. Tarmoq soxta.

const _row = "TH AI'dan so'rash";

SessionState _lawyer() => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'me', 'role': 'advokat'}),
  seller: SellerAccess.fromJson({
    'limited_access': false,
    'available_actions': {'secure_chat': true},
  }),
);

SecureRoom _room(String myRole) => SecureRoom.fromJson({
  'id': 'r1',
  'status': 'active',
  'participants': [
    {'user_id': 'me', 'name': 'Dilnoza Rahimova', 'role': myRole},
    {'user_id': 'u2', 'name': 'Aziz Karimov', 'role': myRole == 'client' ? 'advokat' : 'client'},
  ],
});

void main() {
  late FakeChatRepository repo;
  late FakeWs ws;

  setUp(() {
    repo = FakeChatRepository();
    ws = FakeWs();
  });

  Future<void> pump(WidgetTester tester, SessionState session) async {
    final router = GoRouter(
      initialLocation: '/s/chats/r1',
      routes: [
        GoRoute(
          path: '/s/chats/:roomId',
          builder: (_, s) => ChatRoomScreen(roomId: s.pathParameters['roomId']!),
        ),
        GoRoute(
          path: '/s/assistant',
          builder: (_, s) => Scaffold(body: Text('AI ${s.uri}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(() => FakeSession(session)),
          badgesProvider.overrideWith(FakeBadges.new),
          userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
          chatRepositoryProvider.overrideWithValue(repo),
          chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> settle(WidgetTester tester, [int frames = 6]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a lawyer: "⋮" starts with "Ask TH AI" and opens TH AI with the chat context', (tester) async {
    repo.roomList = [_room('advokat')];
    await pump(tester, _lawyer());
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
    expect(find.text(_row), findsOneWidget);
    expect(find.text("Avtomatik o'chirish"), findsOneWidget);
    // Qator oynaning boshida (avtomatik o'chirishdan yuqorida).
    expect(tester.getTopLeft(find.text(_row)).dy, lessThan(tester.getTopLeft(find.text("Avtomatik o'chirish")).dy));

    await tester.tap(find.text(_row));
    await settle(tester, 8);
    expect(find.textContaining('Bu bo'), findsNothing, reason: 'sahifa yopiq deyilmasin');
    final page = find.textContaining('AI /s/assistant');
    expect(page, findsOneWidget);
    final uri = Uri.parse((tester.widget<Text>(page).data ?? '').substring(3));
    expect(uri.path, '/s/assistant', reason: 'TH AI about the chat opens above it (2026-11-23)');
    expect(uri.queryParameters['page'], 'lawyer_chat');
    expect(uri.queryParameters['entity'], 'secure_chat');
    expect(uri.queryParameters['id'], 'r1');
    expect(uri.queryParameters['room'], 'r1');
    // Suhbatdosh ismi kontekstga yuborilmaydi.
    expect(uri.toString(), isNot(contains('Aziz')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a client: no TH AI row in "⋮"', (tester) async {
    repo.roomList = [_room('client')];
    await pump(tester, signedIn());
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
    expect(find.text("Avtomatik o'chirish"), findsOneWidget);
    expect(find.text(_row), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
