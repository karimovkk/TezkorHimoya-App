import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_chat_tile.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_question_bubble.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_thinking_view.dart';

import 'ai_test_app.dart';

/// Kutish ko'rinishida soat bor (har 0,5 s), shuning uchun `pumpAndSettle`
/// emas — sahifa almashinuvi tugashi uchun vaqt o'tkaziladi.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Bosh sahifadagi AI kartasi kabi savol bilan ochiladi (`Routes.aiAsk`):
/// yangi chat yaratiladi, javob [FakeAiRepository.hold] bilan ushlab turiladi.
/// Keyin javobni kutmasdan tarixga qaytiladi.
Future<GoRouter> _askThenLeave(WidgetTester tester, FakeAiRepository repo) async {
  usePhoneSize(tester);
  final router = aiTestRouter(Routes.aiAsk('Savol'));
  addTearDown(router.dispose);
  await tester.pumpWidget(aiTestApp(router, repo));
  await _wait(tester);
  expect(router.state.uri.path, Routes.aiChat(AiLimits.draftChatId));
  expect(repo.asked, ['user-1|chat-1|Savol']);
  expect(find.byType(AiThinkingView), findsOneWidget);

  router.pop();
  await _wait(tester);
  expect(router.state.uri.path, Routes.ai);
  expect(find.byType(AiThinkingView), findsNothing);
  return router;
}

void main() {
  testWidgets('reopening a chat whose answer is pending shows the wait, then the answer; no second ask',
      (tester) async {
    final repo = FakeAiRepository(hold: Completer<void>());
    final router = await _askThenLeave(tester, repo);

    await tester.tap(find.byType(AiChatTile));
    await _wait(tester);
    expect(router.state.uri.path, Routes.aiChat('chat-1'));
    // O'sha tirik holat: savol va kutish ko'rinadi, chat qayta o'qilmaydi.
    expect(find.byType(AiQuestionBubble), findsOneWidget);
    expect(find.byType(AiThinkingView), findsOneWidget);
    expect(repo.threads, isEmpty);
    // Javob kelguncha ikkinchi savol yuborib bo'lmaydi.
    await tester.enterText(find.byType(TextField), 'Yana savol');
    await tester.pump();
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, AppIcons.sendFill)).onPressed, isNull);

    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AiThinkingView), findsNothing);
    expect(find.text('Javob Savol uchun.', findRichText: true), findsOneWidget);
    expect(repo.asked, hasLength(1));
  });

  testWidgets('leaving while the answer is pending: the answer still reaches the history', (tester) async {
    final repo = FakeAiRepository(hold: Completer<void>());
    await _askThenLeave(tester, repo);

    repo.hold!.complete();
    await tester.pumpAndSettle();
    // Tarixdagi qator javob bilan yangilandi.
    expect(find.textContaining('Javob Savol uchun.'), findsOneWidget);

    // Javob kelgan: chat endi oddiy ochiladi (GET).
    await tester.tap(find.byType(AiChatTile));
    await tester.pumpAndSettle();
    expect(repo.threads, ['chat-1']);
    expect(repo.asked, hasLength(1));
  });
}
