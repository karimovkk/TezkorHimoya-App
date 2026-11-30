import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_drafts_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_question_bubble.dart';

import 'lawyer_ai_fakes.dart';

void main() {
  late FakeLawyerAiRepository repo;
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => repo = FakeLawyerAiRepository());

  /// Bosh sahifa o'rnidagi sahifadan TH AI ochiladi (orqaga yo'l bor). Telefon bo'yi, eni kengroq — test
  /// shriftida har harf kvadrat (sarlavhadagi holat qatori sig'sin).
  Future<void> open(
    WidgetTester tester, {
    LawyerAiAccess access = const LawyerAiAccess(LawyerAiStatus.available),
    String question = '',
    String token = '',
  }) async {
    tester.view.physicalSize = const Size(480 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      lawyerAiTestApp(
        lawyerAiTestRouter(question: question, token: token),
        lawyerAiOverrides(repo: repo, access: access),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
  }

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byTooltip(l.commonSend));
    await tester.pumpAndSettle();
  }

  testWidgets('empty: the client AI page (night, sand ring with TH AI and the greeting), both suggested questions, '
      'the glass field with the lawyer hint, text analysis and recent drafts', (tester) async {
    await open(tester);
    expect(find.text(l.lawyerAiPageTitle), findsOneWidget);
    expect(find.byType(AiParticleOrb), findsOneWidget);
    expect(find.text(l.lawyerAiTitle), findsOneWidget, reason: 'TH AI inside the ring');
    expect(find.text(l.lawyerAiIntroTitle), findsOneWidget);
    expect(find.text(l.lawyerAiSuggest), findsOneWidget);
    expect(find.text(l.lawyerAiPromptPrioritize), findsOneWidget);
    expect(find.text(l.lawyerAiPromptDeadlines), findsOneWidget);
    expect(find.byType(AiPromptBar), findsOneWidget);
    expect(find.text(l.lawyerAiDisclaimer), findsOneWidget);
    expect(find.text(l.lawyerAiTextTitle), findsOneWidget);
    expect(find.text(l.lawyerAiRecentDrafts), findsOneWidget);
    expect(find.text(l.lawyerAiDraftsEmpty), findsOneWidget, reason: 'an empty card, not a lone text');
    expect(find.byTooltip(l.lawyerAiNewChat), findsNothing, reason: 'nothing to reset yet');
    final hint = tester.widget<TextField>(find.byType(TextField)).decoration!.hintText!;
    expect(l.lawyerAiHints.split('\n'), contains(hint));
    expect(repo.asked, isEmpty);
    expect(repo.draftQueries, ['none'], reason: 'recent drafts of the whole account');
    // Sahifa "tungi" temada.
    final scheme = Theme.of(tester.element(find.byType(AiPromptBar))).colorScheme;
    expect(scheme.brightness, Brightness.dark);
  });

  testWidgets('recent drafts: the newest four, "See all" and a row open the drafts page', (tester) async {
    repo.draftItems = [
      for (var i = 1; i <= 6; i++)
        LawyerAiArtifact.fromJson({
          'id': 'd$i',
          'type': 'save_work_plan',
          'title': 'Ish rejasi $i',
          'content': 'Matn $i',
          'created_at': '2026-11-2${i % 9}T10:00:00Z',
        }),
    ];
    await open(tester);
    await revealOnLanding(tester, find.text(l.lawyerAiSeeAll));
    for (var i = 1; i <= 4; i++) {
      expect(find.text('Ish rejasi $i'), findsOneWidget);
    }
    expect(find.text('Ish rejasi 5'), findsNothing);
    await tester.tap(find.text(l.lawyerAiSeeAll));
    await tester.pumpAndSettle();
    expect(find.byType(LawyerAiDraftsScreen), findsOneWidget);
    expect(repo.draftQueries, ['none'], reason: 'the page reuses the loaded list');
    Navigator.of(tester.element(find.byType(LawyerAiDraftsScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ish rejasi 2'));
    await tester.pumpAndSettle();
    expect(find.byType(LawyerAiDraftsScreen), findsOneWidget);
  });

  testWidgets('recent drafts that fail to load show the reason and retry; asking still works', (tester) async {
    repo.draftsError = ApiError.network();
    await open(tester);
    await revealOnLanding(tester, find.text(l.commonRetry));
    expect(find.text(l.commonOffline), findsOneWidget);
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyerAiDraftsEmpty), findsOneWidget);
    expect(repo.draftQueries, ['none', 'none']);
    await ask(tester, 'Savol');
    expect(find.text('Javob: Savol'), findsOneWidget);
  });

  testWidgets('the text analysis card on the empty page opens the tool', (tester) async {
    await open(tester);
    await revealOnLanding(tester, find.text(l.lawyerAiTextTitle));
    await tester.tap(find.text(l.lawyerAiTextTitle));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyerAiTextLead), findsOneWidget);
  });

  testWidgets('suggestions follow the backend tools', (tester) async {
    await open(tester, access: const LawyerAiAccess(LawyerAiStatus.available, tools: ['get_my_works']));
    expect(find.text(l.lawyerAiPromptPrioritize), findsOneWidget);
    expect(find.text(l.lawyerAiPromptDeadlines), findsNothing);
  });

  testWidgets('a suggested question is sent at once; the answer shows with bold text and lists', (tester) async {
    repo.answer = (q) => {'answer': '## Bugun\n**ISH-7** — muddat ertaga.\n\n- birinchi\n- ikkinchi'};
    await open(tester);
    await tester.tap(find.text(l.lawyerAiPromptDeadlines));
    await tester.pumpAndSettle();
    expect(repo.asked.single.message, l.lawyerAiPromptDeadlines);
    expect(find.widgetWithText(LawyerAiQuestionBubble, l.lawyerAiPromptDeadlines), findsOneWidget);
    expect(find.text('Bugun'), findsOneWidget);
    expect(find.textContaining('muddat ertaga', findRichText: true), findsOneWidget);
    expect(find.textContaining('birinchi', findRichText: true), findsOneWidget);
    expect(find.text(l.lawyerAiIntroTitle), findsNothing);
    expect(find.byTooltip(l.lawyerAiNewChat), findsOneWidget);
  });

  testWidgets('while waiting: "preparing" in the header and the turn; the field offers stop; stop keeps the question', (
    tester,
  ) async {
    repo.hold = Completer<void>();
    await open(tester);
    await ask(tester, 'Muddat qachon?');
    expect(find.text(l.lawyerAiThinking), findsNWidgets(2), reason: 'header and the waiting card');
    expect(find.byTooltip(l.lawyerAiStop), findsOneWidget);
    expect(find.byType(AiParticleOrb), findsNothing, reason: 'the conversation replaces the ring');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty, reason: 'sent text is cleared');

    await tester.tap(find.byTooltip(l.lawyerAiStop));
    await tester.pumpAndSettle();
    expect(find.text(l.lawyerAiStopped), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Muddat qachon?',
      reason: 'back in the field',
    );
    expect(find.text(l.commonRetry), findsOneWidget);
  });

  testWidgets('"Open: …" only for an allowed page; it never opens by itself', (tester) async {
    repo.answer = (q) => {
      'answer': 'Buyurtmani oching',
      'intent': 'navigation',
      'navigation': {
        'route': '/portal/advocate/marketplace-orders/{id}',
        'params': {'id': 'o-9'},
        'title': 'Buyurtma',
      },
    };
    await open(tester);
    await ask(tester, 'Buyurtmani och');
    expect(find.text('order-page o-9'), findsNothing, reason: 'no auto-navigation, even when asked to "open"');
    final button = find.text(l.lawyerAiOpenTo('Buyurtma'));
    expect(button, findsOneWidget);
    expect(
      tester.getSize(find.ancestor(of: button, matching: find.byType(FilledButton))).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('order-page o-9'), findsOneWidget);
    // Orqaga — suhbat joyida.
    Navigator.of(tester.element(find.text('order-page o-9'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Buyurtmani oching'), findsOneWidget);
  });

  testWidgets('unknown or foreign pages give no "Open"; sources: an allowed page is a link, others plain', (
    tester,
  ) async {
    repo.answer = (q) => {
      'answer': 'Mana',
      // Ilovada yo'q web sahifa (2026-11-23 dan "clients" ilovada bor — "Mijozlar").
      'navigation': {'route': '/portal/advocate/team-tasks', 'title': 'Jamoa vazifalari'},
      'sources': [
        {'type': 'system_page', 'id': 'lawyer_dashboard', 'title': 'Yurist paneli'},
        {'type': 'document', 'title': 'Mehnat kodeksi, 100-modda'},
      ],
    };
    await open(tester);
    await ask(tester, 'Savol');
    expect(find.text(l.lawyerAiOpenTo('Jamoa vazifalari')), findsNothing);
    expect(find.text(l.lawyerAiBasedOn), findsOneWidget);
    final link = find.ancestor(of: find.text('Yurist paneli'), matching: find.byType(InkWell));
    expect(link, findsOneWidget);
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    expect(find.ancestor(of: find.text('Mehnat kodeksi, 100-modda'), matching: find.byType(InkWell)), findsNothing);
    await tester.tap(find.text('Yurist paneli'));
    await tester.pumpAndSettle();
    expect(find.text('cabinet-page'), findsOneWidget);
  });

  testWidgets('limited and partial notes, read-only drafts, empty answer text', (tester) async {
    repo.answer = (q) => q.message == 'bo\'sh'
        ? {'answer': '  '}
        : {
            'answer': 'Qisqa javob',
            'metadata': {'provider': 'local_navigation'},
            'tool_results': [
              {'name': 'get_deadlines', 'ok': false},
            ],
            'actions': [
              {
                'id': 'a',
                'type': 'draft_client_reply',
                'title': 'Mijozga javob',
                'payload': {'content': 'Hurmatli mijoz, hujjatlarni yuboring.'},
              },
            ],
          };
    await open(tester);
    await ask(tester, 'Savol');
    expect(find.text(l.lawyerAiLimited), findsOneWidget);
    expect(find.text(l.lawyerAiPartial), findsOneWidget);
    expect(find.text('Mijozga javob'), findsOneWidget);
    expect(find.textContaining('hujjatlarni yuboring', findRichText: true), findsOneWidget);
    await ask(tester, 'bo\'sh');
    expect(find.text(l.lawyerAiEmptyAnswer), findsOneWidget);
  });

  testWidgets('copy puts the plain answer on the clipboard', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    repo.answer = (q) => {'answer': '**Muhim:** ertaga sud.\n- hujjat'};
    await open(tester);
    await ask(tester, 'Savol');
    await tester.tap(find.byTooltip(l.commonCopy).last);
    await tester.pumpAndSettle();
    expect(copied.single, 'Muhim: ertaga sud.\n\n• hujjat');
    expect(find.text(l.commonCopied), findsOneWidget);
  });

  testWidgets('offline: plain words, no "server"; retry sends again and shows the answer', (tester) async {
    repo.error = ApiError.network();
    await open(tester);
    await ask(tester, 'Savol');
    expect(find.text(l.commonOfflineTitle), findsOneWidget);
    expect(find.text(l.commonOffline), findsOneWidget);
    final retry = find.ancestor(of: find.text(l.commonRetry), matching: find.byType(TextButton));
    expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Javob: Savol'), findsOneWidget);
    expect(find.text(l.commonOffline), findsNothing);
    expect(repo.asked, hasLength(2));
  });

  testWidgets('5xx: "TH AI could not answer" in red; 402: one calm line, no button and no link', (tester) async {
    repo.error = ApiError(502);
    await open(tester);
    await ask(tester, 'Bir');
    expect(find.text(l.lawyerAiErrFailed), findsOneWidget);
    repo.error = ApiError(402);
    await ask(tester, 'Ikki');
    expect(find.text(l.commonFeatureUnavailable), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget, reason: 'only the 5xx turn can be retried');
  });

  testWidgets('closed for the account: the whole page says so, no field, "Write to support"', (tester) async {
    await open(tester, access: LawyerAiAccess.denied);
    expect(find.text(l.lawyerAiUnavailableTitle), findsOneWidget);
    expect(find.byType(AiPromptBar), findsNothing);
    expect(find.byType(AiParticleOrb), findsNothing);
    expect(find.text(l.lawyerAiPromptPrioritize), findsNothing);
    expect(repo.draftQueries, isEmpty, reason: 'no drafts request on a closed page');
    await tester.tap(find.text(l.lawyerAiWriteSupport));
    await tester.pumpAndSettle();
    expect(find.text('support-page'), findsOneWidget);
  });

  testWidgets('a role 403 on asking switches the page to "not available"', (tester) async {
    repo.error = ApiError(403, code: 'lawyer_copilot_role_required');
    await open(tester);
    await ask(tester, 'Savol');
    expect(find.text(l.lawyerAiUnavailableTitle), findsOneWidget);
    expect(find.byType(AiPromptBar), findsNothing);
  });

  testWidgets('the question from the home field is sent once per token, never again on rebuild', (tester) async {
    await open(tester, question: 'Bugungi ishlarim?', token: 't-1');
    expect(repo.asked.map((q) => q.message), ['Bugungi ishlarim?']);
    expect(find.text('Javob: Bugungi ishlarim?'), findsOneWidget);
    expect(find.byType(AiParticleOrb), findsNothing, reason: 'straight into the conversation');
    // Sahifa qayta qurilsa (masalan, tema yoki router yangilandi) — yana yuborilmaydi.
    await tester.pumpWidget(
      lawyerAiTestApp(lawyerAiTestRouter(question: 'Bugungi ishlarim?', token: 't-1'), lawyerAiOverrides(repo: repo)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
    expect(repo.asked, hasLength(1), reason: 'the same token is not used twice');
    // Yangi savol (yangi belgi) — yuboriladi.
    await tester.pumpWidget(
      lawyerAiTestApp(lawyerAiTestRouter(question: 'Yana', token: 't-2'), lawyerAiOverrides(repo: repo)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
    expect(repo.asked.map((q) => q.message), ['Bugungi ishlarim?', 'Yana']);
  });

  testWidgets('"New chat" clears the conversation', (tester) async {
    await open(tester);
    await ask(tester, 'Birinchi');
    expect(find.text('Javob: Birinchi'), findsOneWidget);
    await tester.tap(find.byTooltip(l.lawyerAiNewChat));
    await tester.pumpAndSettle();
    expect(find.text('Javob: Birinchi'), findsNothing);
    expect(find.text(l.lawyerAiIntroTitle), findsOneWidget);
    expect(find.byType(AiParticleOrb), findsOneWidget, reason: 'the ring is back');
    expect(find.byType(AiPromptBar), findsOneWidget, reason: 'the field stays');
  });

  testWidgets('the send circle wakes only while typing; its tap target is 48 pt; the keyboard stays open', (
    tester,
  ) async {
    await open(tester);
    final button = find.byTooltip(l.commonSend);
    expect(tester.getSize(button), const Size(48, 48));
    Icon icon() => tester.widget<Icon>(find.descendant(of: button, matching: find.byType(Icon)));
    expect(icon().icon, AppIcons.send);
    expect(icon().color!.a, lessThan(0.5), reason: 'dim while empty');
    await tester.tap(button);
    await tester.pump();
    expect(repo.asked, isEmpty, reason: 'nothing to send');
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    expect(icon().color!.a, 1);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.asked.single.message, 'x');
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue, reason: 'next question');
  });

  test('the screen keeps its constructor for the router', () {
    const screen = LawyerAiScreen(question: 'q', token: 't');
    expect(screen.question, 'q');
    expect(screen.token, 't');
  });
}
