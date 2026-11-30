import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_drafts_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_text_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_context_bar.dart';

import 'lawyer_ai_fakes.dart';

// TH AI ish konteksti bilan (2026-11-23): havoladagi buyurtma, "Kontekstni
// uzish", sahifaga mos savollar, qoralamani faqat tasdiqdan keyin saqlash,
// "Qoralamalar", baholash va "Matn bo'yicha tahlil".

final _orderLink = lawyerAiAboutRoute(
  pageId: 'lawyer_work_detail',
  entityType: 'service_order',
  entityId: 'o-1',
  title: 'ISH-20261121-0042',
  context: {'phase': 'working'},
);

Map<String, dynamic> _withDraft(LawyerAiQuestion q) => {
  'answer': 'Mijozga javob tayyor.',
  'actions': [
    {
      'action_id': 'a1',
      'type': 'draft_client_reply',
      'title': 'Mijozga javob',
      'payload': {'content': 'Hurmatli mijoz, ishonchnoma nusxasini yuboring.'},
    },
    {'id': 'nav', 'type': 'open_page', 'title': 'Buyurtmani ochish', 'route': '/portal/advocate/cases'},
  ],
};

void main() {
  late FakeLawyerAiRepository repo;
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => repo = FakeLawyerAiRepository());

  Future<void> open(WidgetTester tester, {String link = '', String role = 'advokat'}) async {
    tester.view.physicalSize = const Size(393 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(lawyerAiTestApp(lawyerAiTestRouter(link: link), lawyerAiOverrides(repo: repo, role: role)));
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

  group('context', () {
    testWidgets('an order link: the bar "Buyurtma · ISH-…", order prompts and the order in the request', (
      tester,
    ) async {
      await open(tester, link: _orderLink);
      expect(find.byType(AiParticleOrb), findsOneWidget, reason: 'the night page with the sand ring');
      expect(find.byType(LawyerAiContextBar), findsOneWidget);
      final bar = find.byType(LawyerAiContextBar);
      expect(
        tester.getTopLeft(bar).dy,
        greaterThan(tester.getCenter(find.text(l.lawyerAiIntroTitle)).dy),
        reason: 'the context card sits under the ring',
      );
      expect(find.descendant(of: bar, matching: find.text(l.lawyerAiCtxOrder)), findsOneWidget);
      expect(find.descendant(of: bar, matching: find.text('ISH-20261121-0042')), findsOneWidget);
      expect(find.text(l.lawyerAiPromptSummarizeRequest), findsOneWidget);
      expect(find.text(l.lawyerAiPromptClientReply), findsOneWidget);
      expect(find.text(l.lawyerAiPromptPrioritize), findsNothing, reason: 'general prompts hidden with a work');
      await revealOnLanding(tester, find.text(l.lawyerAiPromptSummarizeRequest));
      await tester.tap(find.text(l.lawyerAiPromptSummarizeRequest));
      await tester.pumpAndSettle();
      final q = repo.asked.single;
      expect(q.message, l.lawyerAiPromptSummarizeRequest);
      expect(find.byType(LawyerAiContextBar), findsOneWidget, reason: 'pinned under the header in the conversation');
      final body = lawyerAiBody(q);
      expect(body['entity_type'], 'service_order');
      expect(body['entity_id'], 'o-1');
      expect((body['current_page'] as Map)['page_id'], 'lawyer_work_detail');
      expect((body['current_page'] as Map)['context'], {'phase': 'working', 'panel': 'ai_copilot'});
    });

    testWidgets('detach: the next question is general, the bar says so; restore brings the work back', (tester) async {
      await open(tester, link: _orderLink);
      await tester.tap(find.text(l.lawyerAiDetach));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiCtxDetached), findsOneWidget);
      expect(find.text(l.lawyerAiAttach), findsOneWidget);
      expect(find.text(l.lawyerAiPromptPrioritize), findsOneWidget, reason: 'general prompts without the work');
      await ask(tester, 'Umumiy savol');
      expect(lawyerAiBody(repo.asked.last)['entity_id'], '');
      expect(lawyerAiBody(repo.asked.last)['entity_type'], '');
      await tester.tap(find.text(l.lawyerAiAttach));
      await tester.pumpAndSettle();
      await ask(tester, 'Yana');
      expect(lawyerAiBody(repo.asked.last)['entity_id'], 'o-1');
    });

    testWidgets('no context (home): no bar, home prompts', (tester) async {
      await open(tester);
      expect(find.byType(LawyerAiContextBar), findsNothing);
      expect(find.text(l.lawyerAiPromptPrioritize), findsOneWidget);
    });
  });

  group('saving a suggested draft', () {
    testWidgets('nothing is saved until the sheet is confirmed; then the order and the page go along', (tester) async {
      repo.answer = _withDraft;
      await open(tester, link: _orderLink);
      await ask(tester, 'Mijozga javob yozing');
      expect(find.text('Mijozga javob'), findsOneWidget);
      expect(find.text(l.lawyerAiActionManual), findsOneWidget, reason: 'a non-draft action is only shown');
      await tester.ensureVisible(find.text(l.lawyerAiActionSave));
      await tester.tap(find.text(l.lawyerAiActionSave));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiActionConfirmTitle), findsOneWidget);
      expect(repo.saved, isEmpty, reason: 'only after the confirmation');
      // Bekor qilinsa — saqlanmaydi.
      await tester.tap(find.text(l.commonCancel));
      await tester.pumpAndSettle();
      expect(repo.saved, isEmpty);
      await tester.tap(find.text(l.lawyerAiActionSave));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.lawyerAiActionConfirm));
      await tester.pumpAndSettle();
      final saved = repo.saved.single;
      expect(saved.actionId, 'a1');
      expect(saved.actionType, 'draft_client_reply');
      expect(saved.title, 'Mijozga javob');
      expect(saved.content, 'Hurmatli mijoz, ishonchnoma nusxasini yuboring.');
      expect(saved.entity, const LawyerAiEntity(LawyerAiEntityType.serviceOrder, 'o-1'));
      expect(saved.surface, LawyerAiSurface.workDetail);
      expect(find.text(l.lawyerAiActionSaved), findsOneWidget);
      expect(find.text(l.lawyerAiActionViewDrafts), findsOneWidget);
    });

    testWidgets('confirmation required and not executed answers; an error offers saving again', (tester) async {
      repo.answer = _withDraft;
      var reply = <String, dynamic>{'status': 'confirmation_required'};
      repo.saveReply = (_) => reply;
      await open(tester);
      await ask(tester, 'Qoralama');
      Future<void> save(String button) async {
        await tester.ensureVisible(find.text(button));
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.lawyerAiActionConfirm).last);
        await tester.pumpAndSettle();
      }

      await save(l.lawyerAiActionSave);
      expect(find.text(l.lawyerAiActionConfirmRequired), findsOneWidget);
      reply = {'status': 'not_executed'};
      await save(l.lawyerAiActionConfirm);
      expect(find.text(l.lawyerAiActionNotExecuted), findsOneWidget);
      expect(repo.saved, hasLength(2));
    });

    testWidgets('a save error stays on the card with the reason', (tester) async {
      repo.answer = _withDraft;
      repo.saveReply = (_) => ApiError(404);
      await open(tester);
      await ask(tester, 'Qoralama');
      await tester.ensureVisible(find.text(l.lawyerAiActionSave));
      await tester.tap(find.text(l.lawyerAiActionSave));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.lawyerAiActionConfirm));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiErrNotFound), findsOneWidget);
      expect(find.text(l.lawyerAiActionSave), findsOneWidget, reason: 'can try again');
    });
  });

  group('drafts', () {
    testWidgets('the menu opens drafts for this work; copy and expand work', (tester) async {
      repo.draftItems = [
        LawyerAiArtifact.fromJson({
          'id': 'd1',
          'type': 'save_work_plan',
          'title': 'Ish rejasi',
          'content': List.generate(30, (i) => '${i + 1}. Qadam raqami ${i + 1}').join('\n'),
          'created_at': '2026-11-22T10:00:00Z',
        }),
      ];
      await open(tester, link: _orderLink);
      await tester.tap(find.byTooltip(l.lawyerAiMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.lawyerAiDrafts));
      await tester.pumpAndSettle();
      expect(find.byType(LawyerAiDraftsScreen), findsOneWidget);
      expect(repo.draftQueries, ['service_order:o-1']);
      expect(find.text(l.lawyerAiDraftsFor('ISH-20261121-0042')), findsOneWidget);
      expect(find.text('Ish rejasi'), findsOneWidget);
      expect(find.text(l.lawyerAiShowAll), findsOneWidget);
      await tester.tap(find.text(l.lawyerAiShowAll));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiShowLess), findsOneWidget);
    });

    testWidgets('detached: all drafts; empty and error states', (tester) async {
      await open(tester, link: _orderLink);
      expect(repo.draftQueries, ['service_order:o-1'], reason: 'recent drafts of this work on the empty page');
      repo.draftsError = ApiError.network();
      await tester.tap(find.text(l.lawyerAiDetach));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l.lawyerAiMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.lawyerAiDrafts).last);
      await tester.pumpAndSettle();
      expect(repo.draftQueries, ['service_order:o-1', 'none'], reason: 'the page shares the detached list');
      expect(find.text(l.commonRetry), findsOneWidget);
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiDraftsEmpty), findsOneWidget);
      expect(find.text(l.lawyerAiDraftsEmptyHint), findsOneWidget);
    });
  });

  group('rating', () {
    testWidgets('stars, useful and a comment go with the answer request id; the rating can be changed', (tester) async {
      await open(tester);
      await ask(tester, 'Savol');
      await tester.ensureVisible(find.text(l.lawyerAiRate));
      await tester.tap(find.text(l.lawyerAiRate));
      await tester.pumpAndSettle();
      expect(find.text(l.lawyerAiFeedbackTitle), findsOneWidget);
      final send = find.widgetWithText(FilledButton, l.lawyerAiFeedbackSend);
      expect(tester.widget<FilledButton>(send).onPressed, isNull, reason: 'pick a star first');
      await tester.tap(find.byTooltip(l.lawyerAiFeedbackStar(4)));
      await tester.tap(find.text(l.lawyerAiFeedbackUseful));
      await tester.enterText(find.byType(TextField).last, '  Juda foydali  ');
      await tester.pump();
      await tester.tap(send);
      await tester.pumpAndSettle();
      final fb = repo.feedbacks.single;
      expect(fb.requestId, repo.asked.single.requestId);
      expect(fb.rating, 4);
      expect(fb.useful, isTrue);
      expect(fb.comment, 'Juda foydali');
      expect(find.text(l.lawyerAiRated(4)), findsOneWidget);
      expect(find.text(l.lawyerAiFeedbackSent), findsOneWidget);

      // O'zgartirish — avvalgi baho bilan ochiladi; xato oynada qoladi.
      await tester.tap(find.text(l.lawyerAiRated(4)));
      await tester.pumpAndSettle();
      repo.feedbackError = ApiError.network();
      await tester.tap(find.byTooltip(l.lawyerAiFeedbackStar(2)));
      await tester.tap(find.widgetWithText(FilledButton, l.lawyerAiFeedbackSend));
      await tester.pumpAndSettle();
      expect(find.textContaining(l.lawyerAiFeedbackError), findsOneWidget);
      expect(find.text(l.lawyerAiFeedbackTitle), findsOneWidget, reason: 'the sheet stays open');
    });
  });

  group('text tools', () {
    Future<void> openText(WidgetTester tester) async {
      await open(tester);
      await tester.tap(find.byTooltip(l.lawyerAiMenu));
      await tester.pumpAndSettle();
      // Kirish ham sahifada (bo'sh suhbat kartasi), ham "⋮" oynasida — oynadagisi.
      await tester.tap(find.text(l.lawyerAiTextTitle).last);
      await tester.pumpAndSettle();
      expect(find.byType(LawyerAiTextScreen), findsOneWidget);
    }

    testWidgets('tools wait for 8 characters; a tool sends its instruction with the text', (tester) async {
      await openText(tester);
      await tester.tap(find.text(l.lawyerAiToolChronology));
      await tester.pump();
      expect(repo.analyses, isEmpty, reason: 'no text yet');
      expect(find.text(l.lawyerAiTextMin(8)), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Qisqa');
      await tester.pump();
      await tester.tap(find.text(l.lawyerAiToolChronology));
      await tester.pump();
      expect(repo.analyses, isEmpty);
      const facts = '2026-yil 1-martda shartnoma tuzildi, 5-aprelda to\'lov kechiktirildi.';
      await tester.enterText(find.byType(TextField), facts);
      await tester.pump();
      await tester.tap(find.text(l.lawyerAiToolChronology));
      await tester.pumpAndSettle();
      expect(repo.analyses.single.prompt, lawyerAiTextInstruction('uz', LawyerAiTextTool.chronology));
      expect(repo.analyses.single.text, facts);
      expect(find.text('Tahlil natijasi'), findsOneWidget);
      expect(find.text(l.lawyerAiToolChronology), findsWidgets, reason: 'the answer is titled by the tool');
    });

    testWidgets('a free question sends the text as the prompt; errors show the reason', (tester) async {
      await openText(tester);
      await tester.enterText(find.byType(TextField), 'Ishonchnoma muddati qancha bo\'ladi?');
      await tester.pump();
      repo.analyzeError = ApiError(429);
      await tester.scrollUntilVisible(find.text(l.lawyerAiTextAsk), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(l.lawyerAiTextAsk));
      await tester.pumpAndSettle();
      expect(repo.analyses.single.prompt, "Ishonchnoma muddati qancha bo'ladi?");
      expect(repo.analyses.single.text, isNull);
      expect(find.text(l.lawyerAiErrRate), findsOneWidget);
      await tester.scrollUntilVisible(find.text(l.commonRetry), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(repo.analyses, hasLength(2));
      expect(find.text('Tahlil natijasi'), findsOneWidget);
    });
  });
}
