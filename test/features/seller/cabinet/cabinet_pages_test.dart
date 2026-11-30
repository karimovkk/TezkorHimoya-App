// Advokat/yurist ichki sahifalari (v3 "A", 2026-11-21): Profil tabi,
// "Tasdiqdan o'tish", Ish vaqti, Guvohnoma, Yutuqlar, Tajriba va (avvalgidek)
// tasdiqlanmagan advokatning "Xizmatlarim" qulfi. Ma'lumot — xotiradagi
// soxta omborlar (`test_preview/fakes/seller_profile_fakes.dart`), tarmoq yo'q.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/availability_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/license_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/onboarding_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/achievement_card.dart';

import '../../../../test_preview/fakes/seller_cabinet_fakes.dart';
import '../../../../test_preview/fakes/seller_profile_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

/// Uzun ro'yxatlar to'liq quriladi (testda pastdagi bo'limlar ham ko'rinsin).
void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _Session extends SessionController {
  _Session(this._state);
  final SessionState _state;
  @override
  SessionState build() => _state;
}

void main() {
  late Prefs prefs;
  setUp(() async => prefs = await previewPrefs());

  group('profile tab', () {
    testWidgets('approved advocate: the v3 menu with the schedule and the licence status', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const SellerProfileScreen(), overrides: sellerProfileOverrides(prefs: prefs)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Dilnoza Rahimova'), findsOneWidget);
      expect(find.text('${_l.sellerCabinetRoleAdvocate} · ${_l.sellerCabinetRegionTashkent}'), findsOneWidget);
      expect(find.byIcon(AppIcons.verifiedFill), findsOneWidget, reason: 'approved: the seal next to the name');
      // 2026-11-23 (egasi: takrorlar yo'q): Xizmatlarim — pastki menyuda, Uchrashuv yozuvlari — bosh sahifada
      // va yon menyuda, Skanerlarim — Fayllarimda.
      for (final gone in [_l.sellerV3KitTabServices, _l.recordingsMenu, _l.scannerMenu]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(find.text(_l.sellerCabinetQuickSchedule), findsOneWidget);
      expect(find.text('Du–Ju, 09:00–18:00 · Sh, 10:00–15:00'), findsOneWidget);
      expect(find.text(_l.sellerCabinetQuickLicense), findsOneWidget);
      expect(find.text(_l.sellerCabinetPracticeChanges), findsOneWidget, reason: 'licence status under its row');
      expect(find.text(_l.sellerCabinetQuickExperience), findsOneWidget);
      expect(find.text(_l.sellerCabinetQuickAchievements), findsOneWidget);
      // 2026-11-27: ko'rgazma bloki bor — uning "Ko'rish ›" i o'sha sahifani ochadi, qator takrorlanmaydi;
      // xavfsizlik, til va xabarnomalar — ko'k paneldagi «Sozlamalar»da (profilda takrorlanmaydi).
      expect(find.text(_l.sellerProfileV3PublicView), findsNothing);
      expect(find.text(_l.securityTitle), findsNothing);
      expect(find.text(_l.settingsHubTitle), findsOneWidget);
      expect(find.text(_l.supportFbTitle), findsOneWidget);
      expect(find.text(_l.profileSignOut), findsOneWidget);
      expect(find.text(_l.sellerKitMenuVerify), findsNothing);
      expect(find.text(_l.sellerCabinetVerifyCta), findsNothing);
      // Statistika va eski bloklar yo'q.
      expect(find.text(_l.sellerCabinetProfessionalTitle), findsNothing);
      expect(find.text(_l.sellerCabinetStatusApproved), findsNothing, reason: 'no green status chip');
    });

    testWidgets('limited advocate: verification first, with progress; tab-bar and home sections not repeated', (
      tester,
    ) async {
      _tallView(tester);
      await tester.pumpWidget(
        appHarness(const SellerProfileScreen(), overrides: sellerProfileOverrides(prefs: prefs, limited: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l.sellerKitMenuVerify), findsOneWidget);
      expect(find.text(_l.sellerProfileV3VerifyProgress(2, 5)), findsOneWidget);
      expect(find.text(_l.sellerV3KitTabServices), findsNothing, reason: 'Xizmatlarim is a tab, open to everyone');
      expect(find.text(_l.sellerCabinetQuickSchedule), findsOneWidget);
      expect(find.text(_l.sellerCabinetQuickLicense), findsOneWidget);
      expect(find.text(_l.sellerCabinetQuickExperience), findsOneWidget);
      expect(find.text(_l.recordingsMenu), findsNothing, reason: 'recordings — in the side menu');
      expect(find.byIcon(AppIcons.verifiedFill), findsNothing);
    });

    testWidgets('yurist: no licence and no achievements', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        appHarness(
          const SellerProfileScreen(),
          overrides: sellerProfileOverrides(prefs: prefs, role: 'yurist'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('${_l.sellerCabinetRoleLawyer} · ${_l.sellerCabinetRegionTashkent}'), findsOneWidget);
      expect(find.text(_l.sellerCabinetQuickLicense), findsNothing);
      expect(find.text(_l.sellerCabinetQuickAchievements), findsNothing);
      expect(find.text(_l.sellerCabinetQuickExperience), findsOneWidget);
    });

    testWidgets('sign out asks in a red bottom sheet, not a Material dialog', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const SellerProfileScreen(), overrides: sellerProfileOverrides(prefs: prefs)));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l.profileSignOut));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      final sheet = find.byType(ActionSheet);
      expect(sheet, findsOneWidget);
      expect(tester.widget<ActionSheet>(sheet).danger, isTrue);
      expect(find.text(_l.profileSignOutTitle), findsOneWidget);
    });
  });

  testWidgets('verification: done steps first, document upload and identity link, no submit yet', (tester) async {
    _tallView(tester);
    await tester.pumpWidget(
      appHarness(
        const OnboardingScreen(),
        overrides: sellerProfileOverrides(prefs: prefs, role: 'yurist', limited: true),
      ),
    );
    await tester.pumpAndSettle();

    final steps = tester.widget<VerticalSteps>(find.byType(VerticalSteps));
    expect(steps.current, 2, reason: 'two steps are done');
    expect(steps.steps.take(2).map((s) => s.title), [_l.sellerCabinetStepProfile, _l.sellerProfileV3StepIdentity]);
    expect(find.text(_l.sellerProfileV3VerifyLead(2, 5)), findsOneWidget);
    expect(find.text(_l.sellerCabinetDocUpload), findsOneWidget);
    // Yuristning xizmatlar va sozlamalar qadamlari veb-kabinetda yakunlanadi — ilovada amal yo'q.
    expect(find.text(_l.sellerCabinetStepFill), findsNothing);
    expect(find.text(_l.sellerServicesV3SetupText), findsNWidgets(2));
    expect(find.text(_l.sellerCabinetSubmit), findsNothing, reason: 'not every step is done');
    // Cheklangan hisobda bitta tasdiq yo'li — qo'lda tekshiruv so'rovi kartasi yo'q.
    expect(find.text(_l.sellerCabinetVerifyCta), findsNothing);
  });

  testWidgets('services: a pending advocate gets the lock screen', (tester) async {
    await tester.pumpWidget(
      appHarness(
        const ServicesScreen(),
        overrides: [
          sessionProvider.overrideWith(
            () => _Session(
              SessionState(
                status: AuthStatus.signedIn,
                user: AppUser.fromJson(const {'id': 'u1', 'role': 'advokat', 'account_status': 'pending'}),
                seller: SellerAccess.fromJson(previewSellerCabinetJson(limited: true)),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_l.sellerCabinetServicesPendingAction), findsOneWidget);
  });

  group('availability', () {
    testWidgets('seven days, hours, a day off and the deadlines', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      // 24/7 kaliti (o'chiq) va 7 kun.
      expect(find.byType(Switch), findsNWidgets(8));
      expect(find.text(_l.sellerCabinetAllDayTitle), findsOneWidget);
      expect(find.text('18:00'), findsNWidgets(5));
      expect(find.text(_l.sellerCabinetDayOff), findsOneWidget);
      // Javob muddati — bitta savol (Tezkor Himoya yuborgan buyurtma alohida so'ralmaydi).
      expect(find.text(_l.sellerCabinetContactQuestion), findsOneWidget);
      expect(find.text(_l.sellerCabinetDlAutoTitle), findsNothing);
      expect(find.text(_l.sellerProfileV3Minutes(30)), findsOneWidget);
      expect(find.textContaining(_l.sellerCabinetWorkDaysCount(6)), findsOneWidget);
      expect(find.textContaining('Du–Sha'), findsNothing, reason: 'no hard-coded schedule in the hints');
    });

    testWidgets('a switch turns a day off; leaving with changes asks first', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      // Birinchi kalit — 24/7, ikkinchisi — dushanba.
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerCabinetDayOff), findsNWidgets(2));
      expect(find.textContaining(_l.sellerCabinetWorkDaysCount(5)), findsOneWidget);
      expect(tester.widgetList<Switch>(find.byType(Switch)).elementAt(1).value, isFalse);

      await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pumpAndSettle();
      expect(find.text(_l.commonDiscardTitle), findsOneWidget);
    });

    testWidgets('a time opens the app time sheet (no Material picker)', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('09:00').first);
      await tester.pumpAndSettle();
      expect(find.byType(TimeSheet), findsOneWidget);
      expect(find.byType(TimePickerDialog), findsNothing);
    });

    testWidgets('24/7: one switch fills every day around the clock and hides the days; off brings them back', (
      tester,
    ) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerCabinetBenefitClockText), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('availability-24-7')));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsOneWidget, reason: 'the day rows are gone');
      // «Ish vaqti nima beradi»dagi muddat gapi 24/7 ga almashadi.
      expect(find.text(_l.sellerCabinetBenefitClockAllDay), findsOneWidget);
      expect(find.text(_l.sellerCabinetBenefitClockText), findsNothing);
      await tester.tap(find.byKey(const ValueKey('availability-24-7')));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsNWidgets(8));
      expect(find.text('18:00'), findsNWidgets(5), reason: 'the old schedule is back');
      expect(find.text(_l.sellerCabinetBenefitClockText), findsOneWidget);
    });

    testWidgets('«Ish vaqti nima beradi» is on top: three points, before the 24/7 row; hints do not repeat them', (
      tester,
    ) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();
      final title = find.text(_l.sellerCabinetBenefitsTitle);
      expect(title, findsOneWidget);
      for (final t in [
        _l.sellerCabinetBenefitSeeTitle,
        _l.sellerCabinetBenefitClockTitle,
        _l.sellerCabinetBenefitOrdersTitle,
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(tester.getRect(title).top, lessThan(tester.getRect(find.byKey(const ValueKey('availability-24-7'))).top));
      expect(find.text(_l.sellerProfileV3DeadlinesHint), findsNothing, reason: 'said once, in the card');
    });

    testWidgets('deadline sheet: presets, 1–30 check and the new value', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const AvailabilityScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l.sellerProfileV3Minutes(30)));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      // Oyna ichidagi tanlov — ChoicePills (ro'yxat filtri emas).
      expect(find.descendant(of: sheet, matching: find.byType(ChoicePills<int>)), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.byType(CapsuleFilterBar<int>)), findsNothing);
      // Eng ko'pi 30 daqiqa (2026-11-27, egasi).
      await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), '45');
      await tester.tap(find.text(_l.commonDone));
      await tester.pumpAndSettle();
      expect(find.descendant(of: sheet, matching: find.text(_l.sellerCabinetContactLimit)), findsWidgets);

      await tester.tap(find.descendant(of: sheet, matching: find.text(_l.sellerCabinetMinutes(20))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l.commonDone));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.text(_l.sellerProfileV3Minutes(20)), findsOneWidget);
    });
  });

  group('licence', () {
    testWidgets('changes requested: status, operator note, practising period and resubmit', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const LicenseScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      expect(find.text(_l.sellerCabinetPracticeChanges), findsOneWidget);
      expect(find.text("Guvohnomaning orqa tomoni ham ko'rinsin"), findsOneWidget);
      expect(find.text(_l.sellerProfileV3YearsMonths(11, 11)), findsOneWidget, reason: 'not "11,97"');
      expect(find.textContaining('11,97'), findsNothing);
      expect(find.text(_l.sellerCabinetPracticeResubmit), findsOneWidget);

      await tester.tap(find.text(_l.sellerCabinetPracticeResubmit));
      await tester.pumpAndSettle();
      final form = tester.widget<LicenseFormScreen>(find.byType(LicenseFormScreen));
      expect(form.sourceId, 'v-7', reason: 'a resubmission names the last review');
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('a yurist sees that the page is for advocates', (tester) async {
      await tester.pumpWidget(appHarness(const LicenseScreen(), overrides: sellerProfileOverrides(role: 'yurist')));
      await tester.pumpAndSettle();

      expect(find.text(_l.sellerCabinetAdvocateOnly), findsOneWidget);
    });
  });

  testWidgets('achievements: four capsules filter the cards, no stat tiles', (tester) async {
    _tallView(tester);
    await tester.pumpWidget(appHarness(const AchievementsScreen(), overrides: sellerProfileOverrides()));
    await tester.pumpAndSettle();

    expect(find.byType(AchievementCard), findsNWidgets(3));
    expect(find.textContaining(_l.sellerCabinetCatCriminal), findsWidgets);
    expect(find.text(_l.sellerCabinetSumTotal), findsNothing);

    await tester.tap(find.text(_l.sellerProfileV3FilterReturned));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementCard), findsOneWidget);
    expect(find.text("Qarorning to'liq nusxasini yuklang"), findsOneWidget);
    expect(find.text(_l.sellerCabinetExpFixAndResend), findsOneWidget);

    await tester.tap(find.text(_l.sellerCabinetSumApproved));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementCard), findsOneWidget);
    expect(find.text(_l.sellerProfileV3AchApprovedText), findsOneWidget);
  });

  group('experience', () {
    testWidgets('advocate: two kinds as capsules; cancelling a review asks first', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const ExperienceScreen(), overrides: sellerProfileOverrides()));
      await tester.pumpAndSettle();

      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(CapsuleFilterBar<String>), findsOneWidget);
      expect(find.text('"Adolat" advokatlik byurosi'), findsOneWidget);

      await tester.tap(find.text(_l.sellerCabinetExpCancelPending));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerProfileV3ExpCancelTitle), findsOneWidget);
      await tester.tap(find.text(_l.commonBack));
      await tester.pumpAndSettle();
      expect(find.text(_l.sellerProfileV3ExpCancelTitle), findsNothing);
      expect(find.text(_l.sellerCabinetExpCancelPending), findsOneWidget, reason: 'nothing was cancelled');

      await tester.tap(find.text(_l.sellerCabinetExpTabPre));
      await tester.pumpAndSettle();
      expect(find.text('Toshkent shahar prokuraturasi'), findsOneWidget);
      expect(find.text(_l.sellerCabinetPreAdd), findsOneWidget);
    });

    testWidgets('yurist: category experience only; no summary number line (cards carry their years)', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(appHarness(const ExperienceScreen(), overrides: sellerProfileOverrides(role: 'yurist')));
      await tester.pumpAndSettle();

      expect(find.byType(CapsuleFilterBar<String>), findsNothing);
      // Yig'ma "Tasdiqlangan tajriba — N yil" satri yo'q (egasi: raqamli dashboard yo'q).
      expect(find.text(_l.sellerCabinetRatingExperience), findsNothing);
      expect(find.text('${_l.sellerCabinetCatFamily} · Ajrashish'), findsOneWidget);
    });
  });
}
