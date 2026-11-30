import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';

import 'ai_test_app.dart';

/// Ro'yxat ekrandan uzun bo'lishi mumkin: pastdagi elementlar ham qidiriladi.
Finder _text(String s) => find.text(s, skipOffstage: false);

Future<AppLocalizations> _openHistory(WidgetTester tester, FakeAiRepository repo, String location) async {
  usePhoneSize(tester);
  final router = aiTestRouter(location);
  addTearDown(router.dispose);
  await tester.pumpWidget(aiTestApp(router, repo));
  await tester.pumpAndSettle();
  return AppLocalizations.delegate.load(const Locale('uz'));
}

void main() {
  testWidgets('a new guest (404, no chats yet): empty history with the free-questions banner, not an error',
      (tester) async {
    final repo = FakeAiRepository(chatsError: ApiError.fromResponse(404, {'detail': 'Chatlar topilmadi'}));
    final l = await _openHistory(tester, repo, Routes.guestAi);

    expect(_text(l.aiGuestRemaining(AiLimits.guestQuestions)), findsOneWidget);
    expect(_text(l.aiNoChats), findsOneWidget);
    expect(_text(l.aiNoChatsHint), findsOneWidget);
    expect(_text(l.commonRetry), findsNothing);
  });

  testWidgets('a client who never chatted (404): empty history; a new chat can still be started', (tester) async {
    final repo = FakeAiRepository(chatsError: ApiError(404));
    final l = await _openHistory(tester, repo, Routes.ai);

    expect(_text(l.aiNoChats), findsOneWidget);
    expect(_text(l.aiNoChatsHint), findsOneWidget);
    expect(_text(l.commonRetry), findsNothing);
    // "Yangi chat" — sarlavhadagi tugma.
    expect(find.byTooltip(l.aiNewChat), findsOneWidget);
  });

  testWidgets('other history errors still show "Retry"', (tester) async {
    final repo = FakeAiRepository(chatsError: ApiError(500));
    final l = await _openHistory(tester, repo, Routes.ai);

    expect(_text(l.commonRetry), findsOneWidget);
    expect(_text(l.aiNoChats), findsNothing);
  });
}
