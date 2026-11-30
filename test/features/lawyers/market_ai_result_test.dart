import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_match.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';

void main() {
  test('MarketAiMatch: id and score fallbacks, reasons', () {
    final m = MarketAiMatch.fromJson({
      'lawyer_user_id': 'u1',
      'score': 87,
      'match_reasons': ['Mehnat nizolari', 'Toshkentda'],
      'reason': 'Mehnat nizolari',
    });
    expect(m.userId, 'u1');
    expect(m.score, closeTo(0.87, 1e-9));
    expect(m.reasons, ['Mehnat nizolari', 'Toshkentda']);
    expect(m.seller, isNull);

    expect(MarketAiMatch.fromJson({'id': 'u2', 'confidence': 0.4}).score, closeTo(0.4, 1e-9));
    expect(MarketAiMatch.fromJson({'id': 'u2', 'match_score': 250}).score, 1);
    expect(MarketAiMatch.fromJson({'id': 'u2', 'relevance': -3}).score, 0);
    expect(MarketAiMatch.fromJson({'seller_user_id': 'u3', 'explanation': ' Mos '}).reasons, ['Mos']);
  });

  test('MarketAiResult: list key fallbacks, verified hydrated sellers, dedupe', () {
    final r = MarketAiResult.fromJson({
      'matches': [
        {'user_id': 'u1', 'match_score': 0.9, 'name': 'Ali', 'lexgo_verified': true},
        {'user_id': 'u2', 'match_score': 0.8, 'lawyer_name': 'Vali', 'lexgo_verified': false},
        {'user_id': 'u3', 'match_score': 0.7},
        {'user_id': 'u1', 'match_score': 0.5},
        {'match_score': 0.4},
      ],
      'summary': 'Mehnat huquqi bo\'yicha mutaxassislar',
      'disclaimer': ' Bu yuridik maslahat emas ',
      'total': 3,
      'has_more': true,
      'meta': {
        'suggested_services': [
          {'service_id': 's1', 'name': 'Mehnat shartnomasi.'},
          {'title': 'IDsiz'},
        ],
      },
    }, query: 'ishdan haydaldim');
    expect(r.query, 'ishdan haydaldim');
    expect(r.matches.map((m) => m.userId), ['u1', 'u3']);
    expect(r.matches.first.seller?.name, 'Ali');
    expect(r.summary, "Mehnat huquqi bo'yicha mutaxassislar");
    expect(r.disclaimer, 'Bu yuridik maslahat emas');
    expect(r.total, 3);
    expect(r.hasMore, isTrue);
    expect(r.suggestedServices.map((s) => s.id), ['s1']);
    expect(r.suggestedServices.first.title, 'Mehnat shartnomasi');
  });

  test('MarketAiResult: items key wins even when empty (?? semantics)', () {
    final r = MarketAiResult.fromJson({
      'items': [],
      'lawyers': [{'user_id': 'u1'}],
      'explanation': 'x',
    }, query: 'q');
    expect(r.matches, isEmpty);
    expect(r.summary, 'x');
  });
}
