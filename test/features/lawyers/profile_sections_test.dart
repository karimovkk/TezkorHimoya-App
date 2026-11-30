import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/achievements_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/backend_label.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/public_achievement.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';

void main() {
  test('AchievementsPage + PublicAchievement (sanitized public shape)', () {
    final page = AchievementsPage.fromJson({
      'items': [
        {
          'id': 'a1',
          'process_stage': 'court',
          'result_scope': 'full',
          'process_stage_label': 'Sud',
          'process_stage_label_i18n': {'uz_latn': 'Sud bosqichi', 'ru': 'Суд', 'en': ' '},
          'result_scope_label_i18n': {'en': 'Full'},
          'category_title': 'Жиноят ишлари',
          'year': 2024,
          'public_description': 'Oqlov hukmi',
          'lexgo_verified': true,
          'verified_at': '2026-10-30T12:00:00Z',
        },
        {'process_stage': 'no-id'},
      ],
      'total': 3,
      'has_more': true,
    });
    expect(page.items.length, 1);
    expect(page.total, 3);
    expect(page.hasMore, isTrue);
    final a = page.items.single;
    expect(a.stageLabel?.text('uz'), 'Sud bosqichi');
    expect(a.stageLabel?.text('ru'), 'Суд');
    expect(a.stageLabel?.text('en'), 'Sud', reason: 'blank translation falls back to label');
    expect(a.resultLabel?.text('en'), 'Full');
    expect(a.resultLabel?.text('uz'), '');
    expect(a.year, 2024);
    expect(a.verified, isTrue);
    expect(a.verifiedAt, DateTime.utc(2026, 10, 30, 12));
    expect(PublicAchievement.fromJsonOrNull({'id': 'x', 'year': ''})?.year, isNull);
    expect(PublicAchievement.fromJsonOrNull({'id': 'x'})?.stageLabel, isNull);
  });

  test('BackendLabel.ofField is null when empty', () {
    expect(BackendLabel.ofField({}, 'process_stage'), isNull);
    expect(BackendLabel.of(' A ', null).label, 'A');
  });

  test('SellerRating.fromJson', () {
    final r = SellerRating.fromJson({
      'rating_status': 'rated',
      'public_rating': 4.7,
      'ranking_score': '82.4',
      'reviews_count': 12,
      'components': {'response_score': 90, 'client_reviews': 140, 'custom_factor': -5},
      'metrics': {
        'completed_orders': 10,
        'terminal_orders': 12,
        'average_response_seconds': 540,
        'verified_experience_years': null,
      },
      'calculated_at': '2026-11-01T08:00:00Z',
    });
    expect(r.rated, isTrue);
    expect(r.publicRating, 4.7);
    expect(r.rankingScore, 82.4);
    expect(r.components.map((c) => c.key), ['client_reviews', 'response_score', 'custom_factor']);
    expect(r.components.first.score, 100, reason: 'clamped to 0..100');
    expect(r.components.last.score, 0);
    expect(r.completed, 10);
    expect(r.terminal, 12);
    expect(r.responseSeconds, 540);
    expect(r.experienceYears, isNull);
    expect(r.calculatedAt, DateTime.utc(2026, 11, 1, 8));

    final unrated = SellerRating.fromJson({'rating_status': 'UNRATED', 'unrated_display': 'Hali baholanmagan'});
    expect(unrated.rated, isFalse);
    expect(unrated.unratedText, 'Hali baholanmagan');
    expect(SellerRating.fromJson({'reviews_count': 2}).rated, isTrue);
  });

  test('PrivateChatRoom.fromJsonOrNull', () {
    expect(PrivateChatRoom.fromJsonOrNull({'id': 'room-1', 'status': 'active'})?.id, 'room-1');
    expect(PrivateChatRoom.fromJsonOrNull({'detail': 'Not Found'}), isNull);
    expect(PrivateChatRoom.fromJsonOrNull(null), isNull);
  });
}
