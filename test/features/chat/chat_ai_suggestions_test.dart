import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import 'chat_fakes.dart';

class _Repo extends FakeChatRepository {
  final aiCalls = <({String messageId, String locale})>[];
  Completer<List<String>>? gate;
  Object? error;

  @override
  Future<List<String>> aiSuggestions(String roomId, {String messageId = '', required String locale}) async {
    aiCalls.add((messageId: messageId, locale: locale));
    final e = error;
    if (e != null) throw e;
    final g = gate;
    if (g != null) return g.future;
    return const ['Bu qachon sodir bo\'ldi?', 'Qanday hujjat oldingiz?', 'Qaror nusxasini yubora olasizmi?'];
  }
}

// MD 2026-11-26 §4: TH AI javob variantlari — "⋮" va xabar menyusidan (faqat tasdiqlangan advokat/yurist),
// kutish, xato va "Qayta urinish" (o'sha xabar bilan), variant yozish maydoniga tushadi va HECH NIMA
// yuborilmaydi; mijozda yo'q. Tarmoq soxta.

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
  late _Repo repo;
  late FakeWs ws;

  setUp(() {
    repo = _Repo();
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

  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  Future<void> openFromMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
    await tester.tap(find.text(l.chatAiSuggest));
    await settle(tester);
  }

  testWidgets('lawyer: "⋮" → loading → three drafts; a tap puts it into the field, nothing is sent', (tester) async {
    repo.roomList = [_room('advokat')];
    repo.gate = Completer();
    await pump(tester, _lawyer());
    ws.setOpen(true);
    await settle(tester);
    await openFromMenu(tester);
    expect(find.text(l.chatAiSuggestLoading), findsOneWidget);
    expect(repo.aiCalls.single.messageId, '');
    expect(repo.aiCalls.single.locale, 'uz');
    repo.gate!.complete(['Bu qachon sodir bo\'ldi?', 'Qanday hujjat oldingiz?']);
    await settle(tester);
    expect(find.byKey(const ValueKey('chat-ai-suggestion-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-ai-suggestion-1')), findsOneWidget);
    final sentBefore = ws.sent.where((m) => m['event'] != 'typing').length;
    await tester.tap(find.byKey(const ValueKey('chat-ai-suggestion-1')));
    await settle(tester);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Qanday hujjat oldingiz?');
    expect(find.byKey(const ValueKey('chat-ai-suggestions')), findsNothing, reason: 'strip closes after a pick');
    expect(ws.sent.where((m) => m['event'] != 'typing').length, sentBefore, reason: 'no message is sent');
    expect(repo.restTexts, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('failure: reason and "Retry" keeps the chosen message; 402 — plans, no retry', (tester) async {
    repo.roomList = [_room('advokat')];
    repo.history = [
      SecureMessage.fromJson({
        'id': 'm7',
        'sender_user_id': 'u2',
        'content': 'Salom, savolim bor',
        'created_at': '2026-11-26T10:00:00Z',
      }),
    ];
    repo.error = ApiError(503);
    await pump(tester, _lawyer());
    await tester.longPress(find.text('Salom, savolim bor'));
    await settle(tester, 8);
    await tester.tap(find.text(l.chatAiSuggest));
    await settle(tester);
    expect(repo.aiCalls.single.messageId, 'm7');
    expect(find.text(l.commonProAiFailed), findsOneWidget);
    repo.error = null;
    await tester.tap(find.byKey(const ValueKey('chat-ai-suggestions-retry')));
    await settle(tester);
    expect(repo.aiCalls.map((c) => c.messageId), ['m7', 'm7']);
    expect(find.byKey(const ValueKey('chat-ai-suggestion-0')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chat-ai-suggestions-close')));
    await settle(tester);
    repo.error = ApiError(402, code: 'ai_subscription_required');
    await openFromMenu(tester);
    // 402 — neytral matn, hech qanday amal yo'q.
    expect(find.text(l.commonFeatureUnavailable), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-ai-suggestions-retry')), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a client and an unapproved lawyer: no drafts entry', (tester) async {
    repo.roomList = [_room('client')];
    await pump(tester, signedIn());
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
    expect(find.text(l.chatAiSuggest), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(repo.aiCalls, isEmpty);
  });
}
