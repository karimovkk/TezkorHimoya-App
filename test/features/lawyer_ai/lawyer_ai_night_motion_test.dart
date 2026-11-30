import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_drafts_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_question_bubble.dart';

import 'lawyer_ai_fakes.dart';

// TH AI "tungi" sahifasining harakati (2026-11-24, mijoz AI sahifasi
// qoidalari): halqa yig'ilgach maydon chiqadi; boshqa tabdan qaytilganda qum
// yana yig'iladi (ustidagi sahifa yopilganda — yo'q); sokin sahifa kadr
// so'ramaydi; "Harakatni kamaytirish"da hammasi darhol; savol yuborilganda
// halqa suhbatga silliq almashadi.

FakeLawyerAiRepository _repo() => FakeLawyerAiRepository()
  ..draftItems = [
    LawyerAiArtifact.fromJson({
      'id': 'd1',
      'type': 'save_work_plan',
      'title': 'Ish rejasi',
      'content': '1. Depozit',
      'created_at': '2026-11-22T10:00:00Z',
    }),
  ];

/// Advokat qobig'i: TH AI tabi va boshqa tab; "Qoralamalar" — ildiz navigatorida.
GoRouter _shellRouter() => GoRouter(
  initialLocation: '/s/ai',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => Scaffold(body: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/s/ai', builder: (_, _) => const LawyerAiScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/s/other', builder: (_, _) => const Text('other'))],
        ),
      ],
    ),
  ],
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Halqa soatini [seconds] gacha 50 ms li kadrlar bilan suradi.
Future<void> _run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += 0.05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Pastdagi qism (savol maydoni) bosiladimi.
bool _fieldShown(WidgetTester tester) => !tester
    .widget<IgnorePointer>(find.ancestor(of: find.byType(AiPromptBar), matching: find.byType(IgnorePointer)).first)
    .ignoring;

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  late AppLocalizations l;

  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('the field comes up after the sand ring assembles; back from another tab the sand gathers again, '
      'back from a page on top (drafts) it stays', (tester) async {
    _phone(tester);
    final router = _shellRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(lawyerAiTestApp(router, lawyerAiOverrides(repo: _repo()), reduceMotion: false));
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(_fieldShown(tester), isFalse, reason: 'the field waits for the ring');
    await _run(tester, 4.2);
    expect(orb.assembled, isTrue);
    expect(_fieldShown(tester), isTrue);

    // "Qoralamalar" (ildiz navigatorida) va orqaga — halqa joyida.
    await tester.tap(find.byTooltip(l.lawyerAiMenu));
    await _run(tester, 0.6);
    await tester.tap(find.text(l.lawyerAiDrafts).last);
    await _run(tester, 0.8);
    expect(find.byType(LawyerAiDraftsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(LawyerAiDraftsScreen))).pop();
    await _run(tester, 0.8);
    expect(orb.assembled, isTrue, reason: 'no replay after a page on top');
    expect(_fieldShown(tester), isTrue);

    // Boshqa tab va qaytish — qum yana sochilib yig'iladi, maydon u bilan chiqadi.
    router.go('/s/other');
    await _run(tester, 0.3);
    router.go('/s/ai');
    await tester.pump(const Duration(milliseconds: 16));
    expect(orb.assembled, isFalse, reason: 'the sand gathers again after a tab switch');
    await tester.pump(const Duration(milliseconds: 16));
    expect(_fieldShown(tester), isFalse);
    await _run(tester, 4.2);
    expect(orb.assembled, isTrue);
    expect(_fieldShown(tester), isTrue);
    await _close(tester);
  });

  testWidgets('a quiet page asks for no frames: the ring rests and the field light stops after its laps', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      lawyerAiTestApp(lawyerAiTestRouter(), lawyerAiOverrides(repo: _repo()), reduceMotion: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    await _run(tester, 4.2);
    expect(orb.ticking, isTrue, reason: 'alive while the ring settles');
    // 7 s tinch (halqa) + maydon nurining ikki aylanishi.
    await _run(tester, 11);
    expect(orb.ticking, isFalse, reason: 'the ring rests');
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no frames at rest');
    await _close(tester);
  });

  testWidgets('Reduce Motion: the ring is assembled at once, the field is there, nothing moves', (tester) async {
    _phone(tester);
    await tester.pumpWidget(lawyerAiTestApp(lawyerAiTestRouter(), lawyerAiOverrides(repo: _repo())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
    final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    expect(orb.assembled, isTrue);
    expect(orb.ticking, isFalse);
    expect(_fieldShown(tester), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await _close(tester);
  });

  testWidgets('a question cross-fades the ring into the conversation', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      lawyerAiTestApp(lawyerAiTestRouter(), lawyerAiOverrides(repo: _repo()), reduceMotion: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await _run(tester, 4.2);
    await tester.enterText(find.byType(TextField), 'Muddatlar qachon?');
    await tester.pump();
    await tester.tap(find.byTooltip(l.commonSend));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(AiParticleOrb), findsOneWidget, reason: 'the ring fades out');
    expect(find.byType(LawyerAiQuestionBubble), findsOneWidget, reason: 'the conversation fades in');
    final fades = find.ancestor(of: find.byType(LawyerAiQuestionBubble), matching: find.byType(FadeTransition));
    expect(fades, findsWidgets);
    await _run(tester, 1);
    expect(find.byType(AiParticleOrb), findsNothing);
    expect(find.text('Javob: Muddatlar qachon?'), findsOneWidget);
    await _close(tester);
  });

  test('the screen stays a ConsumerStatefulWidget for both routes', () {
    expect(const LawyerAiScreen(), isA<ConsumerStatefulWidget>());
  });
}
