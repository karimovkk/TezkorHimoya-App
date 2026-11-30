import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_trust.dart';

/// `GET /marketplace/lawyers` elementi (web e2e fixture va hisobot shakli).
Map<String, dynamic> seller([Map<String, dynamic> extra = const {}]) => {
  'id': 'p-1',
  'user_id': 'u-adv',
  'public_id': 'TH-001',
  'lawyer_name': 'Test Advokat',
  'name': 'Eski nom',
  'seller_type': 'ADVOKAT',
  'lexgo_verified': true,
  'region': ' tashkent ',
  'district': 'Yunusobod',
  'specializations': ['labor-disputes', ' ', 'family'],
  'languages': ['uz', 'ru'],
  'bio': ' 10 yillik tajriba ',
  'experience_years': 8,
  'lawyer_experience_years': 3,
  'total_cases': 12,
  'wins_count': 9,
  'partial_wins_count': 1,
  'success_rate': 83.3,
  'rating': 4.8,
  'reviews_count': 7,
  'rating_status': 'rated',
  'service_titles': ['_Ajrashish bo\'yicha maslahat.', 'Shartnoma ekspertizasi'],
  'categories': [
    {'id': 'c1', 'title': 'Оила ва никоҳ', 'slug': 'oila-va-nikoh'},
    {'id': '', 'name': ''},
  ],
  'services': [
    {'service_id': 'svc-open', 'title': "Ajrashish bo'yicha maslahat"},
    {'id': 'svc-2', 'title': 'Shartnoma'},
    {'title': 'IDsiz'},
  ],
  'completed_orders': 5,
  'online_now': true,
  'availability': {'status': 'available'},
  'bar_association': ' Toshkent advokatlar palatasi ',
  'created_at': '2026-10-20T10:00:00Z',
  // Ommaviy ko'rinishda o'qilmaydigan maxfiy kalitlar.
  'license_number': 'AB-12345',
  'education': 'TDYU, 2012',
  'verification_status': 'approved',
  ...extra,
};

void main() {
  group('MarketSeller.fromJson', () {
    test('reads the full public shape', () {
      final s = MarketSeller.fromJson(seller());
      expect(s.id, 'p-1');
      expect(s.userId, 'u-adv');
      expect(s.publicId, 'TH-001');
      expect(s.name, 'Test Advokat', reason: 'lawyer_name wins over name');
      expect(s.sellerType, 'advokat');
      expect(s.verified, isTrue);
      expect(s.region, 'tashkent');
      expect(s.district, 'Yunusobod');
      expect(s.specializations, ['labor-disputes', 'family']);
      expect(s.languages, ['uz', 'ru']);
      expect(s.bio, '10 yillik tajriba');
      expect(s.experienceYears, 8);
      expect(s.priorYears, 3);
      expect(s.totalCases, 12);
      expect(s.hasSuccess, isTrue);
      expect(s.rated, isTrue);
      expect(s.serviceTitles, ["Ajrashish bo'yicha maslahat", 'Shartnoma ekspertizasi']);
      expect(s.categories.map((c) => c.id), ['c1']);
      expect(s.services.map((x) => x.id), ['svc-open', 'svc-2'], reason: 'services without an id are dropped');
      expect(s.servicesCount, 2);
      expect(s.onlineNow, isTrue);
      expect(s.available, isTrue);
      expect(s.barAssociation, 'Toshkent advokatlar palatasi');
      expect(s.createdAt, DateTime.utc(2026, 10, 20, 10));
    });

    test('never carries license, education or verification status', () {
      final s = MarketSeller.fromJson(seller());
      final shown = [s.name, s.bio, s.badgeLabel, s.barAssociation, s.organizationName].join('|');
      expect(shown, isNot(contains('AB-12345')));
      expect(shown, isNot(contains('TDYU')));
    });

    test('fallbacks: name, id and experience', () {
      final s = MarketSeller.fromJson({
        'id': 'u-9',
        'name': ' Faqat nom ',
        'is_verified': true,
        'lawyer_experience_years': 4,
        'specializations': 'not a list',
        'availability': {'status': 'offline'},
      });
      expect(s.userId, 'u-9');
      expect(s.name, 'Faqat nom');
      expect(s.experienceYears, 4, reason: 'experience_years missing -> lawyer_experience_years');
      expect(s.priorYears, 0);
      expect(s.specializations, isEmpty);
      expect(s.available, isFalse);
    });

    test('verified advocate years win, even when zero', () {
      expect(MarketSeller.fromJson(seller({'advocate_active_experience_years': 0})).experienceYears, 0);
      expect(MarketSeller.fromJson(seller({'advocate_active_experience_years': '6'})).experienceYears, 6);
      expect(MarketSeller.fromJson(seller({'advocate_active_experience_years': ''})).experienceYears, 8);
    });
  });

  group('SellerTrust (verified precedence, report lawyers-1)', () {
    SellerTrust trust(Map<String, dynamic> j, {num rating = 0, num reviews = 0}) =>
        SellerTrust.of(j, rating: rating, reviews: reviews);

    test('badge object decides alone', () {
      expect(
        trust({
          'verification_badge': {'visible': true, 'label': ' Tasdiqlangan advokat '},
        }).verified,
        isTrue,
      );
      expect(
        trust({
          'verification_badge': {'visible': true, 'label': ' Tasdiqlangan advokat '},
        }).badgeLabel,
        'Tasdiqlangan advokat',
      );
      expect(
        trust({
          'verification_badge': {'visible': false},
          'is_verified': true,
        }).verified,
        isFalse,
      );
    });

    test('first non-null legacy flag wins (not OR)', () {
      expect(trust({'lexgo_verified': false, 'is_verified': true}).verified, isFalse);
      expect(trust({'lexgo_verified': null, 'is_verified': true}).verified, isTrue);
      expect(trust({'verified': true}).verified, isTrue);
      expect(trust({'is_verified': 'true'}).verified, isFalse, reason: 'only a real true counts');
      expect(trust({}).verified, isFalse);
    });

    test('rated rule', () {
      expect(trust({'rating_status': 'rated'}, rating: 4.5).rated, isTrue);
      expect(trust({'rating_status': 'unrated'}, rating: 4.5, reviews: 10).rated, isFalse);
      expect(trust({}, rating: 4.5, reviews: 5).rated, isTrue);
      expect(trust({}, rating: 4.5, reviews: 4).rated, isFalse);
      expect(trust({'rating_label': ' Yangi '}).ratingLabel, 'Yangi');
    });
  });

  test('MarketSellerDetail keeps rated or commented reviews only', () {
    final d = MarketSellerDetail.fromJson(
      seller({
        'reviews': [
          {
            'id': 'r1',
            'rating': 5,
            'comment': ' Zo\'r ',
            'author_name': 'Ali',
            'created_at': '2026-10-01T09:00:00Z',
            'seller_reply': 'Rahmat',
          },
          {
            'id': 'r2',
            'payload': {'rating': 4, 'client_name': 'Vali', 'rated_at': '2026-10-02T09:00:00Z', 'reply': 'OK'},
          },
          {
            'id': 'r3',
            'client': {'name': 'Sami'},
            'comment': 'Yaxshi',
          },
          {'id': 'r4', 'rating': 0, 'comment': ''},
        ],
      }),
    );
    expect(d.seller.userId, 'u-adv');
    expect(d.reviews.map((r) => r.id), ['r1', 'r2', 'r3']);
    expect(d.reviews[0].comment, "Zo'r");
    expect(d.reviews[0].reply, 'Rahmat');
    expect(d.reviews[1].rating, 4);
    expect(d.reviews[1].author, 'Vali');
    expect(d.reviews[1].createdAt, DateTime.utc(2026, 10, 2, 9));
    expect(d.reviews[1].reply, 'OK');
    expect(d.reviews[2].author, 'Sami');
  });
}
