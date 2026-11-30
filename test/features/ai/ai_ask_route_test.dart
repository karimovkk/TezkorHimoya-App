import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_locations.dart';

import 'ai_test_app.dart';

void main() {
  const question = "Ish haqim 3 oydan beri to'lanmayapti. Nima qilay?";

  group('aiChatLocation', () {
    test('client and guest paths; ?q= only with a question', () {
      expect(aiChatLocation('abc', guest: false), '/c/ai/abc');
      expect(aiChatLocation('abc', guest: true), '/guest/ai/abc');
      expect(aiChatLocation(AiLimits.draftChatId, guest: false, question: '  '), '/c/ai/new');
      final loc = Uri.parse(aiChatLocation(AiLimits.draftChatId, guest: true, question: ' $question '));
      expect(loc.path, '/guest/ai/new');
      expect(loc.queryParameters['q'], question);
    });
  });

  testWidgets('Routes.aiAsk(q): a new chat is created and the question is sent once', (tester) async {
    usePhoneSize(tester);
    final repo = FakeAiRepository();
    final router = aiTestRouter(Routes.aiAsk(question));
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, repo));
    await tester.pumpAndSettle();

    // Web kabi: chat nomi — savolning boshidagi 48 belgi, javob shu so'rovda.
    expect(repo.created, [question.substring(0, AiLimits.titleLength)]);
    expect(repo.asked, ['user-1|chat-1|$question']);
    expect(router.state.uri.path, '/c/ai/new');
    expect(find.text('Javob $question uchun.', findRichText: true), findsOneWidget);

    // Orqaga qaytilganda o'sha savol qayta yuborilmaydi.
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.ai);
    expect(repo.asked, hasLength(1));

    // Bosh sahifadan yangi savol — yangi chat.
    router.go(Routes.aiAsk('Ijara shartnomasi'));
    await tester.pumpAndSettle();
    expect(repo.created, hasLength(2));
    expect(repo.asked.last, 'user-1|chat-2|Ijara shartnomasi');
  });

  testWidgets('guest ?q= uses the device id and counts the question', (tester) async {
    usePhoneSize(tester);
    final repo = FakeAiRepository();
    final router = aiTestRouter('${Routes.guestAi}?q=${Uri.encodeQueryComponent(question)}');
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, repo));
    await tester.pumpAndSettle();

    expect(repo.asked, ['guest-uuid|chat-1|$question']);
    expect(repo.used, 1);
    expect(router.state.uri.path, '${Routes.guestAi}/new');
  });

  testWidgets('guest with no free questions left: nothing is sent, sign-up card instead of the composer',
      (tester) async {
    usePhoneSize(tester);
    final repo = FakeAiRepository(used: AiLimits.guestQuestions);
    final router = aiTestRouter('${Routes.guestAi}?q=${Uri.encodeQueryComponent(question)}');
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, repo));
    await tester.pumpAndSettle();

    expect(repo.created, isEmpty);
    expect(repo.asked, isEmpty);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.aiGuestGateTitle), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
