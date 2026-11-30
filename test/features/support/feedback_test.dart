import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/support/data/support_repository.dart';
import 'package:tezkor_himoya_app/features/support/logic/feedback_form.dart';
import 'package:tezkor_himoya_app/features/support/logic/feedback_shot.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../profile/account_test_kit.dart';
import 'support_fakes.dart';

// «Xato va takliflar» (2026-11-23, web `dash/FeedbackPage`): tur, bo'lim,
// mavzu ≥ 3, tafsilot ≥ 10, skrinshot (JPEG'ga siqiladi → data URL),
// "javob berilganda xabar bering"; `POST /support/tickets` tanasi — source
// `feedback_*` va `context` (tur, bo'lim, sahifa, rol, skrinshot). Yuborilgan
// murojaatlar ro'yxati — `feedback*` bo'yicha. Joylashuv — haqiqiy shriftlar.

/// [w]×[h] PNG (shaffof burchak bilan).
Uint8List _png(int w, int h) {
  final image = img.Image(width: w, height: h, numChannels: 4);
  img.fill(image, color: img.ColorRgba8(0, 85, 240, 255));
  image.setPixelRgba(0, 0, 0, 0, 0, 0);
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  group('rules', () {
    test('kind → source, category, priority, feedback_type', () {
      expect(FeedbackKind.bug.source, 'feedback_bug');
      expect(FeedbackKind.idea.source, 'feedback_suggestion');
      expect(FeedbackKind.other.source, 'feedback_other');
      expect(FeedbackKind.bug.category, 'technical');
      expect(FeedbackKind.idea.category, 'general');
      expect(FeedbackKind.bug.priority, 'high');
      expect(FeedbackKind.other.priority, 'normal');
      expect(FeedbackKind.idea.feedbackType, 'suggestion');
      expect(FeedbackKind.ofSource('feedback_other'), FeedbackKind.other);
      expect(FeedbackKind.ofSource('feedback_bug'), FeedbackKind.bug);
    });

    test('modules per role (web portal sections, without feedback itself)', () {
      final client = feedbackModulesFor(AppRole.client).map((m) => m.key).toList();
      expect(client.first, 'dashboard');
      expect(client, containsAll(['sos', 'marketplaceOrders', 'profile']));
      expect(client, isNot(contains('subscription')));
      expect(client, isNot(contains('feedback')));
      final advocate = feedbackModulesFor(AppRole.advocate);
      expect(advocate.firstWhere((m) => m.key == 'newOrders').pageUrl('advocate'), '/portal/advocate/opportunities');
      expect(advocate.map((m) => m.key), contains('organization'));
      final lawyer = feedbackModulesFor(AppRole.lawyer);
      expect(lawyer.firstWhere((m) => m.key == 'newOrders').pageUrl('lawyer'), '/portal/lawyer/marketplace');
      expect(lawyer.firstWhere((m) => m.key == 'messages').pageUrl('lawyer'), '/portal/lawyer/chat');
      expect(lawyer.first.pageUrl('lawyer'), '/portal/lawyer');
    });

    test('context body', () {
      final ctx = feedbackContext(
        kind: FeedbackKind.idea,
        module: const FeedbackModule('cases', 'cases'),
        role: AppRole.advocate,
        notifyWhenAnswered: false,
        shot: const FeedbackShot(name: 'a.jpg', dataUrl: 'data:image/jpeg;base64,AA'),
      );
      expect(ctx, {
        'feedback_type': 'suggestion',
        'module': 'cases',
        'page_url': '/portal/advocate/cases',
        'role': 'advocate',
        'notify_when_answered': false,
        'screenshot': {'name': 'a.jpg', 'mime': 'image/jpeg', 'data_url': 'data:image/jpeg;base64,AA'},
      });
      expect(
        feedbackContext(
          kind: FeedbackKind.bug,
          module: const FeedbackModule('dashboard', ''),
          role: AppRole.client,
          notifyWhenAnswered: true,
        ).containsKey('screenshot'),
        isFalse,
      );
    });
  });

  group('screenshot', () {
    testWidgets('a big PNG becomes a JPEG data URL no larger than 1600 px', (tester) async {
      final url = (await tester.runAsync(() => feedbackShotDataUrl(_png(2400, 1200))))!;
      expect(url, startsWith('data:image/jpeg;base64,'));
      final bytes = base64Decode(url.substring(url.indexOf(',') + 1));
      final decoded = img.decodeJpg(bytes)!;
      expect(decoded.width, 1600);
      expect(decoded.height, 800);
    });

    testWidgets('a small image keeps its size; not an image → error', (tester) async {
      final url = (await tester.runAsync(() => feedbackShotDataUrl(_png(300, 200))))!;
      final decoded = img.decodeJpg(base64Decode(url.substring(url.indexOf(',') + 1)))!;
      expect((decoded.width, decoded.height), (300, 200));
      Object? error;
      await tester.runAsync(() async {
        try {
          await feedbackShotDataUrl(Uint8List.fromList(utf8.encode('hello, not an image')));
        } catch (e) {
          error = e;
        }
      });
      expect(error, isA<FeedbackShotError>());
      expect((error! as FeedbackShotError).problem, FeedbackShotProblem.type);
    });

    test('too big', () async {
      expect(
        () => feedbackShotDataUrl(Uint8List(feedbackShotMaxBytes + 1)),
        throwsA(isA<FeedbackShotError>().having((e) => e.problem, 'problem', FeedbackShotProblem.tooBig)),
      );
    });
  });

  group('SupportFeedbackScreen', () {
    late FakeSupportApi api;

    List<Override> overrides({String role = 'advokat'}) => [
      sessionProvider.overrideWith(() => KitSession(role: role)),
      userSocketProvider.overrideWithValue(FakeUserSocket()),
      supportRepositoryProvider.overrideWithValue(SupportRepository(api)),
    ];

    setUp(() {
      api = FakeSupportApi();
      api.ticketRows.addAll([
        {...ticketJson('f1', subject: 'Kalendar ochilmayapti', status: 'claimed'), 'source': 'feedback_bug'},
        {...ticketJson('f2', subject: 'Qorong\'i tema', status: 'resolved'), 'source': 'feedback_suggestion'},
        ticketJson('s1', subject: 'Oddiy savol'),
      ]);
    });

    testWidgets('validation, then the exact ticket body; the form clears', (tester) async {
      final l = kitL10n('uz');
      const shot = FeedbackShot(name: 'shot.jpg', dataUrl: 'data:image/jpeg;base64,/9j/AA==');
      await pumpAccount(
        tester,
        SupportFeedbackScreen(pickShot: () async => shot),
        overrides: overrides(),
        height: 2600,
      );
      // Ro'yxatda faqat «Xato va takliflar» murojaatlari.
      expect(find.text('Kalendar ochilmayapti'), findsOneWidget);
      expect(find.text('Qorong\'i tema'), findsOneWidget);
      expect(find.text('Oddiy savol'), findsNothing);

      await tester.tap(find.text(l.supportFbSend));
      await tester.pumpAndSettle();
      expect(find.text(l.supportFbNeedSubject), findsOneWidget);
      expect(find.text(l.supportFbNeedDetails), findsOneWidget);
      expect(api.created, isEmpty);

      await tester.tap(find.text(l.supportFbKindIdea));
      await tester.tap(find.text(l.supportFbModDashboard));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.supportFbModCases).last);
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '  Kalendar  ');
      await tester.enterText(fields.at(1), 'Sud majlisini qo\'shib bo\'lmayapti');
      await tester.tap(find.text(l.supportFbShotChoose));
      await tester.pumpAndSettle();
      expect(find.text('shot.jpg'), findsOneWidget);
      await tester.tap(find.text(l.supportFbNotify));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.supportFbSend));
      await tester.pumpAndSettle();

      final body = api.created.single;
      expect(body['subject'], 'Kalendar');
      expect(body['message'], 'Sud majlisini qo\'shib bo\'lmayapti');
      expect(body['category'], 'general');
      expect(body['priority'], 'normal');
      expect(body['source'], 'feedback_suggestion');
      expect(body['context'], {
        'feedback_type': 'suggestion',
        'module': 'cases',
        'page_url': '/portal/advocate/cases',
        'role': 'advocate',
        'notify_when_answered': false,
        'screenshot': {'name': 'shot.jpg', 'mime': 'image/jpeg', 'data_url': 'data:image/jpeg;base64,/9j/AA=='},
      });
      // "Murojaatingiz yuborildi" oynasi (15-band) — raqami bilan; "Ajoyib!" dan keyin forma tozalanadi.
      expect(find.text(l.supportFbSentPlain), findsOneWidget);
      expect(find.text(l.supportFbDoneText('SUP-0099')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('process-done-button')));
      await tester.pumpAndSettle();
      expect(find.text('shot.jpg'), findsNothing, reason: 'the form is cleared');
      await closeAccount(tester);
    });

    testWidgets('a bad screenshot says why; empty history and its error state', (tester) async {
      final l = kitL10n('uz');
      api.ticketRows.clear();
      await pumpAccount(
        tester,
        SupportFeedbackScreen(pickShot: () async => throw const FeedbackShotError(FeedbackShotProblem.type)),
        overrides: overrides(role: 'client'),
        height: 2600,
      );
      expect(find.text(l.supportFbListEmpty), findsOneWidget);
      await tester.tap(find.text(l.supportFbShotChoose));
      await tester.pumpAndSettle();
      expect(find.text(l.supportFbShotBadType), findsOneWidget);
      await closeAccount(tester);

      api.ticketsError = Exception('offline');
      await pumpAccount(tester, const SupportFeedbackScreen(), overrides: overrides(), height: 2600);
      expect(find.text(l.supportFbListError), findsOneWidget);
      await closeAccount(tester);
    });

    testWidgets('leaving with text asks first; "discard" closes the page once', (tester) async {
      final l = kitL10n('uz');
      await pumpAccount(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SupportFeedbackScreen())),
            child: const Text('open'),
          ),
        ),
        overrides: overrides(),
        height: 2600,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Kalendar');
      await tester.pumpAndSettle();
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      await nav.maybePop();
      await tester.pumpAndSettle();
      expect(find.text(l.commonDiscardTitle), findsOneWidget);
      await tester.tap(find.text(l.commonDiscardConfirm));
      await tester.pumpAndSettle();
      expect(find.byType(SupportFeedbackScreen), findsNothing);
      expect(find.text(l.commonDiscardTitle), findsNothing);
      expect(find.text('open'), findsOneWidget);
      await closeAccount(tester);
    });

    testWidgets('the route ?kind=feedback is recognized', (tester) async {
      await pumpAccount(tester, Builder(builder: (context) => Text('${isSupportFeedbackRoute(context)}')));
      expect(find.text('false'), findsOneWidget);
      await closeAccount(tester);
    });

    group('layout', () {
      setUpAll(loadPreviewFonts);
      for (final width in kitWidths) {
        for (final lang in kitLangs) {
          for (final scale in kitScales) {
            testWidgets('feedback page is whole ($width pt, $lang, ×$scale)', (tester) async {
              await pumpAccount(
                tester,
                SupportFeedbackScreen(
                  pickShot: () async =>
                      const FeedbackShot(name: 'skrinshot_2026-11-23_09-41.jpg', dataUrl: 'data:image/jpeg;base64,AA'),
                ),
                overrides: overrides(role: lang == 'ru' ? 'yurist' : 'advokat'),
                width: width,
                height: 3600 * scale + 800,
                lang: lang,
                scale: scale,
              );
              final l = kitL10n(lang);
              await tester.tap(find.text(l.supportFbSend));
              await tester.pumpAndSettle();
              await tester.tap(find.text(l.supportFbShotChoose));
              await tester.pumpAndSettle();
              expectNothingCut(tester, '$width $lang ×$scale');
              expectFieldsWhole(tester, 'feedback');
              expectTapTargets(tester, 'feedback');
              await closeAccount(tester);
            });
          }
        }
      }

      testWidgets('dark theme', (tester) async {
        await pumpAccount(
          tester,
          const SupportFeedbackScreen(),
          overrides: overrides(),
          dark: true,
          width: 320,
          height: 5000,
          scale: 1.3,
        );
        expectNothingCut(tester, 'dark');
        await closeAccount(tester);
      });
    });
  });
}
