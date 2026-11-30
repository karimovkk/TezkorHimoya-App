// Advokat profili va formalari (v3 "A", 2026-11-21): tasdiqdan o'tishni
// yuborish, tasdiq holati (kabinet bilan bir xil qoida), "Profilni
// tahrirlash" (yuklanish xatosi, hudud oynasi, saqlash qoidalari — `PUT
// /lawyers/me` va faqat o'zgargan ism uchun `PUT /clients/me`, ilovada
// tahrirlanmaydigan maydonlar o'zgarishsiz qaytishi, kontakt bloki, yo'nalishlar sahifasi), yutuq va tajriba formalari
// (kategoriyalarni kuzatadi) va tekshiruv bildirishnomalari.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_route.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/onboarding_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/verification_request_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/onboarding_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/practice_area_picker_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';

import '../../../../test_preview/fakes/seller_cabinet_fakes.dart';
import '../../../../test_preview/fakes/seller_profile_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

class _Session extends PreviewSellerRoleSession {
  _Session(this._cabinet);
  final Map<String, dynamic> _cabinet;
  @override
  SessionState build() => super.build().copyWith(seller: SellerAccess.fromJson(_cabinet));
}

class _DoneOnboarding extends OnboardingController {
  _DoneOnboarding(this.log);
  final List<String> log;

  @override
  Future<OnboardingProgress> build() async => OnboardingProgress.fromJson(const {
    'status': 'in_progress',
    'steps': [
      {'key': 'profile', 'required': true, 'completed': true},
      {'key': 'services', 'required': true, 'completed': true},
    ],
  });

  @override
  Future<String> submit() async {
    log.add('submit');
    return 'submitted';
  }
}

/// Kasbiy profil: o'qish soxta, saqlash — jurnalga.
class _SpyProfile extends OwnProfileController {
  _SpyProfile(this.saved, {this.fail = false});
  final List<OwnLawyerInput> saved;
  final bool fail;

  @override
  Future<OwnLawyerProfile> build() async {
    if (fail) throw ApiError(500);
    return OwnLawyerProfile.fromJson({
      'lawyer_name': 'Dilnoza Rahimova',
      'region': 'tashkent',
      'district': 'Yunusobod tumani',
      'languages': ['uz', 'ru'],
      'specializations': ['family-divorce'],
      'education': 'TDYU',
      'license_number': 'AD-04512',
      'experience_years': 12,
      'lawyer_experience_years': 3,
      ownLawyerKeptKeys.single: 400000,
      'total_cases': 64,
      'wins_count': 41,
      'partial_wins_count': 14,
      'bio': "Oilaviy nizolar bo'yicha 12 yillik tajriba.",
    });
  }

  @override
  Future<void> save(OwnLawyerInput input) async => saved.add(input);
}

class _SpyVerification extends VerificationRequestController {
  _SpyVerification(this.log);
  final List<String> log;
  @override
  Future<void> send() async => log.add('verify');
}

List<ServiceCategory> _cats() => ServiceCategory.listOfJson(const [
  {'id': 'c1', 'title': 'Жиноят ишлари', 'slug': 'jinoyat-ishlari'},
]);

List<CategoryNode> _tree() => CategoryNode.listOfJson(const [
  {
    'id': 'c1',
    'title': 'Жиноят ишлари',
    'children': [
      {'id': 's1', 'title': 'Ҳимоя', 'parent_id': 'c1'},
    ],
  },
]);

final _achievementConfig = AchievementConfig.fromJson(const {
  'process_stages': [
    {'value': 'court', 'label': 'Sud'},
  ],
  'result_scopes': [
    {'value': 'full', 'label': "To'liq"},
  ],
  'evidence': {
    'required': true,
    'min_files': 1,
    'max_files': 5,
    'allowed_extensions': ['pdf'],
  },
  'description': {'min_length': 30, 'max_length': 2000},
});

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tapIn(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  late Prefs prefs;
  setUp(() async => prefs = await previewPrefs());

  testWidgets('verification: all steps done — submit is pinned, sends once, then shows "sent"', (tester) async {
    _tallView(tester);
    final log = <String>[];
    await tester.pumpWidget(
      appHarness(
        const OnboardingScreen(),
        overrides: [
          ...sellerProfileOverrides(role: 'yurist', limited: true),
          onboardingProgressProvider.overrideWith(() => _DoneOnboarding(log)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_l.sellerProfileV3VerifyDoneLead), findsOneWidget);
    expect(
      find.text(_l.sellerCabinetOnboardingDoneLead),
      findsNothing,
      reason: 'it is not under review before sending',
    );
    expect(find.text(_l.sellerCabinetStepFill), findsNothing, reason: 'completed steps have no actions');
    await tester.tap(find.text(_l.sellerCabinetSubmit));
    await tester.pumpAndSettle();
    expect(log, ['submit']);
    expect(find.text(_l.sellerProfileV3VerifySentTitle), findsOneWidget);
    expect(find.text(_l.sellerCabinetSubmit), findsNothing);
  });

  group('profile tab', () {
    testWidgets('verification falls back to profile.* like the cabinet', (tester) async {
      _tallView(tester);
      final cabinet = {
        ...previewSellerCabinetJson(),
        'verification': null,
        'profile': {'lawyer_name': 'Dilnoza Rahimova', 'verification_status': 'approved', 'is_verified': true},
      };
      await tester.pumpWidget(
        appHarness(
          const SellerProfileScreen(),
          overrides: sellerProfileOverrides(prefs: prefs, session: () => _Session(cabinet)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(AppIcons.verifiedFill), findsOneWidget);
      expect(find.text(_l.sellerCabinetVerifyCta), findsNothing, reason: 'an approved seller is not asked to verify');
    });

    testWidgets('active but not verified: "request verification" asks in a sheet, then sends', (tester) async {
      _tallView(tester);
      final log = <String>[];
      final cabinet = {...previewSellerCabinetJson(), 'verification': 'pending'};
      await tester.pumpWidget(
        appHarness(
          const SellerProfileScreen(),
          overrides: [
            ...sellerProfileOverrides(prefs: prefs, session: () => _Session(cabinet)),
            verificationRequestProvider.overrideWith(() => _SpyVerification(log)),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(AppIcons.verifiedFill), findsNothing);
      await tester.tap(find.text(_l.sellerCabinetVerifyCta));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerProfileV3VerifyAskTitle), findsOneWidget);
      expect(log, isEmpty, reason: 'nothing is sent before the confirmation');
      await tester.tap(find.text(_l.sellerProfileV3VerifyAskConfirm));
      await tester.pumpAndSettle();
      expect(log, ['verify']);
    });
  });

  group('profile edit screen', () {
    testWidgets('load error: app bar, retry and a Material page', (tester) async {
      await tester.pumpWidget(
        appHarness(
          const SellerProfileEditScreen(),
          overrides: [...sellerProfileOverrides(), ownProfileProvider.overrideWith(() => _SpyProfile([], fail: true))],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, _l.profileEditTitle), findsOneWidget);
      expect(find.text(_l.commonServerError), findsOneWidget);
      expect(find.ancestor(of: find.text(_l.commonRetry), matching: find.byType(Scaffold)), findsOneWidget);
    });

    testWidgets('data: one app bar, the v3 groups and a pinned save', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const SellerProfileEditScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      for (final caption in [
        _l.sellerProfileV3EditMain,
        _l.sellerCabinetStructure,
        _l.sellerCabinetAreasTitle,
        _l.sellerProfileV3EditBio,
      ]) {
        // 2026-11-27: guruh nomlari qalin, oddiy yozuvda (kulrang KATTA HARF yo'q).
        expect(find.text(caption), findsOneWidget, reason: caption);
        expect(find.text(caption.toUpperCase()), findsNothing, reason: caption);
      }
      // "Ishlar soni" yo'q (2026-11-28, egasi: qo'lda o'zgartirish mantiqsiz).
      expect(find.text(_l.sellerProfileV3EditCases), findsNothing);
      expect(find.text(_l.sellerProfileV3CasesTotal), findsNothing);
      // Rad etilgan atamalar (2026-11-21) — kalitlari ham olib tashlangan.
      expect(find.text('Muvaffaqiyat darajasi'), findsNothing);
      expect(find.text('Toshkent shahri, Yunusobod tumani'), findsOneWidget);
      expect(find.text(_l.commonSave), findsOneWidget);
    });

    testWidgets('region: an app sheet; the pick shows in the row and marks the form dirty', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const SellerProfileEditScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);

      await _tapIn(tester, find.text(_l.sellerCabinetRegion));
      final select = find.byType(SelectBox<String>);
      expect(select, findsOneWidget);
      await tester.tap(select);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l.sellerCabinetRegionSamarkand).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l.commonDone));
      await tester.pumpAndSettle();

      expect(find.text('${_l.sellerCabinetRegionSamarkand}, Yunusobod tumani'), findsOneWidget);
      unawaited(tester.state<NavigatorState>(find.byType(Navigator)).maybePop());
      await tester.pumpAndSettle();
      expect(find.text(_l.commonDiscardTitle), findsOneWidget);
      expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).danger, isTrue);
    });

    testWidgets('save: same PUT /lawyers/me fields; the account only when the name changed', (tester) async {
      _tallView(tester);
      final saved = <OwnLawyerInput>[];
      final api = PreviewSellerAccountApi();
      await tester.pumpWidget(
        appHarness(
          const SellerProfileEditScreen(),
          overrides: [
            ...sellerProfileOverrides(api: api),
            ownProfileProvider.overrideWith(() => _SpyProfile(saved)),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Ism o'zgarmagan: faqat kasbiy profil.
      await _tapIn(tester, find.text(_l.commonSave));
      expect(saved, hasLength(1));
      final body = saved.single.toJson();
      expect(body['seller_type'], 'advokat');
      expect(body.containsKey('license_number'), isFalse, reason: 'advocates never send it');
      expect(body.containsKey('experience_years'), isFalse);
      expect(body[ownLawyerKeptKeys.single], 400000, reason: 'the kept value goes back unchanged');
      expect(body['lawyer_experience_years'], 3);
      expect(api.puts, isEmpty);
    });

    testWidgets('save: a new name goes to PUT /clients/me (only the name)', (tester) async {
      _tallView(tester);
      final saved = <OwnLawyerInput>[];
      final api = PreviewSellerAccountApi();
      await tester.pumpWidget(
        appHarness(
          const SellerProfileEditScreen(),
          overrides: [
            ...sellerProfileOverrides(api: api),
            ownProfileProvider.overrideWith(() => _SpyProfile(saved)),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // F.I.Sh. alohida maydonlarda (w3-seller-money): familiya o'zgaradi, saqlanadigan nom bitta.
      await tester.enterText(find.widgetWithText(TextField, 'Rahimova'), 'Karimova');
      await _tapIn(tester, find.text(_l.commonSave));
      expect(saved, hasLength(1));
      expect(api.puts, [
        {'name': 'Dilnoza Karimova'},
      ]);
    });

    testWidgets('no extra fields (the kept value is sent unchanged); contacts in the bio are not saved', (
      tester,
    ) async {
      _tallView(tester);
      final saved = <OwnLawyerInput>[];
      await tester.pumpWidget(
        appHarness(
          const SellerProfileEditScreen(),
          overrides: [...sellerProfileOverrides(), ownProfileProvider.overrideWith(() => _SpyProfile(saved))],
        ),
      );
      await tester.pumpAndSettle();

      // Ilovada tahrirlanmaydigan maydon formada ko'rinmaydi.
      expect(find.widgetWithText(TextField, '400 000'), findsNothing);
      expect(find.textContaining('400 000'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, "Oilaviy nizolar bo'yicha 12 yillik tajriba."),
        'Tel: +998 90 123 45 67',
      );
      // Oldingi xabar (SnackBar) pastki tugmani yopmasin.
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first)).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await _tapIn(tester, find.text(_l.commonSave));
      expect(saved, isEmpty);
      expect(find.text(_l.commonContactBlocked), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Tel: +998 90 123 45 67'),
        "Oilaviy nizolar bo'yicha tajriba.",
      );
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first)).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await _tapIn(tester, find.text(_l.commonSave));
      expect(saved, hasLength(1));
      expect(saved.single.kept, {
        ownLawyerKeptKeys.single: 400000,
      }, reason: 'PUT replaces the record: the kept value goes back unchanged');
    });

    testWidgets('areas: "Add" opens a page with checkboxes; the pick shows as a capsule', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const SellerProfileEditScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      await _tapIn(tester, find.text(_l.sellerProfileV3AreasAdd));
      expect(find.byType(PracticeAreaPickerScreen), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.text(_l.sellerCabinetPaFamily));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TickCheckbox, _l.sellerCabinetPaFamilyPaternity));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l.commonDone));
      await tester.pumpAndSettle();

      expect(find.byType(PracticeAreaPickerScreen), findsNothing);
      expect(find.text(_l.sellerCabinetPaFamilyPaternity), findsOneWidget);
    });
  });

  group('forms watch the categories', () {
    testWidgets('achievement: a failed category list can be retried, then the saved category shows', (tester) async {
      _tallView(tester);
      var calls = 0;
      final source = Achievement.fromJson(const {
        'id': 'a1',
        'root_id': 'r1',
        'status': 'approved',
        'process_stage': 'court',
        'result_scope': 'full',
        'category_id': 'c1',
        'achieved_at': '2025-06-01',
        'description': "Mijoz to'liq oqlandi, ish sudda tugatildi.",
      });
      await tester.pumpWidget(
        appHarness(
          AchievementFormScreen(config: _achievementConfig, source: source),
          overrides: [
            serviceCategoriesProvider.overrideWith((ref) async {
              calls++;
              if (calls == 1) throw ApiError(500);
              return _cats();
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l.commonRetry), findsOneWidget);
      expect(find.textContaining(_l.sellerCabinetCatCriminal), findsNothing);

      await tester.tap(find.text(_l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text(_l.commonRetry), findsNothing);
      expect(
        find.textContaining(_l.sellerCabinetCatCriminal),
        findsOneWidget,
        reason: 'the revised record keeps its category',
      );
    });

    testWidgets('experience: the category list arriving late still fills the field', (tester) async {
      _tallView(tester);
      final cats = Completer<List<ServiceCategory>>();
      final source = ExperienceItem.fromJson(const {
        'id': 'x1',
        'root_id': 'x1',
        'status': 'approved',
        'experience_kind': 'category_experience',
        'category_id': 'c1',
        'workplace': '"Adolat" advokatlik byurosi',
        'positions': [
          {'title': 'Advokat', 'started_at': '2018-01-10T00:00:00Z', 'is_current': true},
        ],
        'description': 'Sud majlislarida himoyachi sifatida qatnashish va hujjatlar tayyorlash.',
      });
      await tester.pumpWidget(
        appHarness(
          ExperienceFormScreen(kind: ExperienceItem.categoryKind, source: source),
          overrides: [
            serviceCategoriesProvider.overrideWith((ref) => cats.future),
            categoryTreeProvider.overrideWith((ref) async => _tree()),
          ],
        ),
      );
      await tester.pump();
      // 2026-11-24 (forma to'plami): kategoriya qatori — yuklanayotganda o'ngda aylana va "Ro'yxat yuklanmoqda".
      final row = find.byKey(const ValueKey('merit-category-row'));
      expect(find.descendant(of: row, matching: find.byType(CircularProgressIndicator)), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text(_l.sellerMeritsCategoryLoading)), findsOneWidget);
      expect(find.textContaining(_l.sellerCabinetCatCriminal), findsNothing);

      cats.complete(_cats());
      await tester.pumpAndSettle();
      expect(find.descendant(of: row, matching: find.byType(CircularProgressIndicator)), findsNothing);
      expect(find.textContaining(_l.sellerCabinetCatCriminal), findsOneWidget);

      // Tahrirda kategoriya o'zgarmaydi: qator nofaol, bosilsa oyna ochilmaydi.
      expect(find.text(_l.sellerCabinetCategoryLocked), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('experience: a category picked from the sheet opens its subcategory capsules', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        appHarness(
          const ExperienceFormScreen(kind: ExperienceItem.categoryKind),
          overrides: [
            serviceCategoriesProvider.overrideWith((ref) async => _cats()),
            categoryTreeProvider.overrideWith((ref) async => _tree()),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('merit-category-row'));
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text(_l.sellerCabinetAnySubcategory), findsNothing);

      await tester.tap(field);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      await tester.tap(find.descendant(of: sheet, matching: find.textContaining(_l.sellerCabinetCatCriminal)));
      await tester.pumpAndSettle();

      expect(sheet, findsNothing);
      expect(find.descendant(of: field, matching: find.textContaining(_l.sellerCabinetCatCriminal)), findsOneWidget);
      expect(find.text(_l.sellerCabinetAnySubcategory), findsOneWidget);
      expect(find.text('Himoya'), findsOneWidget);
    });
  });

  test('review notifications (licence, achievement, experience) open their pages for a seller', () {
    String? route(String event, {bool seller = true}) => notificationRouteFor(
      NotificationItem.fromJson({
        'id': 'n1',
        'kind': 'in_app',
        'data': {'event': event},
      }),
      isSeller: seller,
      chatAllowed: true,
      policy: const RolePolicyState.off(),
    );
    expect(route('marketplace.advocate_license_reviewed'), Routes.license);
    expect(route('marketplace.advocate_practice_updated'), Routes.license);
    expect(route('marketplace.achievement_reviewed'), Routes.achievements);
    expect(route('marketplace.experience_reviewed'), Routes.experience);
    expect(route('marketplace.experience_review_chat_opened'), Routes.experience);
    expect(route('marketplace.achievement_reviewed', seller: false), isNull, reason: 'clients have no such page');
  });

  test('a seller without a role session is not affected (AppRole sanity)', () {
    expect(roleFromBackend('advokat_tashkiloti'), AppRole.advocate);
  });
}
