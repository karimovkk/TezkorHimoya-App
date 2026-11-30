import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_locations.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_question_bubble.dart';

import 'ai_test_app.dart';

// Javob web'dagi agent formatida (`law/lib/agentAnswer.ts`).
const _answer =
    "**Qisqa javob:** Ish beruvchi sizni ogohlantirmasdan bo'shata olmaydi.\n\n"
    "1. Mehnat kodeksining [161-moddasi](https://lex.uz/docs/6257288#6260021) bo'yicha:\n"
    "> «Mehnat shartnomasi ish beruvchining tashabbusi bilan bekor qilinadi...»\n\n"
    '**Aniqroq javob uchun:**\n'
    '- Shartnoma muddatli edimi?\n'
    '- Ogohlantirish yozma berilganmi?\n\n'
    '_Manba: lex.uz_';

Future<AppLocalizations> _open(WidgetTester tester, FakeAiRepository repo, {bool guest = false}) async {
  usePhoneSize(tester);
  final router = aiTestRouter(aiChatLocation(AiLimits.draftChatId, guest: guest, question: 'Savol'));
  addTearDown(router.dispose);
  await tester.pumpWidget(aiTestApp(router, repo));
  await tester.pumpAndSettle();
  return AppLocalizations.delegate.load(const Locale('uz'));
}

Finder _text(String s) => find.text(s, skipOffstage: false);

void main() {
  testWidgets('402: a calm neutral line in the chat, no action and no way out', (tester) async {
    final repo = FakeAiRepository(
      error: ApiError.fromResponse(402, {
        'detail': {'code': 'ai_subscription_required', 'monthly_limit': 5, 'used': 5},
      }),
    );
    final l = await _open(tester, repo);

    expect(_text(l.commonFeatureUnavailable), findsOneWidget);
    // Suhbatdan chiqarib yuborilmaydi: yozish maydoni joyida, tugma yo'q.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('guest 429 guest_daily_limit_exceeded: app-side text and the sign-up card, no timer', (tester) async {
    final repo = FakeAiRepository(
      error: ApiError.fromResponse(429, {
        'detail': {
          'code': 'guest_daily_limit_exceeded',
          'message': 'Bugungi limit tugadi',
          'register_offer': true,
          'remaining_today': 0,
          'remaining_total': 3,
        },
      }),
    );
    final l = await _open(tester, repo, guest: true);

    expect(_text(l.aiGuestDailyLimit), findsOneWidget);
    expect(_text(l.aiGuestGateTitle), findsOneWidget);
    expect(_text(l.aiGuestRegister), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    // Qurilmada ham yopiladi (kirishgacha) — shuning uchun matn "ertaga"
    // qayta urinishni va'da qilmaydi (uchala tilda).
    expect(repo.used, AiLimits.guestQuestions);
    for (final code in const ['uz', 'ru', 'en']) {
      final text = (await AppLocalizations.delegate.load(Locale(code))).aiGuestDailyLimit;
      expect(RegExp('ertaga|завтра|tomorrow', caseSensitive: false).hasMatch(text), isFalse, reason: code);
    }
  });

  testWidgets('guest register_offer: the answer first, the sign-up card under it', (tester) async {
    final repo = FakeAiRepository(
      reply: {
        'assistant_message': {'role': 'assistant', 'content': 'Javob tayyor.'},
        'limit_status': {'guest_daily_limit': 2, 'used_today': 1, 'remaining_today': 1, 'register_offer': true},
      },
    );
    final l = await _open(tester, repo, guest: true);

    expect(find.text('Javob tayyor.', findRichText: true), findsOneWidget);
    expect(_text(l.aiGuestGateTitle), findsOneWidget);
    expect(repo.used, AiLimits.guestQuestions);
  });

  testWidgets('network failure: "not answered" with retry; retry sends the same question again', (tester) async {
    final repo = FakeAiRepository(error: ApiError.network());
    final l = await _open(tester, repo);

    expect(_text(l.aiNotSent), findsOneWidget);
    await tester.tap(_text(l.commonRetry));
    await tester.pumpAndSettle();

    expect(repo.asked, ['user-1|chat-1|Savol', 'user-1|chat-1|Savol']);
    // Chat bir marta yaratiladi, savol takrorlanmaydi.
    expect(repo.created, hasLength(1));
    expect(_text(l.aiNotSent), findsNothing);
    // Savol pufakchasi bitta qoladi (sarlavha ham shu savol — web kabi).
    expect(find.byType(AiQuestionBubble), findsOneWidget);
    expect(find.text('Javob Savol uchun.', findRichText: true), findsOneWidget);
  });

  testWidgets('guest out of free questions: "Retry" on an earlier failure is off and the question stays', (
    tester,
  ) async {
    final repo = FakeAiRepository(used: 1, error: ApiError.network());
    final l = await _open(tester, repo, guest: true);
    expect(_text(l.aiNotSent), findsOneWidget);

    // Oxirgi mehmon savoliga javob keladi — yozish maydoni yopiladi.
    await tester.enterText(find.byType(TextField), 'Ikkinchi savol');
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, AppIcons.sendFill));
    await tester.pumpAndSettle();
    expect(repo.used, AiLimits.guestQuestions);
    expect(_text(l.aiGuestGateTitle), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    final retry = find.ancestor(of: _text(l.commonRetry), matching: find.byWidgetPredicate((w) => w is TextButton));
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    await tester.tap(retry, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_text(l.aiNotSent), findsOneWidget);
    expect(find.byType(AiQuestionBubble, skipOffstage: false), findsNWidgets(2));
    expect(repo.asked, hasLength(2));
  });

  testWidgets('answer with sources, a contract and tappable follow-ups', (tester) async {
    final repo = FakeAiRepository(
      reply: {
        'assistant_message': {'id': 'm1', 'role': 'assistant', 'content': _answer},
        'sources': [
          {
            'title': "Mehnat kodeksi, 161-modda. Ishdan bo'shatish",
            'url': 'https://lex.uz/docs/6257288#6260021',
            'snippet': '«Mehnat shartnomasi ish beruvchining tashabbusi bilan bekor qilinadi...»',
          },
          'Fuqarolik kodeksi, 8-modda',
        ],
        'contracts': [
          {
            'id': 'c1',
            'contract_type': 'Ijara shartnomasi',
            'file_name': 'ijara.pdf',
            'mime_type': 'application/pdf',
            'download_url': '/contracts/c1/file',
          },
        ],
      },
    );
    final l = await _open(tester, repo);

    expect(find.text('Ish beruvchi sizni ogohlantirmasdan bo\'shata olmaydi.', findRichText: true), findsOneWidget);
    // Matndagi havola manba raqami bilan.
    expect(find.textContaining('161-moddasi [1]', findRichText: true), findsOneWidget);
    expect(_text(l.aiSources), findsOneWidget);
    expect(_text('Mehnat kodeksi'), findsOneWidget);
    expect(_text("161-modda · Ishdan bo'shatish"), findsOneWidget);
    expect(_text('Fuqarolik kodeksi'), findsOneWidget);
    expect(_text('Ijara shartnomasi'), findsOneWidget);
    expect(_text('PDF'), findsOneWidget);
    expect(find.textContaining(l.aiLabelBadge, findRichText: true, skipOffstage: false), findsOneWidget);

    final followUp = _text('Shartnoma muddatli edimi?');
    await tester.ensureVisible(followUp);
    await tester.pumpAndSettle();
    await tester.tap(followUp);
    await tester.pumpAndSettle();
    expect(repo.asked.last, 'user-1|chat-1|Shartnoma muddatli edimi?');
  });

  testWidgets('a chat opened directly at /c/ai/new?q= sends the question once (the history page underneath does not)', (
    tester,
  ) async {
    final repo = FakeAiRepository();
    await _open(tester, repo);
    expect(repo.created, hasLength(1));
    expect(repo.asked, ['user-1|chat-1|Savol']);
    expect(find.byType(AiQuestionBubble), findsOneWidget);
    expect(Routes.aiChat(AiLimits.draftChatId), '/c/ai/new');
  });
}
