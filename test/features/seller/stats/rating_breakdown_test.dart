// "Natijalarim" → Reyting: o'z reytingi tarkibi (web `RatingBreakdown`,
// `sellerRatingOf`) — `GET /marketplace/me/rating` o'qilishi (omillar tartibi,
// ulushlar, yangi advokat bayrog'i, jarimalar, qoidalar versiyasi), 5…1 yulduz
// taqsimoti, o'rtacha javob vaqti ko'rinishi; kartalar: taqsimot chiziqlari,
// omillar (nom, ulush, izoh, ball, chiziq), jarimalar, ko'rsatkich qatorlari,
// sharh ostidagi javob. Haqiqiy shriftlar bilan 320–430 pt × uz / uz_Cyrl /
// ru / en × matn ×1 / ×1,3 / ×2, yorug' va qorong'i — hech narsa "…" bilan
// kesilmaydi, so'z bo'linmaydi, toshmaydi. Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_breakdown_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_facts_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_rating_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_review_tile.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Backendning to'liq javobi (production shakli, 2026-11 — omillar, ulushlar,
/// jarimalar, ko'rsatkichlar).
Map<String, dynamic> ratingJson({
  String status = 'rated',
  bool coldStart = false,
  Map<String, dynamic>? penalties = const {'substantiated_complaints': 2, 'complaint_points': 6},
}) => {
  'rating_status': status,
  'public_rating': 4.7,
  'ranking_score': 87.4,
  'reviews_count': 17,
  'unrated_display': 'Yangi',
  'components': {
    // Ataylab boshqa tartibda va noma'lum omil bilan.
    'verified_achievements': 40,
    'client_reviews': 92.4,
    'response_score': 78,
    'completion_rate': 100,
    'acceptance_rate': 64,
    'verified_experience': 55,
    'sla': 120,
  },
  'weights': {
    'client_reviews': 30,
    'completion_rate': 20,
    'acceptance_rate': 15,
    'response_score': 15,
    'verified_experience': 12.5,
    'verified_achievements': 7.5,
    'cold_start_replaces_client_reviews': coldStart,
  },
  'penalties': ?penalties,
  'metrics': {
    'completed_orders': 12,
    'terminal_orders': 15,
    'average_response_seconds': 840,
    'verified_experience_years': 6,
  },
  'calculated_at': '2026-11-21T09:30:00Z',
  'policy_version': 3,
};

void main() {
  group('OwnRating.fromJson — tarkib', () {
    test('omillar — ma\'lum tartibda, keyin boshqalari; ball 0–100 oralig\'ida', () {
      final r = OwnRating.fromJson(ratingJson());
      expect(r.components.map((c) => c.key), [
        'client_reviews',
        'completion_rate',
        'acceptance_rate',
        'response_score',
        'verified_experience',
        'verified_achievements',
        'sla',
      ]);
      expect(r.components.first.score, 92.4);
      expect(r.components.last.score, 100, reason: '120 → 100');
      expect(r.rankingScore, 87.4);
      expect(r.policyVersion, 3);
      expect(r.completedOrders, 12);
      expect(r.terminalOrders, 15);
      expect(r.responseSeconds, 840);
      expect(r.experienceYears, 6);
    });

    test('ulushlar — faqat sonlar; yangi advokat bayrog\'i alohida', () {
      final r = OwnRating.fromJson(ratingJson(coldStart: true));
      expect(r.weights, {
        'client_reviews': 30,
        'completion_rate': 20,
        'acceptance_rate': 15,
        'response_score': 15,
        'verified_experience': 12.5,
        'verified_achievements': 7.5,
      });
      expect(r.coldStart, isTrue);
      expect(r.weightOf('sla'), isNull);
      expect(OwnRating.fromJson(ratingJson()).coldStart, isFalse);
    });

    test('jarimalar: sonlar va ballar; berilmagan — null; hammasi 0 — "toza"', () {
      final p = OwnRating.fromJson(ratingJson()).penalties!;
      expect((p.complaints, p.complaintPoints), (2, 6));
      expect(p.clean, isFalse);
      expect(OwnRating.fromJson(ratingJson(penalties: null)).penalties, isNull);
      expect(OwnRating.fromJson(ratingJson(penalties: const {})).penalties!.clean, isTrue);
    });

    test('bo\'sh yoki eski javob — tarkibsiz (xato emas)', () {
      final r = OwnRating.fromJson(const {'rating_status': 'unrated'});
      expect(r.components, isEmpty);
      expect(r.weights, isEmpty);
      expect(r.coldStart, isFalse);
      expect(r.penalties, isNull);
      expect(r.policyVersion, isNull);
      expect(r.rated, isFalse);
    });

    test('qiymat bo\'yicha tenglik (provayder bir xil javobda qayta qurmaydi)', () {
      expect(OwnRating.fromJson(ratingJson()), OwnRating.fromJson(ratingJson()));
      expect(OwnRating.fromJson(ratingJson()), isNot(OwnRating.fromJson(ratingJson(coldStart: true))));
    });
  });

  group('yordamchilar', () {
    test('baholar taqsimoti: 5 → 1, yaxlitlangan; 0 sanalmaydi', () {
      expect(ratingDistributionOf(const [5, 4.6, 4, 3.4, 1, 0, 0.2, 5]), [3, 1, 1, 0, 1]);
      expect(ratingDistributionOf(const []), [0, 0, 0, 0, 0]);
    });

    test('javob vaqti: daqiqa (kamida 1) yoki o\'ndan bir soat (web fmtWait)', () {
      expect(responseTimeOf(840), (minutes: 14, hours: null));
      expect(responseTimeOf(10), (minutes: 1, hours: null));
      expect(responseTimeOf(3540), (minutes: 59, hours: null));
      expect(responseTimeOf(5400), (minutes: null, hours: 1.5));
      expect(responseTimeOf(7200), (minutes: null, hours: 2));
    });

    test('son ko\'rinishi: butun — butun, kasr — vergul bilan (en — nuqta)', () {
      expect(ResultsBreakdownCard.number(30, 'uz'), '30');
      expect(ResultsBreakdownCard.number(12.5, 'uz'), '12,5');
      expect(ResultsBreakdownCard.number(12.5, 'en'), '12.5');
      expect(ResultsBreakdownCard.number(2.04, 'ru'), '2');
    });
  });

  group('MD 2026-11-26 §7: breakdown va rules_text', () {
    setUpAll(loadPreviewFonts);

    Map<String, dynamic> v4({bool unrated = false}) => {
      ...ratingJson(status: unrated ? 'unrated' : 'rated'),
      'policy_revision': '2026-11-26a',
      'breakdown': [
        {
          'key': 'client_reviews',
          'label': 'Mijoz baholari',
          'label_i18n': {'uz': 'Mijoz baholari', 'ru': 'Оценки клиентов', 'en': 'Client reviews'},
          'value': unrated ? null : 80,
          'weight': 40,
        },
        {'key': 'new_factor', 'label': 'Yangi omil', 'value': 55.5, 'weight': 10},
      ],
      'rules_text': 'Reyting har kuni yangilanadi.',
      'rules_text_i18n': {'uz': 'Reyting har kuni yangilanadi.', 'ru': 'Рейтинг обновляется ежедневно.'},
    };

    test('server list, order, labels and weights win over components; nothing recalculated', () {
      final r = OwnRating.fromJson(v4(), lang: 'ru');
      expect(r.components.map((c) => c.key), ['client_reviews', 'new_factor']);
      expect(r.components.first.label, 'Оценки клиентов');
      expect(r.components.last.label, 'Yangi omil', reason: 'no ru label — plain label');
      expect(r.components.first.score, 80);
      expect(r.weights, {'client_reviews': 40, 'new_factor': 10});
      expect(r.rulesText, 'Рейтинг обновляется ежедневно.');
      expect(r.policyRevision, '2026-11-26a');
      expect(r.policyVersion, 3);
      expect(r.ratingStatus, 'rated');
      expect(OwnRating.fromJson(v4(), lang: 'en').rulesText, 'Reyting har kuni yangilanadi.');
    });

    test('unrated: missing value — no score (not 0 shown as a score)', () {
      final f = OwnRating.fromJson(v4(unrated: true)).components.first;
      expect(f.hasValue, isFalse);
      expect(OwnRating.fromJson(ratingJson()).components.first.hasValue, isTrue, reason: 'old shape');
      expect(OwnRating.fromJson(ratingJson()).rulesText, '');
    });

    testWidgets('card: server labels, "—" without a bar, rules text at the bottom', (tester) async {
      await _pump(tester, Scaffold(body: ResultsBreakdownCard(rating: OwnRating.fromJson(v4(unrated: true)))));
      expect(find.text('Mijoz baholari'), findsOneWidget);
      expect(find.text('Yangi omil'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.byType(ResultsBar), findsOneWidget, reason: 'only the factor with a value has a bar');
      expect(find.text('Reyting har kuni yangilanadi.'), findsOneWidget);
      _expectWhole(tester, 'v4');
    });
  });

  group('kartalar', () {
    setUpAll(loadPreviewFonts);

    testWidgets('omillar: nom, ulush, izoh, ball va chiziq; noma\'lum omil — "Muddatlarga rioya"', (tester) async {
      final l = await _pump(tester, const _All(coldStart: false));
      expect(find.text(l.sellerStatsBreakdownLead), findsOneWidget);
      expect(find.text(l.sellerStatsFactorClientReviews), findsOneWidget);
      expect(find.text('92'), findsOneWidget, reason: '92,4 → 92');
      expect(find.text('${l.sellerStatsWeight('30%')} · ${l.sellerStatsHintClientReviews}'), findsOneWidget);
      expect(find.text('${l.sellerStatsWeight('12,5%')} · ${l.sellerStatsHintExperience}'), findsOneWidget);
      expect(find.text(l.sellerStatsFactorSla), findsOneWidget);
      // Rasmiy bo'lmagan omilda ulush ham, izoh ham yo'q.
      expect(find.text(l.sellerStatsColdStart), findsNothing, reason: 'rated — no cold start note');
      // Jarimalar: sonlar va ayirilgan ballar (qizil emas).
      expect(find.text(l.sellerStatsPenComplaints(2)), findsOneWidget);
      expect(find.text('−6'), findsOneWidget);
      final minus = tester.widget<Text>(find.text('−6'));
      final theme = Theme.of(tester.element(find.text('−6')));
      expect(minus.style?.color, isNot(theme.colorScheme.error));
      _expectWhole(tester, 'breakdown');
    });

    testWidgets('yangi advokat: "Mijoz baholari" ulushi izohi; jarima yo\'q — bir qator', (tester) async {
      final l = await _pump(tester, const _All(coldStart: true, clean: true));
      expect(find.text(l.sellerStatsColdStart), findsOneWidget);
      expect(find.text(l.sellerStatsNoPenalties), findsOneWidget);
      expect(find.text(l.sellerStatsPenComplaints(0)), findsNothing);
    });

    testWidgets('ko\'rsatkichlar: o\'rin bali, 12 / 15, 14 daqiqa, 6 yil, hisoblangan sana va qoidalar', (
      tester,
    ) async {
      final l = await _pump(tester, const _All());
      expect(find.text(l.sellerStatsRanking), findsOneWidget);
      expect(find.text('87'), findsOneWidget);
      expect(find.text(l.sellerStatsCompletedValue(12, 15).replaceAll(' ', '\u00A0')), findsOneWidget);
      expect(find.text(l.sellerStatsMinutes(14).replaceAll(' ', ' ')), findsOneWidget);
      expect(find.text(l.sellerStatsYears('6').replaceAll(' ', ' ')), findsOneWidget);
      // Qoidalar versiyasi ("v3") — ichki atama, ko'rsatilmaydi (2026-11-23).
      expect(find.textContaining(l.sellerStatsPolicy('3')), findsNothing);
      expect(find.textContaining(l.sellerStatsCalculatedAt('').trim()), findsOneWidget);
    });

    testWidgets('baholar taqsimoti: 5 qator, eng ko\'pi to\'liq; ekran o\'quvchi uchun bir qator — bir gap', (
      tester,
    ) async {
      final l = await _pump(tester, const _All());
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(find.bySemanticsLabel(l.sellerStatsStarsRowA11y(5, 3)), findsOneWidget);
      expect(find.bySemanticsLabel(l.sellerStatsStarsRowA11y(2, 0)), findsOneWidget);
      handle.dispose();
    });

    testWidgets('sharh ostida sotuvchi javobi — "Sizning javobingiz" va matn', (tester) async {
      final l = await _pump(tester, const _All());
      expect(find.text(l.sellerStatsReply), findsOneWidget);
      expect(find.text('Rahmat, yana murojaat qiling!'), findsOneWidget);
    });

    group('layout: 320–430 pt × uz / uz_Cyrl / ru / en × text ×1 / ×1.3 / ×2', () {
      for (final width in const [320.0, 375.0, 393.0, 430.0]) {
        for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
          testWidgets('nothing cut ($width pt, $lang)', (tester) async {
            for (final scale in const [1.0, 1.3, 2.0]) {
              for (final dark in const [false, true]) {
                if (dark && scale == 1.3) continue;
                await _pump(tester, const _All(coldStart: true), width: width, lang: lang, scale: scale, dark: dark);
                _expectWhole(tester, '$width/$lang/×$scale${dark ? '/dark' : ''}');
              }
            }
          });
        }
      }
    });
  });
}

/// Hamma reyting kartalari ustma-ust (sahifadagi tartibda), surilmaydigan
/// ustunda — hammasi quriladi va tekshiriladi.
class _All extends StatelessWidget {
  const _All({this.coldStart = false, this.clean = false});

  final bool coldStart;
  final bool clean;

  @override
  Widget build(BuildContext context) {
    final status = coldStart ? 'unrated' : 'rated';
    final r = OwnRating.fromJson(
      clean
          ? ratingJson(status: status, coldStart: coldStart, penalties: const {})
          : ratingJson(status: status, coldStart: coldStart),
    );
    const review = PublicReview(
      rating: 5,
      comment: 'Tez va tushunarli javob berdi, hujjatlarni o\'z vaqtida tayyorladi.',
      author: 'Karimova D.',
      createdAt: null,
      reply: 'Rahmat, yana murojaat qiling!',
    );
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResultsRatingCard(
              rating: const SellerStatsRating.rated(4.7, reviews: 17),
              distribution: ratingDistributionOf(const [5, 5, 5, 4, 3, 1]),
            ),
            const SizedBox(height: 16),
            ResultsBreakdownCard(rating: r),
            const SizedBox(height: 16),
            ResultsFactsCard(rating: r),
            const SizedBox(height: 16),
            const ResultsReviewTile(review: review),
          ],
        ),
      ),
    );
  }
}

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget home, {
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, 4200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  await initializeDateFormatting();
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pump();
  return AppLocalizations.of(tester.element(find.byType(Scaffold)));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, "…" yo'q, hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}
