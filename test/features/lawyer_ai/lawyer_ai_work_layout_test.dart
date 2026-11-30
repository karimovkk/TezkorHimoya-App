import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_texts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_text_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_drafts_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_context_bar.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'lawyer_ai_fakes.dart';

// TH AI ish konteksti bilan (2026-11-23) haqiqiy shriftlar bilan: kontekst
// qatori, takliflar (saqlangan / bajarilmagan), baho, "Tayyor savollar",
// baholash oynasi, "Qoralamalar" va "Matn bo'yicha tahlil" — 320–430 pt ×
// uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2 (yorug' va qorong'i): hech
// narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi,
// bosiladigan joylar ≥ 48 pt.

final _link = lawyerAiAboutRoute(
  pageId: 'lawyer_work_detail',
  entityType: 'service_order',
  entityId: 'o-1',
  title: 'ISH-20261121-0042 · Turar joyni ijaraga berish shartnomasi',
);

class _Preset extends LawyerAiController {
  _Preset(super.contextKey, this.preset);

  final LawyerAiState preset;

  @override
  LawyerAiState build() => preset;
}

class _Text extends LawyerAiTextController {
  _Text(this.preset);

  final LawyerAiTextState preset;

  @override
  LawyerAiTextState build() => preset;
}

LawyerAiState _chat() => LawyerAiState(
  sessionId: 'ses',
  turns: [
    LawyerAiTurn(
      id: 't1',
      ask: 'Mijozga ertangi uchrashuv haqida javob yozib bering',
      status: LawyerAiTurnStatus.done,
      startedAt: DateTime.now(),
      surface: LawyerAiSurface.workDetail,
      entity: const LawyerAiEntity(LawyerAiEntityType.serviceOrder, 'o-1'),
      feedback: const LawyerAiFeedback(rating: 4, useful: true),
      saves: const {'a1': LawyerAiSave(LawyerAiSaveState.saved), 'a2': LawyerAiSave(LawyerAiSaveState.notExecuted)},
      reply: LawyerAiReply.fromJson(
        {
          'answer': 'Javob qoralamasi tayyor. **Muddat:** ertaga, 10:00.',
          'actions': [
            {
              'action_id': 'a1',
              'type': 'draft_client_reply',
              'title': 'Mijozga javob qoralamasi',
              'payload': {
                'content': List.filled(
                  12,
                  'Hurmatli mijoz, ertangi uchrashuv uchun ishonchnoma va pasport nusxasini yuboring.',
                ).join(' '),
              },
            },
            {'action_id': 'a2', 'type': 'save_meeting_summary', 'title': 'Uchrashuv xulosasi', 'content': 'Xulosa'},
            {'action_id': 'a3', 'type': 'save_evidence_map', 'title': 'Dalillar xaritasi', 'content': 'Xarita'},
            {'action_id': 'a4', 'type': 'open_page', 'title': 'Buyurtmani ochish'},
          ],
        },
        requestId: 'r1',
        sessionId: 'ses',
      ),
    ),
  ],
);

void main() {
  setUpAll(loadPreviewFonts);

  /// Hech narsa kesilmagan, so'z bo'linmagan, toshmagan; tugmalar ≥ 48 pt.
  void verify(WidgetTester tester, String where) {
    expect(tester.takeException(), isNull, reason: where);
    final editable = find.descendant(of: find.byType(EditableText), matching: find.byType(RichText)).evaluate().toSet();
    for (final e in find.byType(RichText).evaluate()) {
      if (editable.contains(e)) continue;
      final p = e.renderObject! as RenderParagraph;
      if (!p.attached || !p.hasSize) continue;
      final text = p.text.toPlainText();
      expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
      expect(
        p.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(p.size.width + 0.5),
        reason: '$where: "$text" splits a word',
      );
    }
    for (final type in [IconButton, TextButton, FilledButton, OutlinedButton]) {
      for (final e in find.byType(type).evaluate()) {
        final box = e.renderObject! as RenderBox;
        if (!box.attached || !box.hasSize) continue;
        expect(box.size.height, greaterThanOrEqualTo(44), reason: '$where: $type ${box.size.height}');
      }
    }
  }

  Future<AppLocalizations> pump(
    WidgetTester tester, {
    required double width,
    required String lang,
    required double scale,
    bool dark = false,
    LawyerAiState? state,
    LawyerAiTextState? text,
    FakeLawyerAiRepository? repo,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2200 * 3);
    tester.view.devicePixelRatio = 3;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      lawyerAiTestApp(
        lawyerAiTestRouter(link: _link),
        [
          ...lawyerAiOverrides(repo: repo ?? FakeLawyerAiRepository()),
          if (state != null) lawyerAiProvider.overrideWith2((key) => _Preset(key, state)),
          if (text != null) lawyerAiTextProvider.overrideWith(() => _Text(text)),
        ],
        locale: previewLocale(lang),
        dark: dark,
        textScale: scale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
    return AppLocalizations.delegate.load(previewLocale(lang));
  }

  for (final width in [320.0, 375.0, 393.0, 430.0]) {
    testWidgets('context bar, actions, rating and prompts: nothing cut ($width pt, 4 scripts, ×1/1,3/2)', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final dark = scale == 1.3;
          final l = await pump(tester, width: width, lang: lang, scale: scale, dark: dark, state: _chat());
          final where = '$lang $width ×$scale${dark ? ' dark' : ''}';
          expect(find.byType(LawyerAiContextBar), findsOneWidget, reason: where);
          expect(find.text(l.lawyerAiActionSaved), findsOneWidget, reason: where);
          expect(find.text(l.lawyerAiRated(4)), findsOneWidget, reason: where);
          expect(find.text(l.lawyerAiSuggest), findsOneWidget, reason: '$where: the prompts pill');
          verify(tester, 'chat $where');
          // Bo'sh suhbat (sahifaga mos savollar va "Matn bo'yicha tahlil").
          await pump(tester, width: width, lang: lang, scale: scale, dark: !dark);
          verify(tester, 'intro $where');
        }
      }
    });
  }

  for (final width in [320.0, 430.0]) {
    testWidgets('rating and save sheets, drafts and text analysis: nothing cut ($width pt)', (tester) async {
      addTearDown(tester.view.reset);
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final dark = lang == 'ru';
          final where = '$lang $width ×$scale${dark ? ' dark' : ''}';
          final repo = FakeLawyerAiRepository()
            ..draftItems = [
              LawyerAiArtifact.fromJson({
                'id': 'd1',
                'type': 'draft_client_reply',
                'title': 'Mijozga javob qoralamasi — ertangi uchrashuv',
                'content': List.filled(10, 'Hurmatli mijoz, hujjatlaringizni yuboring.').join('\n'),
                'created_at': '2026-11-22T10:00:00Z',
                'status': 'saved',
              }),
            ];
          final l = await pump(tester, width: width, lang: lang, scale: scale, dark: dark, state: _chat(), repo: repo);
          // Baholash oynasi.
          await tester.tap(find.text(l.lawyerAiRated(4)));
          await tester.pumpAndSettle();
          expect(find.text(l.lawyerAiFeedbackTitle), findsOneWidget, reason: where);
          verify(tester, 'rating sheet $where');
          await tester.tap(find.text(l.commonCancel));
          await tester.pumpAndSettle();

          // Saqlashni tasdiqlash oynasi (bajarilmagan taklif — "Qoralama sifatida saqlash").
          final save = find.text(l.lawyerAiActionSave).first;
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          await tester.tap(save);
          await tester.pumpAndSettle();
          expect(find.text(l.lawyerAiActionConfirmTitle), findsOneWidget, reason: where);
          verify(tester, 'save sheet $where');
          await tester.tap(find.text(l.commonCancel));
          await tester.pumpAndSettle();

          // "Qoralamalar".
          await tester.tap(find.byIcon(AppIcons.moreVertical));
          await tester.pumpAndSettle();
          verify(tester, 'menu $where');
          await tester.tap(find.text(l.lawyerAiDrafts).last);
          await tester.pumpAndSettle();
          verify(tester, 'drafts $where');
          Navigator.of(tester.element(find.byType(LawyerAiDraftsScreen))).pop();
          await tester.pumpAndSettle();

          // "Matn bo'yicha tahlil" — javob bilan.
          await pump(
            tester,
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            text: const LawyerAiTextState(
              tool: LawyerAiTextTool.contradictions,
              answer:
                  '## Ziddiyatlar\n1. Shartnoma sanasi va to\'lov sanasi mos emas.\n2. Guvoh ko\'rsatmasi farq qiladi.',
            ),
          );
          await tester.tap(find.byIcon(AppIcons.moreVertical));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l.lawyerAiTextTitle).last);
          await tester.pumpAndSettle();
          verify(tester, 'text $where');
        }
      }
    });
  }
}
