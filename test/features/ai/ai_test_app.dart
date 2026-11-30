import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_reply.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_thread.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_home_screen.dart';

/// AI vidjet testlari uchun umumiy qobiq (test emas — `_test.dart` bilan tugamaydi).

/// Tarmoqsiz AI ma'lumotlari: chat yaratish va savollarni yozib boradi.
/// [reply] bo'lsa shu javob qaytadi, [error] bo'lsa tashlanadi (bir marta).
/// [chatsError] — chatlar ro'yxati shu xato bilan javob beradi. [hold] bo'lsa
/// javob u tugaguncha kutadi (javob 1 daqiqadan oshadigan holat).
class FakeAiRepository implements AiRepository {
  FakeAiRepository({this.used = 0, this.reply, this.error, this.chatsError, this.hold});

  int used;
  Map<String, dynamic>? reply;
  Object? error;
  Object? chatsError;
  Completer<void>? hold;
  final created = <String>[];
  final asked = <String>[];

  /// `GET .../chats/{chatId}` so'rovlari.
  final threads = <String>[];

  @override
  Future<String> guestClientId() async => 'guest-uuid';

  @override
  int get guestQuestions => used;

  @override
  Future<void> setGuestQuestions(int count) async => used = count;

  @override
  Future<List<AiChat>> chats(String clientId, {required bool guest}) async {
    final e = chatsError;
    if (e != null) throw e;
    return const [];
  }

  @override
  Future<AiChat> createChat(String clientId, String title, {required bool guest}) async {
    created.add(title);
    return AiChat(id: 'chat-${created.length}', title: '');
  }

  @override
  Future<AiThread> thread(String clientId, String chatId, {required bool guest}) async {
    threads.add(chatId);
    return const AiThread([]);
  }

  @override
  Future<AiReply> ask(String clientId, String chatId, String content, {required bool guest}) async {
    asked.add('$clientId|$chatId|$content');
    final wait = hold;
    if (wait != null) await wait.future;
    final e = error;
    if (e != null) {
      error = null;
      throw e;
    }
    return AiReply.fromJson(
      reply ??
          {
            'assistant_message': {'role': 'assistant', 'content': '**Qisqa javob:** Javob $content uchun.'},
          },
    );
  }

  @override
  Future<DownloadedFile> contractFile(AiContract contract) => throw UnimplementedError();
}

/// Kirgan mijoz (API'ga murojaat qilmaydi).
class SignedInClient extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'user-1', 'role': 'client', 'name': 'Ali Valiyev'}),
  );
}

/// `app_router.dart` dagi AI yo'llari (mijoz va mehmon).
GoRouter aiTestRouter(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: Routes.ai,
      builder: (_, _) => const AiHomeScreen(),
      routes: [
        GoRoute(
          path: ':chatId',
          builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!),
        ),
      ],
    ),
    GoRoute(path: Routes.guestAi, builder: (_, _) => const AiHomeScreen(guest: true)),
    GoRoute(
      path: '${Routes.guestAi}/:chatId',
      builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!, guest: true),
    ),
  ],
);

Widget aiTestApp(GoRouter router, FakeAiRepository repo, {bool reduceMotion = true}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [aiRepositoryProvider.overrideWithValue(repo), sessionProvider.overrideWith(SignedInClient.new)],
  child: MaterialApp.router(
    routerConfig: router,
    // AI sahifasining halqasi va savol maydonidagi nur doimiy harakatda:
    // testlarda "Harakatni kamaytirish" — sahifa darhol yig'ilgan holatda,
    // `pumpAndSettle` tugaydi. [reduceMotion] = false — haqiqiy harakat
    // (qum halqasini bosish testlari; kadrlar qo'lda suriladi).
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    theme: AppTheme.light(),
    locale: const Locale('uz'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
  ),
);

/// Telefon o'lchami (390 × 844 dp).
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
