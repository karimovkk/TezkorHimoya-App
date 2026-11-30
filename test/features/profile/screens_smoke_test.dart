import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';
import 'package:tezkor_himoya_app/features/profile/ui/edit_profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/language_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/otp_channel_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/reviews_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/sessions_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/profile_header.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart' show appLockTestOverrides;
import 'fake_api.dart';

Map<String, dynamic> _userJson = {};

/// Tarmoqsiz sessiya: kirgan mijoz.
class _FakeSession extends SessionController {
  @override
  SessionState build() =>
      SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson(_userJson), policy: const RolePolicyState.off());

  @override
  Future<void> refreshUser() async {}

  @override
  Future<void> signOut({bool expired = false}) async => state = const SessionState(status: AuthStatus.signedOut);
}

/// Socketsiz hisoblagichlar.
class _FakeBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

Object? _reply(String method, String path, Object? body) => switch ((method, path)) {
  ('GET', '/clients/me') => {
    'name': 'Dilnoza Karimova',
    'phone': '+998901234567',
    'email': 'dilnoza@mail.uz',
    'avatar_url': '',
  },
  ('GET', '/auth/sessions') => [
    {
      'id': 's1',
      'device_label': 'TezkorHimoya/1.0.0 (iOS 18.1) Mobile',
      'ip': '213.230.64.10',
      'last_used_at': '2026-11-13T08:00:00Z',
      'current': true,
    },
    {'id': 's2', 'device': 'Chrome on Windows', 'ip': '10.0.0.5'},
  ],
  ('GET', '/reviews/pending') => [
    {'case_id': 'c1', 'lawyer_name': 'Jasur Rahimov', 'service': 'Maslahat'},
  ],
  ('GET', '/reviews/me') => [
    {'id': 'r1', 'lawyer_name': 'Malika', 'rating': 4, 'comment': 'Rahmat'},
  ],
  ('GET', '/auth/otp-delivery') => {
    'selected_method': 'telegram_bot',
    'default_method': 'telegram_bot',
    'language': 'uz_latn',
    'phone': '+998901234567',
    'options': [
      {'method': 'telegram_bot', 'available': true},
      {'method': 'sms', 'available': true},
      {'method': 'telegram_gateway', 'available': false},
    ],
  },
  ('POST', '/auth/2fa/start') => {'verification_id': 'tfa-1', 'expires_at': '2099-01-01T00:00:00Z'},
  ('POST', '/auth/2fa/totp/setup') => {
    'setup_id': 'ts-1',
    'secret': 'JBSWY3DPEHPK3PXP',
    'otpauth_url': 'otpauth://totp/Tezkor:+998901234567?secret=JBSWY3DPEHPK3PXP&issuer=Tezkor',
  },
  ('POST', '/auth/otp-delivery/change/start') => {
    'verification_id': 'v1',
    'phone': '+998901234567',
    'delivery_method': 'sms',
  },
  _ => <String, dynamic>{},
};

void main() {
  late Prefs prefs;

  setUp(() async {
    _userJson = {
      'id': 'u1',
      'lexgo_id': 'LX-1001',
      'role': 'client',
      'name': 'Dilnoza Karimova',
      'phone': '+998901234567',
      'two_factor_enabled': false,
    };
    SharedPreferences.setMockInitialValues({});
    prefs = await Prefs.load();
  });

  Future<FakeApi> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.4;
    addTearDown(tester.view.reset);
    final api = FakeApi(_reply);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith(_FakeSession.new),
          badgesProvider.overrideWith(_FakeBadges.new),
          profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api))),
          // Ilova qulfi — soxta ombor (Keychain/local_auth ga tegilmaydi), qulf yo'q.
          ...appLockTestOverrides(),
        ],
        child: MaterialApp(
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: screen,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return api;
  }

  /// Davriy taymerli vidjetlar (OTP taymerlari) testdan keyin qolmasin.
  Future<void> unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('profile tab: header, menu and sign out', (tester) async {
    await pump(tester, const ProfileScreen());
    // Ko'k bosh (foydalanuvchi namunasi, 2026-11-16): ism, o'z telefoni, ID,
    // "Profilni tahrirlash" va "Yordam" (2026-11-18 — "Taklif qilish" o'rnida),
    // kamera tugmasi; raqamlar qatori foydalanuvchi talabi bilan olib tashlangan.
    expect(find.text('Dilnoza Karimova'), findsOneWidget);
    expect(find.text('+998 90 123 45 67'), findsOneWidget, reason: 'own phone is shown in full');
    expect(find.text('ID LX-1001'), findsOneWidget);
    for (final label in ['Profilni tahrirlash', 'Yordam']) {
      expect(
        find.descendant(of: find.byType(ProfileHeader), matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.bySemanticsLabel('Rasmni almashtirish'), findsOneWidget);
    for (final label in ["Do'stlar", 'Sharhlar', 'Taklif qilish']) {
      expect(
        find.descendant(of: find.byType(ProfileHeader), matching: find.text(label)),
        findsNothing,
        reason: label,
      );
    }
    // "Xabarlar" pastki menyudan sarlavhaga ko'chdi (2026-11-18): qo'ng'iroqcha yonida.
    expect(find.descendant(of: find.byType(ProfileHeader), matching: find.byType(ChatsButton)), findsOneWidget);
    expect(find.descendant(of: find.byType(ProfileHeader), matching: find.byType(NotificationBell)), findsOneWidget);
    // "Mening hujjatlarim" → "Yuridik hujjatlarim" (2026-11-18).
    expect(find.text('Yuridik hujjatlarim'), findsOneWidget);
    expect(find.text('Mening hujjatlarim'), findsNothing);
    await tester.scrollUntilVisible(find.text('Faol sessiyalar'), 300);
    expect(find.text('Faol sessiyalar'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chiqish'), 300);
    // "Hisobni o'chirish" 2026-11-27 da qaytgan (App Store 5.1.1(v)): qizil qator, Chiqishdan oldin.
    expect(find.text('Hisobni o\'chirish'), findsOneWidget);
    expect(find.text('Chiqish'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('profile tab: a 2FA change that /auth/me has not returned yet is shown', (tester) async {
    await pump(tester, const ProfileScreen());
    // "Xavfsizlik" qatori (2026-11-20): ilova qulfi va 2FA holati birga.
    await tester.scrollUntilVisible(find.text('Himoya yoqilmagan'), 300);
    expect(find.text('Xavfsizlik'), findsOneWidget);
    expect(find.text('Himoya yoqilmagan'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(ProfileScreen)));
    container.read(twoFactorPatchProvider.notifier).apply(enabled: true, method: 'totp');
    await tester.pump();
    expect(find.text('2FA yoqilgan'), findsOneWidget);
    expect(find.text('Himoya yoqilmagan'), findsNothing);
    await unmount(tester);
  });

  testWidgets('edit profile: fields prefilled', (tester) async {
    await pump(tester, const EditProfileScreen());
    expect(find.widgetWithText(TextFormField, 'Dilnoza Karimova'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'dilnoza@mail.uz'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('sessions: current device marked (blue, not green); revoking asks in a red bottom sheet', (tester) async {
    await pump(tester, const SessionsScreen());
    expect(find.text('TezkorHimoya/1.0.0 (iOS 18.1) Mobile'), findsOneWidget);
    expect(find.text('Chrome on Windows'), findsOneWidget);
    expect(find.text('Shu qurilma'), findsOneWidget);
    final chip = tester.widget<StatusChip>(
      find.ancestor(of: find.text('Shu qurilma'), matching: find.byType(StatusChip)),
    );
    expect(chip.tone, AppTone.info);

    // Sessiyani yopish — pastki oyna (Material AlertDialog emas), qizil.
    final l = lookupAppLocalizations(const Locale('uz'));
    await tester.tap(find.widgetWithText(FilledButton, l.profileSessionRevoke).last);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final sheet = find.byType(ActionSheet);
    expect(sheet, findsOneWidget);
    expect(tester.widget<ActionSheet>(sheet).danger, isTrue);
    expect(find.text(l.profileSessionRevokeTitle), findsOneWidget);
    await tester.tap(find.text(l.commonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
    await unmount(tester);
  });

  testWidgets('reviews: pending and mine; rate sheet opens', (tester) async {
    await pump(tester, const ReviewsScreen());
    expect(find.text('Jasur Rahimov'), findsOneWidget);
    expect(find.text('Malika'), findsOneWidget);
    await tester.tap(find.text('Baholash'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ishni baholash'), findsOneWidget);
    expect(find.text("A'lo"), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('otp channel: only available methods; change opens the code panel', (tester) async {
    final api = await pump(tester, const OtpChannelScreen());
    expect(find.text('SMS'), findsOneWidget);
    expect(find.text('Telegram Verification Codes'), findsNothing, reason: 'unavailable option hidden');
    expect(find.text('+998 90 *** ** 67'), findsOneWidget);
    await tester.tap(find.text('SMS'));
    await tester.pump();
    await tester.tap(find.text('Tasdiqlash kodini yuborish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(api.calls.last.body, {'method': 'sms', 'language': 'uz_latn'});
    expect(find.text('Yangi usulni tasdiqlang'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('security: 2FA off for a client shows both enable options', (tester) async {
    await pump(tester, const SecurityScreen());
    expect(find.text('Authenticator ilova'), findsOneWidget);
    expect(find.text('Bir martalik kod'), findsOneWidget);
    expect(find.text("O'chirish"), findsNothing);
    await unmount(tester);
  });

  testWidgets('security: one-time code flow opens the code panel; back returns', (tester) async {
    final api = await pump(tester, const SecurityScreen());
    await tester.tap(find.text('Bir martalik kod'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(api.calls.last.path, '/auth/2fa/start');
    expect(find.text('Sizga yuborilgan kod'), findsOneWidget);
    await tester.tap(find.text('Orqaga'));
    await tester.pump();
    // Bosqichlar yumshoq almashadi (≈240 ms).
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Sizga yuborilgan kod'), findsNothing);
    expect(find.text('Bir martalik kod'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('security: authenticator setup shows the key and the code field', (tester) async {
    await pump(tester, const SecurityScreen());
    await tester.tap(find.text('Authenticator ilova'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Authenticator ilovasini ulash'), findsOneWidget);
    expect(find.text('JBSWY3DPEHPK3PXP'), findsOneWidget);
    expect(find.text('Authenticator ilovasida ochish'), findsOneWidget);
    expect(find.textContaining('QR kodni ko'), findsOneWidget, reason: 'no QR → manual key hint');
    await unmount(tester);
  });

  testWidgets('security: mandatory role with 2FA on cannot disable', (tester) async {
    _userJson = {..._userJson, 'role': 'advokat', 'two_factor_enabled': true, 'two_factor_method': 'telegram'};
    await pump(tester, const SecurityScreen());
    expect(find.text("Sizning rolingiz uchun ikki bosqichli himoya majburiy. Uni o'chirib bo'lmaydi."), findsOneWidget);
    expect(find.text("Authenticator ilovaga o'tish"), findsOneWidget);
    expect(find.text("O'chirish"), findsNothing);
    await unmount(tester);
  });

  testWidgets('security: a client with 2FA on can disable it; two_factor_required is not trusted', (tester) async {
    _userJson = {..._userJson, 'two_factor_enabled': true, 'two_factor_method': 'totp', 'two_factor_required': true};
    await pump(tester, const SecurityScreen());
    expect(find.text("O'chirish"), findsOneWidget);
    expect(find.textContaining('majburiy'), findsNothing);
    expect(find.text("Authenticator ilovaga o'tish"), findsNothing);
    // O'chirish tasdig'i — qizil pastki oyna (Material AlertDialog emas).
    await tester.tap(find.text("O'chirish"));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ActionSheet), findsOneWidget);
    expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).danger, isTrue);
    await tester.tap(find.text(lookupAppLocalizations(const Locale('uz')).commonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
    await unmount(tester);
  });

  testWidgets('security: a client session with a staff role is mandatory', (tester) async {
    _userJson = {
      ..._userJson,
      'roles': ['client', 'call_center_lawyer'],
      'two_factor_enabled': true,
    };
    await pump(tester, const SecurityScreen());
    expect(find.text("O'chirish"), findsNothing);
    expect(find.text("Authenticator ilovaga o'tish"), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('language and theme', (tester) async {
    await pump(tester, const LanguageScreen());
    expect(find.text("O'zbekcha"), findsOneWidget);
    expect(find.text('Qurilma bo\'yicha'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(prefs.locale, 'en');
    await unmount(tester);
  });
}
