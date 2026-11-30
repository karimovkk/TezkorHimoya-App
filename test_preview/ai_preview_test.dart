// AI yordamchi ko'rinishi: flutter test test_preview/ai_preview_test.dart
// → build/previews/ai_*.png
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_home_screen.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_locations.dart';

import 'fakes/ai_fakes.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

/// `app_router.dart` dagi AI yo'llari (orqaga tugmasi ham ko'rinsin).
GoRouter _router(String initial) => GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: Routes.ai,
          builder: (_, _) => const AiHomeScreen(),
          routes: [GoRoute(path: ':chatId', builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!))],
        ),
        GoRoute(path: Routes.guestAi, builder: (_, _) => const AiHomeScreen(guest: true)),
        GoRoute(
          path: '${Routes.guestAi}/:chatId',
          builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!, guest: true),
        ),
      ],
    );

List<Override> _overrides({bool holdAnswers = false, int guestQuestionsUsed = 0}) => [
      ...basePreviewOverrides(),
      ...aiPreviewOverrides(holdAnswers: holdAnswers, guestQuestionsUsed: guestQuestionsUsed),
    ];

/// Daraxt yopiladi: taymerlar (kutish soati) to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  String location, {
  List<Override>? overrides,
  bool dark = false,
  Size size = const Size(393, 852),
}) async {
  final router = _router(location);
  addTearDown(router.dispose);
  await savePreview(tester, name, const SizedBox(), router: router, overrides: overrides ?? _overrides(), dark: dark, size: size);
  await _close(tester);
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('ai home: hero, suggestions, history; guest', (tester) async {
    await _shot(tester, 'ai_home', Routes.ai);
    await _shot(tester, 'ai_home_full', Routes.ai, size: const Size(393, 1250));
    await _shot(tester, 'ai_home_guest', Routes.guestAi, overrides: _overrides(guestQuestionsUsed: 1));
    await _shot(tester, 'ai_home_guest_locked', Routes.guestAi, overrides: _overrides(guestQuestionsUsed: AiLimits.guestQuestions));
  });

  testWidgets('ai chat: answer with sources, waiting, new chat, dark', (tester) async {
    await _shot(tester, 'ai_chat', Routes.aiChat(aiPreviewChatId));
    await _shot(tester, 'ai_chat_full', Routes.aiChat(aiPreviewChatId), size: const Size(393, 1900));
    await _shot(
      tester,
      'ai_chat_waiting',
      aiChatLocation(AiLimits.draftChatId, guest: false, question: aiPreviewQuestion),
      overrides: _overrides(holdAnswers: true),
    );
    await _shot(tester, 'ai_chat_new', Routes.aiChat(AiLimits.draftChatId));
    await _shot(tester, 'ai_chat_dark', Routes.aiChat(aiPreviewChatId), dark: true, size: const Size(393, 1900));
  });
}
