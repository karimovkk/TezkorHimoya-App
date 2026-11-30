import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_suggestion_grid.dart';

import 'ai_test_app.dart';

Future<(GoRouter, AppLocalizations)> _openHome(WidgetTester tester, FakeAiRepository repo, String location) async {
  usePhoneSize(tester);
  final router = aiTestRouter(location);
  addTearDown(router.dispose);
  await tester.pumpWidget(aiTestApp(router, repo));
  await tester.pumpAndSettle();
  return (router, await AppLocalizations.delegate.load(const Locale('uz')));
}

void main() {
  testWidgets('the prompt bar asks in a new chat, once', (tester) async {
    final repo = FakeAiRepository();
    final (router, l) = await _openHome(tester, repo, Routes.ai);

    await tester.enterText(find.byType(TextField), 'Mehnat shartnomasi');
    await tester.tap(find.byTooltip(l.aiSend));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.aiChat(AiLimits.draftChatId));
    expect(repo.asked, ['user-1|chat-1|Mehnat shartnomasi']);
    expect(find.text('Javob Mehnat shartnomasi uchun.', findRichText: true), findsOneWidget);
  });

  testWidgets('a suggestion card asks its question in a new chat', (tester) async {
    final repo = FakeAiRepository();
    final (router, l) = await _openHome(tester, repo, Routes.ai);

    await tester.tap(find.text(l.aiSuggestion1));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.aiChat(AiLimits.draftChatId));
    expect(repo.asked, ['user-1|chat-1|${l.aiSuggestion1}']);
  });

  testWidgets('"New chat" in the app bar opens an empty chat with the intro, nothing is sent', (tester) async {
    final repo = FakeAiRepository();
    final (router, l) = await _openHome(tester, repo, Routes.ai);

    await tester.tap(find.byTooltip(l.aiNewChat));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.aiChat(AiLimits.draftChatId));
    expect(find.text(l.aiEmptyTitle), findsOneWidget);
    expect(repo.created, isEmpty);
    expect(repo.asked, isEmpty);
  });

  testWidgets('a guest out of free questions: sign-up card, asking is off everywhere', (tester) async {
    final repo = FakeAiRepository(used: AiLimits.guestQuestions);
    final (_, l) = await _openHome(tester, repo, Routes.guestAi);

    expect(find.text(l.aiGuestGateTitle, skipOffstage: false), findsOneWidget);
    expect(tester.widget<AiPromptBar>(find.byType(AiPromptBar, skipOffstage: false)).onSubmit, isNull);
    expect(tester.widget<AiSuggestionStrip>(find.byType(AiSuggestionStrip, skipOffstage: false)).onAsk, isNull);
    expect(tester.widget<TextField>(find.byType(TextField, skipOffstage: false)).enabled, isFalse);
    expect(find.byTooltip(l.aiNewChat), findsNothing);
    expect(repo.asked, isEmpty);
  });
}
