import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_prompt_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_bottom_panel.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'lawyer_ai_fakes.dart';

// TH AI "tungi" sahifasi (2026-11-24 — mijoz AI dizayni) haqiqiy shriftlar
// bilan: bo'sh suhbat (qum halqasi, tayyor savollar, "Matn bo'yicha tahlil",
// "So'nggi qoralamalar", shisha maydon), suhbat (javob, qoralama, "Ochish",
// manbalar, internet xatosi, limit, kutish) va yopiq sahifa — 320 / 375 /
// 393 / 430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2: hech narsa
// "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi, bosiladigan
// joylar ≥ 48 pt.

/// Tayyor suhbat: to'liq javob (sarlavha, ro'yxatlar, qoralama, "Ochish",
/// manbalar), internet xatosi, limit va kutilayotgan savol.
class _Preset extends LawyerAiController {
  _Preset(super.contextKey, this.preset);

  final LawyerAiState preset;

  @override
  LawyerAiState build() => preset;
}

LawyerAiState conversation(DateTime now) => LawyerAiState(
  sessionId: 'ses',
  turns: [
    LawyerAiTurn(
      id: 't1',
      ask: 'Ertangi sud majlisiga nimalarni tayyorlashim kerak? Mijoz hujjatlarini ham tekshirib bering.',
      status: LawyerAiTurnStatus.done,
      startedAt: now,
      reply: LawyerAiReply.fromJson(
        {
          'answer':
              '## Ertangi majlis, ISH #ADV-J7Y7I\n'
              '**Muddat:** 22-noyabr, 10:00. Fuqarolik protsessual kodeksining 159-moddasiga ko\'ra '
              'tomonlar dalillarni oldindan taqdim etadi.\n\n'
              '- Da\'vo arizasi nusxasi va ilovalar\n'
              '- Mijozning ishonchnomasi (amal qilish muddatini tekshiring)\n\n'
              '1. Dalillar ro\'yxatini tuzing\n'
              '2. Guvohlar bilan bog\'laning',
          'navigation': {
            'route': '/portal/advocate/marketplace-orders/{id}',
            'params': {'id': 'o-1'},
            'title': 'Buyurtma ISH #ADV-J7Y7I',
          },
          'sources': [
            {'type': 'system_page', 'id': 'lawyer_dashboard', 'title': 'Yurist paneli'},
            {'type': 'law', 'title': 'Fuqarolik protsessual kodeksi, 159-modda (dalillarni taqdim etish)'},
          ],
          'actions': [
            {
              'id': 'a1',
              'type': 'draft_client_reply',
              'title': 'Mijozga javob qoralamasi',
              'payload': {'content': 'Hurmatli mijoz, ertangi majlis uchun ishonchnoma va pasport nusxasini yuboring.'},
            },
          ],
          'metadata': {'provider': 'local_navigation'},
          'tool_results': [
            {'name': 'get_deadlines', 'ok': false},
          ],
        },
        requestId: 'r1',
        sessionId: 'ses',
      ),
    ),
    LawyerAiTurn(
      id: 't2',
      ask: 'Mijozga javob yozib bering',
      status: LawyerAiTurnStatus.failed,
      startedAt: now,
      failure: LawyerAiFailure.of(ApiError.network()),
    ),
    LawyerAiTurn(
      id: 't3',
      ask: 'Yana bitta savol',
      status: LawyerAiTurnStatus.failed,
      startedAt: now,
      failure: LawyerAiFailure.of(ApiError(402)),
    ),
    LawyerAiTurn(id: 't4', ask: 'Muddatlarni ko\'rsat', status: LawyerAiTurnStatus.sending, startedAt: now),
  ],
);

/// "So'nggi qoralamalar" — uzun nomli qoralamalar.
List<LawyerAiArtifact> _drafts() => [
  LawyerAiArtifact.fromJson({
    'id': 'd1',
    'type': 'draft_client_reply',
    'title': 'Mijozga javob qoralamasi, ertangi uchrashuv va ishonchnoma bo\'yicha',
    'content': 'Hurmatli mijoz...',
    'created_at': '2026-11-22T10:00:00Z',
  }),
  LawyerAiArtifact.fromJson({
    'id': 'd2',
    'type': 'save_evidence_map',
    'title': '',
    'content': 'Xarita',
    'created_at': '2026-10-02T10:00:00Z',
  }),
];

void main() {
  setUpAll(loadPreviewFonts);

  /// Hech bir matn "…" bilan kesilmagan va so'z o'rtasidan bo'linmagan, toshib
  /// chiqish yo'q, bosiladigan joylar ≥ 48 pt.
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
        expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: $type ${box.size.height}');
      }
    }
    // Shisha maydonning yuborish / to'xtatish tugmasi va "Tayyor savollar" kapsulasi.
    for (final e in find.descendant(of: find.byType(AiPromptBar), matching: find.byType(Tooltip)).evaluate()) {
      final box = e.renderObject! as RenderBox;
      expect(box.size.width, greaterThanOrEqualTo(48), reason: '$where: send button');
      expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: send button');
    }
    for (final e in find.byType(LawyerAiPromptsChip).evaluate()) {
      expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: prompts chip');
    }
  }

  Future<AppLocalizations> pumpScreen(
    WidgetTester tester, {
    required double width,
    required String lang,
    required double scale,
    double height = 860,
    LawyerAiState? state,
    LawyerAiAccess access = const LawyerAiAccess(LawyerAiStatus.available),
  }) async {
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    // Yangi ProviderScope (override'lar soni har safar boshqacha bo'lishi mumkin).
    await tester.pumpWidget(const SizedBox());
    final repo = FakeLawyerAiRepository()..draftItems = _drafts();
    await tester.pumpWidget(
      lawyerAiTestApp(
        lawyerAiTestRouter(),
        [
          ...lawyerAiOverrides(repo: repo, access: access),
          if (state != null) lawyerAiProvider.overrideWith2((key) => _Preset(key, state)),
        ],
        locale: previewLocale(lang),
        textScale: scale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open-ai'));
    await tester.pumpAndSettle();
    return AppLocalizations.delegate.load(previewLocale(lang));
  }

  for (final width in [320.0, 375.0, 393.0, 430.0]) {
    testWidgets(
      'empty page (ring, prompts, text analysis, recent drafts, glass field): $width pt, 4 scripts, ×1/1,3/2',
      (tester) async {
        addTearDown(tester.view.reset);
        for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
          for (final scale in [1.0, 1.3, 2.0]) {
            // Uzun sahifa: hamma qism (qoralamalar ham) bir vaqtda quriladi va tekshiriladi.
            final l = await pumpScreen(tester, width: width, lang: lang, scale: scale, height: 2400);
            final where = 'empty $lang $width ×$scale';
            expect(find.byType(AiParticleOrb), findsOneWidget, reason: where);
            expect(find.text(l.lawyerAiRecentDrafts), findsOneWidget, reason: where);
            expect(find.text(l.lawyerAiActionTypeSaveEvidenceMap), findsOneWidget, reason: '$where: untitled draft');
            verify(tester, where);
            // Telefon bo'yi: sarlavha, halqa va pastdagi maydon.
            await pumpScreen(tester, width: width, lang: lang, scale: scale);
            verify(tester, 'empty phone $lang $width ×$scale');
          }
        }
      },
    );

    testWidgets('a conversation (answer, draft, open, sources, offline, limit, waiting): $width pt, 4 scripts', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final l = await pumpScreen(
            tester,
            width: width,
            lang: lang,
            scale: scale,
            height: 3600,
            state: conversation(now),
          );
          final where = 'chat $lang $width ×$scale';
          verify(tester, where);
          expect(find.text(l.commonFeatureUnavailable), findsOneWidget, reason: where);
          expect(find.text(l.commonOfflineTitle), findsOneWidget, reason: where);
          expect(find.byType(AiParticleOrb), findsNothing, reason: where);
        }
      }
    });
  }

  testWidgets('the "not available" page at every width and size', (tester) async {
    addTearDown(tester.view.reset);
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final width in [320.0, 375.0, 393.0, 430.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final l = await pumpScreen(tester, width: width, lang: lang, scale: scale, access: LawyerAiAccess.denied);
          final where = 'denied $lang $width ×$scale';
          verify(tester, where);
          expect(find.text(l.lawyerAiUnavailableTitle), findsOneWidget, reason: where);
        }
      }
    }
  });

  test('lawyer hints: longest first, one per line, the same for advokat and yurist, no "server"', () async {
    for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(previewLocale(lang));
      final v = HintFit.variants(l.lawyerAiHints);
      expect(v.length, greaterThanOrEqualTo(4), reason: lang);
      for (var i = 1; i < v.length; i++) {
        expect(v[i].length, lessThan(v[i - 1].length), reason: '$lang: "${v[i]}" after "${v[i - 1]}"');
      }
      final all = [
        ...v,
        l.lawyerAiErrFailed,
        l.lawyerAiErrOther,
        l.lawyerAiErrTimeout,
        l.lawyerAiErrRate,
        l.lawyerAiErrMode,
        l.lawyerAiUnavailableText,
      ].join(' ').toLowerCase();
      expect(all, isNot(matches(RegExp('server|сервер'))), reason: lang);
      expect(v.first, contains('TH AI'), reason: '$lang: the brand stays Latin');
    }
    final uz = HintFit.variants((await AppLocalizations.delegate.load(const Locale('uz'))).lawyerAiHints);
    // GM matn qoidasi (2026-11-23): «—» siz.
    expect(uz.first, "Ish yoki qonun bo'yicha savolingizni yozing, TH AI yordam beradi");
    expect(uz.last, 'Savolingizni yozing…');
  });

  test('new texts: natural sentences without artificial dashes, in every language', () async {
    for (final lang in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      final l = await AppLocalizations.delegate.load(previewLocale(lang));
      for (final t in [l.lawyerAiPageTitle, l.lawyerAiRecentDrafts, l.lawyerAiSeeAll]) {
        expect(t.trim(), isNotEmpty, reason: lang);
        expect(t, isNot(contains('—')), reason: '$lang: "$t"');
      }
    }
  });
}
