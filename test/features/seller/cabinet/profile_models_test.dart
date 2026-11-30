import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_account.dart';

void main() {
  group('OwnLawyerProfile', () {
    test('reads GET /lawyers/me fields', () {
      final p = OwnLawyerProfile.fromJson({
        'lawyer_name': 'Aliyev Vali',
        'languages': ['uz', 'ru', ''],
        'specializations': ['family-divorce', 'family-alimony'],
        'region': 'tashkent',
        'district': 'Yunusobod',
        'bio': 'Oilaviy nizolar',
        'education': 'TDYU',
        'license_number': '',
        'bar_association': 'Toshkent',
        'advocate_structure': 'byuro',
        'organization_name': 'Adolat',
        ownLawyerKeptKeys.single: 300000,
        'experience_years': 9,
        'lawyer_experience_years': 2,
        'advocate_status_started_at': '2017-05-12T00:00:00Z',
        'advocate_status_verification_status': 'approved',
        'advocate_status_verified_at': '2026-10-30T09:00:00Z',
        'advocate_active_experience_days': 3100,
        'advocate_active_experience_years': 8.49,
        'total_cases': 40,
        'wins_count': 20,
        'partial_wins_count': 10,
        'success_rate': 75,
      });
      expect(p.name, 'Aliyev Vali');
      expect(p.languages, ['uz', 'ru']);
      expect(p.specializations, hasLength(2));
      expect(p.kept, {ownLawyerKeptKeys.single: 300000}, reason: 'kept as it came, to go back in PUT');
      expect(p.experienceYears, 9);
      expect(p.lawyerYears, 2);
      expect(p.advocateStatusStartedAt, '2017-05-12');
      expect(p.advocateStatusVerifiedAt, isNotNull);
      expect(p.advocateActiveYears, 8.49);
      expect(p.successRate, 75);
    });

    test('experienceYears falls back to lawyer_experience_years', () {
      final p = OwnLawyerProfile.fromJson({'lawyer_experience_years': '4'});
      expect(p.experienceYears, 4);
      expect(p.kept, isEmpty, reason: 'nothing came — nothing is sent');
      expect(p.advocateActiveYears, isNull);
    });
  });

  group('OwnLawyerInput.toJson', () {
    OwnLawyerInput input({required bool advocate}) => OwnLawyerInput(
      advocate: advocate,
      region: 'tashkent',
      district: 'Chilonzor',
      licenseNumber: 'L-1',
      barAssociation: 'Toshkent',
      advocateStructure: 'firma',
      organizationName: 'Adolat',
      experienceYears: 5,
      lawyerYears: 5,
      specializations: const ['family-divorce'],
      languages: const ['uz'],
      bio: 'Bio',
      education: 'TDYU',
      totalCases: 10,
      winsCount: 4,
      partialWinsCount: 2,
      kept: {ownLawyerKeptKeys.single: 250000},
    );

    test('advocate never sends license_number or experience_years', () {
      final j = input(advocate: true).toJson();
      expect(j['seller_type'], 'advokat');
      expect(j.containsKey('license_number'), isFalse);
      expect(j.containsKey('experience_years'), isFalse);
      expect(j['lawyer_experience_years'], 5);
      expect(j[ownLawyerKeptKeys.single], 250000, reason: 'PUT replaces the record: the kept value goes back');
      expect(j['bar_association'], 'Toshkent');
    });

    test('lawyer sends the full web upsertMyLawyer body', () {
      final j = input(advocate: false).toJson();
      expect(j['seller_type'], 'yurist');
      expect(j['license_number'], 'L-1');
      expect(j['experience_years'], 5);
      expect(j.keys.toSet(), {
        'seller_type',
        'region',
        'district',
        'license_number',
        'bar_association',
        'advocate_structure',
        'organization_name',
        'experience_years',
        'lawyer_experience_years',
        'specializations',
        'languages',
        'bio',
        'education',
        'total_cases',
        'wins_count',
        'partial_wins_count',
        ...ownLawyerKeptKeys,
      });
    });
  });

  group('PublicReview (sotuvchi javobi)', () {
    test('reply | seller_reply | payload.reply — web normReview tartibida', () {
      expect(PublicReview.fromJson({'id': 'r1', 'rating': 5, 'reply': ' Rahmat! '}).reply, 'Rahmat!');
      expect(PublicReview.fromJson({'rating': 4, 'seller_reply': 'Javob'}).reply, 'Javob');
      expect(
        PublicReview.fromJson({
          'payload': {'rating': 3, 'comment': 'Yaxshi', 'reply': 'Ichkarida'},
        }).reply,
        'Ichkarida',
      );
      expect(PublicReview.fromJson({'rating': 5, 'reply': 'A', 'seller_reply': 'B'}).reply, 'A');
      final none = PublicReview.fromJson({'id': 7, 'rating': 5});
      expect(none.reply, isEmpty);
      expect(none.id, '7');
    });
  });

  group('SellerAccount', () {
    test('ism, telefon, e-pochta va rasm (bo\'shliqlarsiz)', () {
      final a = SellerAccount.fromJson({
        'name': ' Dilshod Rahimov Akmalovich ',
        'phone': '+998901234567',
        'email': ' d.rahimov@mail.uz ',
        'avatar_url': '',
      });
      expect(a.name, 'Dilshod Rahimov Akmalovich');
      expect(a.email, 'd.rahimov@mail.uz');
      expect(a.avatarUrl, isEmpty);
      expect(SellerAccount.fromJson(const {}).email, isEmpty);
    });
  });

  group('PublicProfile qoralamasi ("Ko\'rish")', () {
    const draft = PublicProfileDraft(
      name: ' Dilshod Rahimov ',
      advocate: true,
      avatarUrl: 'data:image/jpeg;base64,AAAA',
      region: 'tashkent',
      district: ' Yunusobod ',
      specializations: ['family-divorce'],
      languages: ['uz', 'ru'],
      bio: ' Yangi matn ',
      experienceYears: 8,
      totalCases: 40,
      barAssociation: 'Toshkent',
      organizationName: ' Adolat ',
    );

    test('tahrir maydonlari qoralamadan; tasdiq, baho, xizmat va sharhlar — joriy profildan', () {
      final live = PublicProfile.fromJson({
        'lawyer_name': 'Eski Ism',
        'seller_type': 'advokat_tashkiloti',
        'verification_badge': {'visible': true},
        'rating_status': 'rated',
        'rating': 4.8,
        'reviews_count': 17,
        'region': 'samarkand',
        'bio': 'Eski matn',
        'services': [
          {'id': 's1', 'title': 'Maslahat'},
        ],
        'reviews': [
          {'rating': 5, 'comment': 'Zo\'r'},
        ],
      });
      final p = live.withDraft(draft);
      expect(p.name, 'Dilshod Rahimov');
      expect(p.region, 'tashkent');
      expect(p.district, 'Yunusobod');
      expect(p.bio, 'Yangi matn');
      expect(p.languages, ['uz', 'ru']);
      expect(p.specializations, ['family-divorce']);
      expect(p.organizationName, 'Adolat');
      expect(p.sellerType, 'advokat_tashkiloti', reason: 'advocate stays the same kind');
      expect(p.verified, isTrue);
      expect(p.rated, isTrue);
      expect(p.rating, 4.8);
      expect(p.services.map((s) => s.id), ['s1']);
      expect(p.reviews, hasLength(1));
    });

    test('joriy profil hali yo\'q — faqat qoralama (tasdiq, baho va xizmatlarsiz)', () {
      final p = PublicProfile.fromDraft(draft);
      expect(p.name, 'Dilshod Rahimov');
      expect(p.sellerType, 'advokat');
      expect(p.verified, isFalse);
      expect(p.rated, isFalse);
      expect(p.services, isEmpty);
      expect(p.reviews, isEmpty);
      expect(
        PublicProfile.fromDraft(
          const PublicProfileDraft(
            name: 'Yurist',
            advocate: false,
            avatarUrl: '',
            region: '',
            district: '',
            specializations: [],
            languages: [],
            bio: '',
            experienceYears: 0,
            totalCases: 0,
            barAssociation: '',
            organizationName: '',
          ),
        ).sellerType,
        'yurist',
      );
    });
  });
}
