// Advokat profili (v3, 2026-11-21) yordamchilari: ish vaqti xulosasi, staj
// "X yil Y oy", holat ohangi (ko'k / kulrang / qizil), raqam maydoni
// formatlovchisi, ommaviy profil va hisob yozuvi o'qilishi, yutuqlar filtri;
// F.I.Sh. ajratish va yig'ish (web `splitName` / `setName`), e-pochta shakli,
// profil to'liqligi (foiz va yetishmayotganlar — web "To'ldirilmagan").
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_account.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/weekly_day.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

WeeklyDay _day(int d, {bool on = true, String start = '09:00', String end = '18:00'}) =>
    WeeklyDay(day: d, enabled: on, start: start, end: end);

AchievementGroup _group(String status) => AchievementGroup.fromJson({
  'root_id': 'r-$status',
  'latest': {'id': 'a-$status', 'root_id': 'r-$status', 'status': status},
})!;

void main() {
  group('scheduleSummary', () {
    test('consecutive days with the same hours become one range', () {
      final week = [for (var d = 0; d < 5; d++) _day(d), _day(5, start: '10:00', end: '15:00'), _day(6, on: false)];
      expect(scheduleSummary(_l, week), 'Du–Ju, 09:00–18:00 · Sh, 10:00–15:00');
    });

    test('a day off splits the range; a single day has no dash', () {
      final week = [_day(0), _day(1), _day(2, on: false), _day(3), _day(4, on: false), _day(5, on: false), _day(6)];
      expect(scheduleSummary(_l, week), 'Du–Se, 09:00–18:00 · Pa, 09:00–18:00 · Ya, 09:00–18:00');
    });

    test('no working day', () {
      expect(scheduleSummary(_l, [for (var d = 0; d < 7; d++) _day(d, on: false)]), _l.sellerProfileV3ScheduleOff);
    });
  });

  group('practiceYearsLabel', () {
    test('years from the backend, never "11,97"', () {
      expect(practiceYearsLabel(_l, years: 11.97), _l.sellerProfileV3YearsMonths(11, 11));
      expect(practiceYearsLabel(_l, years: 12), _l.sellerProfileV3Years(12));
      expect(practiceYearsLabel(_l, years: 0.5), _l.sellerProfileV3Months(6));
    });

    test('days when years are missing; nothing — null', () {
      expect(practiceYearsLabel(_l, days: 4371), _l.sellerProfileV3YearsMonths(11, 11));
      expect(practiceYearsLabel(_l), isNull);
      expect(practiceYearsLabel(_l, years: 0, days: 0), isNull);
    });
  });

  test('review tones: red only for rejected, grey for closed, blue otherwise (no green / amber)', () {
    expect(reviewBarTone('rejected'), StateBarTone.danger);
    expect(reviewBarTone('superseded'), StateBarTone.neutral);
    expect(reviewBarTone('cancelled'), StateBarTone.neutral);
    for (final s in ['approved', 'pending_review', 'ai_analysis_pending', 'changes_requested']) {
      expect(reviewBarTone(s), StateBarTone.info, reason: s);
    }
  });

  test('onboarding step names follow the v3 prototype', () {
    expect(onboardingStepLabel(_l, 'identity', '', 1), _l.sellerProfileV3StepIdentity);
    expect(onboardingStepLabel(_l, 'pricing', '', 4), _l.sellerHomeStepSetup);
    expect(onboardingStepLabel(_l, 'documents', '', 2), _l.sellerCabinetStepDocuments);
  });

  group('GroupedDigitsFormatter', () {
    TextEditingValue edit(String text) =>
        const GroupedDigitsFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    test('groups by three, drops non-digits and leading zeros, caret at the end', () {
      expect(edit('400000').text, '400 000');
      expect(edit('0400a').text, '400');
      expect(edit('1234567').text, '1 234 567');
      expect(edit('400000').selection, const TextSelection.collapsed(offset: 7));
      expect(
        const GroupedDigitsFormatter(maxDigits: 3)
            .formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '123456'))
            .text,
        '123',
      );
    });

    test('format and read back', () {
      expect(GroupedDigitsFormatter.format(400000), '400 000');
      expect(GroupedDigitsFormatter.format(0), '');
      expect(GroupedDigitsFormatter.digitsOf('400 000'), 400000);
      expect(GroupedDigitsFormatter.digitsOf(''), 0);
    });
  });

  group('PublicProfile.fromJson (the client page rules)', () {
    test('badge object wins; legacy flags — the first non-null decides', () {
      expect(
        PublicProfile.fromJson(const {
          'verification_badge': {'visible': false},
          'is_verified': true,
        }).verified,
        isFalse,
      );
      expect(
        PublicProfile.fromJson(const {
          'verification_badge': {'visible': true},
        }).verified,
        isTrue,
      );
      expect(PublicProfile.fromJson(const {'lexgo_verified': false, 'is_verified': true}).verified, isFalse);
      expect(PublicProfile.fromJson(const {'is_verified': true}).verified, isTrue);
    });

    test('rating shows by rating_status, else from 5 reviews', () {
      expect(
        PublicProfile.fromJson(const {'rating_status': 'unrated', 'rating': 4.9, 'reviews_count': 30}).rated,
        isFalse,
      );
      expect(PublicProfile.fromJson(const {'rating_status': 'rated', 'rating': 4.9, 'reviews_count': 2}).rated, isTrue);
      expect(PublicProfile.fromJson(const {'rating': 4.9, 'reviews_count': 4}).rated, isFalse);
      expect(PublicProfile.fromJson(const {'rating': 4.9, 'reviews_count': 5}).rated, isTrue);
    });

    test('experience: verified advocate years, else experience_years || lawyer_experience_years', () {
      expect(
        PublicProfile.fromJson(const {'advocate_active_experience_years': 7.6, 'experience_years': 3}).experienceYears,
        7.6,
      );
      expect(PublicProfile.fromJson(const {'experience_years': 0, 'lawyer_experience_years': 4}).experienceYears, 4);
    });

    test('services: id and title; separate list wins; empty reviews dropped', () {
      final p = PublicProfile.fromJson(const {
        'services': [
          {'id': 's1', 'title': 'A'},
          {'title': 'no id'},
        ],
        'reviews': [
          {'rating': 0, 'comment': ''},
          {
            'rating': 5,
            'comment': 'Zo\'r',
            'client': {'name': 'Aziz'},
          },
        ],
      });
      expect(p.services.map((s) => (s.id, s.title)), [('s1', 'A')]);
      expect(p.reviews.single.author, 'Aziz');
      final own = PublicProfile.fromJson(
        const {},
        services: const [PublicService(id: 'x', title: 'X', categoryTitle: '')],
      );
      expect(own.services.single.id, 'x');
    });

    test('fromOwn: own profile without the badge, rating or services', () {
      final own = OwnLawyerProfile.fromJson(const {
        'region': 'tashkent',
        'languages': ['uz'],
        'advocate_active_experience_years': 9.5,
        'total_cases': 10,
      });
      final p = PublicProfile.fromOwn(own, name: 'Dilnoza', advocate: true);
      expect(p.verified, isFalse);
      expect(p.rated, isFalse);
      expect(p.advocate, isTrue);
      expect(p.experienceYears, 9.5);
      expect(p.services, isEmpty);
    });
  });

  test('SellerAccount.fromJson', () {
    final a = SellerAccount.fromJson(const {
      'name': ' Dilnoza ',
      'phone': '+998935551122',
      'email': 'd@a.uz',
      'avatar_url': 'data:image/png;base64,AAA',
    });
    expect(a.name, 'Dilnoza');
    expect(a.avatarUrl, startsWith('data:image/png'));
    expect(SellerAccount.fromJson(const {}).avatarUrl, '');
  });

  test('achievement capsules: pending includes the AI check, returned includes rejected', () {
    final groups = [
      for (final s in ['approved', 'ai_analysis_pending', 'pending_review', 'changes_requested', 'rejected']) _group(s),
    ];
    int count(AchievementFilter f) => groups.where((g) => achievementMatches(g, f)).length;
    expect(count(AchievementFilter.all), 5);
    expect(count(AchievementFilter.approved), 1);
    expect(count(AchievementFilter.pending), 2);
    expect(count(AchievementFilter.returned), 2);
  });

  group('SellerFullName (web splitName / setName)', () {
    test('ajratish: 1-so\'z — ism, 2-si — familiya, qolgani — otasining ismi', () {
      final n = SellerFullName.split('  Dilshod   Rahimov  Akmal o\'g\'li ');
      expect((n.firstName, n.lastName, n.middleName), ('Dilshod', 'Rahimov', 'Akmal o\'g\'li'));
      expect(SellerFullName.split('Dilshod'), const SellerFullName(firstName: 'Dilshod'));
      expect(SellerFullName.split(''), const SellerFullName());
    });

    test('yig\'ish: "Ism Familiya Otasining ismi", bo\'sh qismlar va ortiqcha bo\'shliqlarsiz', () {
      expect(
        const SellerFullName(lastName: 'Rahimov', firstName: 'Dilshod', middleName: 'Akmalovich').joined,
        'Dilshod Rahimov Akmalovich',
      );
      expect(const SellerFullName(lastName: ' Rahimov ', firstName: 'Dilshod').joined, 'Dilshod Rahimov');
      expect(const SellerFullName(firstName: 'Dilshod').joined, 'Dilshod');
      // Ajratib, qayta yig'ilsa — o'sha ism (veb-sayt ham shunday ko'radi).
      for (final full in ['Dilshod Rahimov', 'Dilshod Rahimov Akmalovich', 'Анна Иванова Сергеевна']) {
        expect(SellerFullName.split(full).joined, full);
      }
    });

    test('tekshiruv: familiya va ism majburiy, har biri ≥ 2; otasining ismi ixtiyoriy, yozilsa ≥ 2', () {
      expect(const SellerFullName(firstName: 'Dilshod', lastName: 'Rahimov').valid, isTrue);
      expect(const SellerFullName(firstName: 'Dilshod').lastNameIssue, NamePartIssue.empty);
      expect(const SellerFullName(firstName: 'D', lastName: 'Rahimov').firstNameIssue, NamePartIssue.short);
      expect(const SellerFullName(firstName: 'Dilshod', lastName: 'R').lastNameIssue, NamePartIssue.short);
      expect(
        const SellerFullName(firstName: 'Ali', lastName: 'Vali', middleName: 'A').middleNameIssue,
        NamePartIssue.short,
      );
      expect(const SellerFullName(firstName: 'Ali', lastName: 'Vali', middleName: '').middleNameIssue, isNull);
      expect(
        const SellerFullName(firstName: 'Ли', lastName: 'Ён').valid,
        isTrue,
        reason: 'Cyrillic, 2 letters',
      );
      expect(SellerFullName.issueOf('  ', required: false), isNull);
    });
  });

  test('sellerEmailValid: bo\'sh — mumkin (o\'chiradi); shakli to\'g\'ri bo\'lsin', () {
    for (final ok in ['', '  ', 'ism@mail.uz', 'd.rahimov+th@gmail.com', ' s@mail.uz ']) {
      expect(sellerEmailValid(ok), isTrue, reason: ok);
    }
    for (final bad in ['ism', 'ism@', '@mail.uz', 'ism@mail', 'ism@mail.u', 'i sm@mail.uz', 'a@@b.uz']) {
      expect(sellerEmailValid(bad), isFalse, reason: bad);
    }
  });

  group('ProfileCompleteness', () {
    ProfileCompleteness of({
      bool advocate = true,
      String photo = 'p',
      String email = 'e@mail.uz',
      String region = 'tashkent',
      List<String> languages = const ['uz'],
      String license = 'approved',
      List<String> areas = const ['family-divorce'],
      String bio = 'Bio',
    }) => ProfileCompleteness.of(
      advocate: advocate,
      photo: photo,
      email: email,
      region: region,
      languages: languages,
      licenseStatus: license,
      areas: areas,
      bio: bio,
    );

    test('hammasi to\'ldirilgan — 100 %, yetishmayotgan yo\'q', () {
      final r = of();
      expect(r.percent, 100);
      expect(r.complete, isTrue);
      expect(r.items, ProfileItem.values);
    });

    test('advokat: 7 qism, yetishmayotganlar formadagi tartibda; foiz — shu ro\'yxatdan', () {
      final r = of(email: ' ', languages: const [''], license: 'pending_review', bio: '');
      expect(r.missing, [ProfileItem.email, ProfileItem.languages, ProfileItem.license, ProfileItem.bio]);
      expect(r.items, hasLength(7));
      expect(r.percent, 43, reason: '3 / 7');
      expect(of(license: 'verified').missing, isEmpty, reason: 'web: approved | verified');
    });

    test('yurist: guvohnoma hisobga olinmaydi (6 qism)', () {
      final r = of(advocate: false, license: '', photo: '');
      expect(r.items, isNot(contains(ProfileItem.license)));
      expect(r.missing, [ProfileItem.photo]);
      expect(r.percent, 83, reason: '5 / 6');
    });

    test('bo\'sh profil — 0 %', () {
      final r = of(photo: '', email: '', region: '', languages: const [], license: '', areas: const [], bio: '');
      expect(r.percent, 0);
      expect(r.missing, ProfileItem.values);
    });
  });
}
