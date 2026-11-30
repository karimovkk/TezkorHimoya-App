import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/reset_code_check.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_notice_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/login_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';
import 'package:tezkor_himoya_app/features/auth/logic/register_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/forgot_password_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/login_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/pending_approval_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/register_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/splash_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/staff_use_web_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/two_factor_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_art.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_option.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/pro_role_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_consent.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_role_slot.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/role_picker.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_terms_screen.dart';

import 'auth_fakes.dart';

class _PresetLogin extends LoginController {
  _PresetLogin(this.preset);
  final LoginState preset;

  @override
  LoginState build() => preset;
}

/// Haqiqiy oqim; faqat testda 60 soniyalik qayta yuborish kutishi o'tkazib yuboriladi.
class _FastResendRegister extends RegisterController {
  void skipResendWait() => state = state.copyWith(clock: OtpClock(expiresAt: state.clock.expiresAt));

  /// Amal qilayotgan kod [left] dan keyin eskiradi (haqiqiy soat bo'yicha).
  void expireIn(Duration left) => state = state.copyWith(
    clock: OtpClock(expiresAt: DateTime.now().add(left), resendAt: state.clock.resendAt),
  );
}

class _PresetNotice extends AuthNoticeController {
  _PresetNotice(this.preset);
  final AuthNotice? preset;

  @override
  AuthNotice? build() => preset;
}

class _DocsRepo implements LegalRepository {
  static final _docs = [
    ConsentDoc.fromJson({'id': 'o1', 'slug': 'user_offer', 'version': '1.0', 'title': 'Foydalanuvchi ofertasi'}),
    ConsentDoc.fromJson({'id': 'p1', 'slug': 'privacy', 'version': '1.0', 'title': 'Maxfiylik siyosati'}),
    ConsentDoc.fromJson({'id': 'c1', 'slug': 'cookie', 'version': '1.0', 'title': 'Cookie siyosati'}),
    // Yosh tasdig'i backendda bor, lekin mobil ilovada ko'rsatilmaydi va qabul qilinmaydi.
    ConsentDoc.fromJson({'id': 'a1', 'slug': 'age_18', 'version': '1.0', 'title': '18+ tasdig\'i'}),
    ConsentDoc.fromJson({'id': 'g1', 'slug': 'organization_agreement', 'version': '1.0', 'title': 'Tashkilot'}),
    // Advokat va yurist uchun (2026-11-20 dan "Foydalanish shartlari" ichida).
    ConsentDoc.fromJson({
      'id': 'h1',
      'slug': 'lawyer_partnership_offer',
      'version': '1.0',
      'title': 'Hamkorlik ofertasi',
    }),
  ];

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => _docs;

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => throw UnimplementedError();

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async => ConsentDoc.fromJson({
    ..._docs.firstWhere((d) => d.slug == slug).toJsonForTest(),
    'body': 'UMUMIY QOIDALAR\n1.1. $slug matni.',
  });
}

extension on ConsentDoc {
  Map<String, dynamic> toJsonForTest() => {'id': id, 'slug': slug, 'version': version, 'title': title};
}

/// Testda til sobit: til tanlagich Prefs'siz ishlasin.
class _FixedLocale extends LocaleController {
  _FixedLocale(this.code);
  final String code;

  @override
  Locale build() => Locale(code);
}

Widget _host(Widget child, {List<Override> overrides = const [], String lang = 'uz', FakeAuthRepository? repo}) =>
    ProviderScope(
      // Har pump — yangi konteyner (overrides soni o'zgarishi mumkin).
      key: UniqueKey(),
      // Ilovadagidek: avtomatik qayta urinish o'chiq (main.dart).
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(repo ?? FakeAuthRepository()),
        legalRepositoryProvider.overrideWithValue(_DocsRepo()),
        langCodeProvider.overrideWithValue(lang),
        localeProvider.overrideWith(() => _FixedLocale(lang)),
        ...overrides,
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: child,
      ),
    );

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Qadam almashish va oyna animatsiyalari tugaguncha (kod qadamidagi taymer
/// tufayli `pumpAndSettle` ishlatilmaydi).
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump(const Duration(milliseconds: 700));
}

/// Qadamli oqim (ro'yxatdan o'tish yoki parolni tiklash) haqiqiy go_router bilan.
/// Xush kelibsiz, kirish, "so'rov yuborildi" va 2FA sahifalari o'rnida belgi
/// matnlari. [reduceMotion] — "Harakatni kamaytirish".
Future<Widget> _flow(
  WidgetTester tester,
  Widget screen,
  FakeAuthRepository repo, {
  FakeSession? session,
  bool reduceMotion = false,
}) async {
  // Kod tasdiqlanganda rozilik navbati Prefs'ga yoziladi.
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  final router = GoRouter(
    initialLocation: '/flow',
    routes: [
      GoRoute(path: '/flow', builder: (_, _) => screen),
      GoRoute(path: Routes.welcome, builder: (_, _) => const Text('WELCOME')),
      GoRoute(path: Routes.login, builder: (_, _) => const Text('LOGIN')),
      GoRoute(path: Routes.pending, builder: (_, _) => const Text('PENDING')),
      GoRoute(path: Routes.twoFactor, builder: (_, _) => const Text('2FA')),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      legalRepositoryProvider.overrideWithValue(_DocsRepo()),
      langCodeProvider.overrideWithValue('uz'),
      localeProvider.overrideWith(() => _FixedLocale('uz')),
      sessionProvider.overrideWith(() => session ?? FakeSession()),
      prefsProvider.overrideWithValue(prefs),
      registerControllerProvider.overrideWith(_FastResendRegister.new),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: reduceMotion
          ? (context, child) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!)
          : null,
    ),
  );
}

/// Hujjat ko'ruvchisidagi matn ("O'qish" yoki varaq).
String _docText(WidgetTester tester) =>
    tester.renderObjectList<RenderDocText>(find.byType(DocText)).map((r) => r.span.toPlainText()).join('\n');

/// Sahifaning (oyna emas) asosiy tugmasi: "Davom etish".
Future<void> _continue(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(
    find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, l.commonContinue)),
  );
  await _settle(tester);
}

/// Kod oynasi ichidagi vidjet (sahifadagisi oyna ortida qoladi).
Finder _inSheet(Finder f) => find.descendant(of: find.byType(RegisterChannelSheet), matching: f);

/// Kasb oynasi ichidagi vidjet.
Finder _inProSheet(Finder f) => find.descendant(of: find.byType(ProRoleSheet), matching: f);

/// Rol joyi ichidagi matn.
Finder _inSlot(String text) => find.descendant(of: find.byType(RegisterRoleSlot), matching: find.text(text));

/// Kod oynasidagi asosiy tugma.
AppButton _sheetButton(WidgetTester tester) => tester.widget<AppButton>(_inSheet(find.byType(AppButton)));

/// Kod oynasidagi "Kod olish".
Future<void> _getCode(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(_inSheet(find.widgetWithText(AppButton, l.authGetCode)));
  await _settle(tester);
}

/// Formani to'ldiradi (viloyat — pastdan chiqadigan oynadan) va yagona rozilikni belgilaydi.
Future<void> _fillRegisterForm(WidgetTester tester, AppLocalizations l, {String phone = '901234567'}) async {
  await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
  await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
  await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), phone);
  await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
  await tester.tap(find.byType(AppSelectField<UzRegion>));
  await _settle(tester);
  await tester.tap(find.text(l.authRegionTashkent).last);
  await _settle(tester);
  await _tick(tester, l);
}

/// Rozilik katakchasi (bosilganda almashadi).
Future<void> _tick(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(find.text(l.authConsentTitle));
  await _settle(tester);
}

bool _ticked(WidgetTester tester) => tester.widget<TickCheckbox>(find.byType(TickCheckbox)).value;

/// Forma → "Davom etish" → kod oynasi.
Future<void> _toChannelSheet(WidgetTester tester, AppLocalizations l) async {
  await _fillRegisterForm(tester, l);
  await _continue(tester, l);
}

/// Forma → kod oynasi → "Kod olish" → kod qadami.
Future<void> _toCodeStep(WidgetTester tester, AppLocalizations l) async {
  await _toChannelSheet(tester, l);
  await _getCode(tester, l);
}

/// "Advokat yoki yuristmisiz?" → kasb oynasi → [role] kartasi.
Future<void> _pickPro(WidgetTester tester, AppLocalizations l, RegisterRole role) async {
  await tester.tap(find.byType(RegisterRoleSlot));
  await _settle(tester);
  await tester.tap(_inProSheet(find.text(RolePicker.label(l, role))));
  await _settle(tester);
}

/// Kod qadamidagi "Kodni boshqa usulda olish" → kod oynasi.
Future<void> _otherMethod(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(find.text(l.authOtherMethod));
  await _settle(tester);
}

/// Testdagi ro'yxatdan o'tish controlleri (60 soniyalik kutishni o'tkazish uchun).
_FastResendRegister _ctrl(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(RegisterScreen))).read(registerControllerProvider.notifier)
        as _FastResendRegister;

/// Kanal kartasi (nomi bo'yicha).
OtpChannelOption _option(WidgetTester tester, String name) =>
    tester.widget<OtpChannelOption>(find.ancestor(of: find.text(name), matching: find.byType(OtpChannelOption)));

/// Formadagi matn maydonlari (ism, familiya, telefon, parol) yozish mumkinmi.
List<bool> _fieldsEnabled(WidgetTester tester) => [
  for (final f in tester.widgetList<TextField>(
    find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(TextField)),
  ))
    f.enabled ?? true,
];

/// Telefon maydoni qizil (band raqam yoki xato).
bool _phoneRed(WidgetTester tester) =>
    tester
        .widget<TextField>(find.descendant(of: find.byType(PhoneField), matching: find.byType(TextField)))
        .decoration
        ?.error !=
    null;

/// Band raqam ogohlantirishi (telefon maydoni ostida).
Finder _phoneWarning(AppLocalizations l) =>
    find.ancestor(of: find.text(l.authPhoneExists), matching: find.byType(AuthMessage));

ApiError _conflict() => ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'});

/// Kod maydoniga (pinput) yozadi.
Future<void> _typeCode(WidgetTester tester, String code) async {
  await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), code);
  await tester.pump();
}

TwoFactorChallenge _smsChallenge() => TwoFactorChallenge.fromJson({
  'detail': {'method': 'sms', 'verification_id': 'v1', 'phone': '+998901234567'},
});

ApiError _regionInvalid() => ApiError.fromResponse(422, {
  'detail': {
    'code': 'region_invalid',
    'allowed': ['tashkent'],
  },
});

void main() {
  testWidgets('login renders in every language with the notice', (tester) async {
    for (final lang in ['uz', 'ru', 'en']) {
      await tester.pumpWidget(
        _host(
          const LoginScreen(),
          lang: lang,
          overrides: [
            authNoticeProvider.overrideWith(() => _PresetNotice(const AuthNotice(AuthNoticeKind.loginRequired))),
          ],
        ),
      );
      await tester.pump();
      final l = await AppLocalizations.delegate.load(Locale(lang));
      expect(find.text(l.authLoginHeadline), findsOneWidget);
      expect(find.text(l.authOr), findsOneWidget);
      expect(find.text(l.authCreateAccount), findsOneWidget);
      expect(find.text(l.authLoginRequired), findsOneWidget);
      expect(find.text(l.authForgotPassword), findsOneWidget);
      // Mehmon AI havolasi kirish sahifasidan olib tashlangan (foydalanuvchi qarori).
      expect(find.text(l.authGuestAi), findsNothing);
      // Til tanlagich joriy tilni ko'rsatadi.
      final langName = {'uz': l.commonLanguageUz, 'ru': l.commonLanguageRu, 'en': l.commonLanguageEn}[lang]!;
      expect(find.text(langName), findsOneWidget);
    }
  });

  testWidgets('login validates empty fields without calling the API', (tester) async {
    final repo = FakeAuthRepository();
    await tester.pumpWidget(_host(const LoginScreen(), repo: repo));
    await tester.tap(find.byType(FilledButton).first);
    await tester.pump();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.commonPhoneInvalid), findsOneWidget);
    expect(find.text(l.commonRequired), findsOneWidget);
    expect(repo.calls, isEmpty);
  });

  testWidgets('2FA screen names the channel with a masked phone', (tester) async {
    final now = DateTime.now();
    await tester.pumpWidget(
      _host(
        const TwoFactorScreen(),
        overrides: [
          loginControllerProvider.overrideWith(
            () => _PresetLogin(
              LoginState(
                phone: '+998901234567',
                challenge: _smsChallenge(),
                clock: OtpClock.issued(expiresAt: now.add(const Duration(minutes: 2)), resendWaitSec: 0, now: now),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pump();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.authSentToSms('+998 90 *** ** 67')), findsOneWidget);
    expect(find.text(l.authTwoFaVerify), findsOneWidget);
    expect(find.textContaining('901234567'), findsNothing);
  });

  testWidgets('2FA screen without a challenge offers to sign in again', (tester) async {
    await tester.pumpWidget(_host(const TwoFactorScreen()));
    await tester.pump();
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.authTwoFaMissing), findsOneWidget);
    expect(find.text(l.authTwoFaSignInAgain), findsOneWidget);
  });

  testWidgets('register opens on the form: the pro entry, one consent with document links, one "Log in"', (
    tester,
  ) async {
    _tallView(tester);
    final repo = FakeAuthRepository();
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));

    // 1/2 — forma: "Hisob yaratish", ostida rol joyi (2026-11-20: rol qadami yo'q).
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text(l.authCreateAccount), findsOneWidget);
    expect(find.text(l.authRegisterSubtitle), findsOneWidget);
    expect(_inSlot(l.authProEntryTitle), findsOneWidget);
    expect(_inSlot(l.authProEntrySubtitle), findsOneWidget);
    expect(find.byType(RolePicker), findsNothing);
    // Kasb belgilari — portfel va bolg'acha (bir rangli, fonsiz), "Tezkor navbatchi advokat" xizmati rasmi
    // emas (joyda ko'rinishi — haqiqiy shriftlar bilan `register_layout_test.dart` da).
    expect(AppGlyphs.of(RolePicker.briefcase), 'assets/images/glyphs/briefcase.png');
    expect(AppGlyphs.of(RolePicker.icon(RegisterRole.lawyer)), 'assets/images/glyphs/briefcase.png');
    expect(AppGlyphs.of(RolePicker.icon(RegisterRole.advocate)), 'assets/images/glyphs/gavel.png');
    // Otasining ismi yo'q (2026-11-18); forma — ism, familiya, telefon va parol.
    expect(find.byType(TextFormField), findsNWidgets(4));
    // Sahifada bitta "Kirish" (pastda, "Hisobingiz bormi?" yonida).
    expect(find.widgetWithText(TextButton, l.authGoLogin), findsOneWidget);
    expect(find.text(l.authHaveAccount), findsOneWidget);

    // Bitta katakcha; matnda "Foydalanish shartlari" (oferta va cookie bitta
    // havolada) va maxfiylik siyosati; yosh jumlasi, 18+ va advokat hujjatlari yo'q.
    expect(find.byType(TickCheckbox), findsOneWidget);
    expect(find.text(l.authConsentTitle), findsOneWidget);
    expect(find.textContaining(l.legalDocTerms), findsOneWidget);
    expect(find.textContaining('Maxfiylik siyosati'), findsOneWidget);
    expect(find.textContaining('Foydalanuvchi ofertasi'), findsNothing);
    expect(find.textContaining('18'), findsNothing);
    expect(find.textContaining('Tashkilot'), findsNothing);
    expect(find.textContaining('Hamkorlik'), findsNothing);

    // "Foydalanish shartlari" bosilsa (2026-11-20) — oyna emas, alohida sahifa:
    // guruh hujjatlari qatorlarda; katakcha almashmaydi.
    await tester.tapOnText(find.textRange.ofSubstring(l.legalDocTerms).first);
    await _settle(tester);
    expect(find.byType(LegalTermsScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Foydalanuvchi ofertasi'), findsOneWidget);
    expect(find.text('Cookie siyosati'), findsOneWidget);
    expect(find.text('Hamkorlik ofertasi'), findsNothing);
    // Hujjat — ko'ruvchida ("O'qish"), matni backenddan; orqaga — sahifa, yana orqaga — forma.
    await tester.tap(find.text('Cookie siyosati'));
    await _settle(tester);
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.byType(DocReadingView), findsOneWidget);
    expect(_docText(tester), contains('1.1. cookie matni.'));
    await tester.tap(find.descendant(of: find.byType(DocViewerScreen), matching: find.byIcon(AppIcons.back)));
    await _settle(tester);
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(find.byType(LegalTermsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.byType(LegalTermsScreen), findsNothing);
    expect(_ticked(tester), isFalse);

    // Alohida hujjat nomi bosilsa — o'sha hujjat ko'ruvchida (oyna emas).
    await tester.tapOnText(find.textRange.ofSubstring('Maxfiylik siyosati'));
    await _settle(tester);
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(
      find.descendant(of: find.byType(DocViewerScreen), matching: find.text('Maxfiylik siyosati')),
      findsOneWidget,
    );
    expect(_docText(tester), contains('1.1. privacy matni.'));
    await tester.tap(find.descendant(of: find.byType(DocViewerScreen), matching: find.byIcon(AppIcons.back)));
    await _settle(tester);
    expect(find.byType(DocViewerScreen), findsNothing);

    // Belgisiz "Davom etish": xato, oyna ochilmaydi, API chaqirilmaydi.
    await _continue(tester, l);
    expect(find.text(l.authConsentMissing), findsOneWidget);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    expect(repo.calls, isEmpty);

    // Belgilansa xato yo'qoladi.
    await _tick(tester, l);
    expect(find.text(l.authConsentMissing), findsNothing);
    expect(_ticked(tester), isTrue);
  });

  testWidgets('register: "Advokat yoki yuristmisiz?" opens the profession sheet; the role switches in place', (
    tester,
  ) async {
    _tallView(tester);
    final repo = FakeAuthRepository();
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await _fillRegisterForm(tester, l);
    expect(_ticked(tester), isTrue);

    // Kasb oynasi: savol, qoida (litsenziya), chapda Advokat, o'ngda Yurist —
    // hech biri tanlanmagan; izoh va "Mijoz sifatida davom etish".
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    expect(find.byType(ProRoleSheet), findsOneWidget);
    expect(_inProSheet(find.text(l.authProSheetTitle)), findsOneWidget);
    expect(_inProSheet(find.text(l.authProSheetRule(l.authRoleAdvocate, l.authRoleLawyer))), findsOneWidget);
    expect(_inProSheet(find.text(l.authProSheetNote)), findsOneWidget);
    expect(_inProSheet(find.text(l.authProStayClient)), findsOneWidget);
    final advocate = _inProSheet(find.text(l.authRoleAdvocate));
    final lawyer = _inProSheet(find.text(l.authRoleLawyer));
    expect(tester.getCenter(advocate).dx, lessThan(tester.getCenter(lawyer).dx));
    expect(_inProSheet(find.byIcon(AppIcons.check)), findsNothing);
    expect(find.text(l.authRoleClient), findsNothing);

    // Advokat: oyna yopiladi, joy "Advokat hisobi · O'zgartirish"; forma o'sha qadamda,
    // yozilganlar va viloyat joyida.
    await tester.tap(advocate);
    await _settle(tester);
    expect(find.byType(ProRoleSheet), findsNothing);
    expect(_inSlot(l.authProAccountAdvocate), findsOneWidget);
    expect(_inSlot(l.authProChange), findsOneWidget);
    expect(_inSlot(l.authProEntryTitle), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Aziz'), findsOneWidget);
    expect(find.text('Karimov'), findsOneWidget);
    expect(find.text(l.authRegionTashkent), findsOneWidget);

    // Advokat hujjatlari "Foydalanish shartlari"ga qo'shildi: belgi olinadi, izoh chiqadi.
    expect(_ticked(tester), isFalse);
    expect(find.text(l.authConsentAddedForPro(l.legalDocTerms)), findsOneWidget);
    expect(find.textContaining('Tashkilot'), findsNothing);
    await tester.tapOnText(find.textRange.ofSubstring(l.legalDocTerms).first);
    await _settle(tester);
    expect(find.descendant(of: find.byType(LegalTermsScreen), matching: find.text('Tashkilot')), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LegalTermsScreen), matching: find.text('Hamkorlik ofertasi')),
      findsOneWidget,
    );
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    await _tick(tester, l);
    expect(_ticked(tester), isTrue);
    expect(find.text(l.authConsentAddedForPro(l.legalDocTerms)), findsNothing);

    // Yana ochilsa — Advokat tanlangan; Yurist: ro'yxat qisqaradi, belgi qoladi.
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    expect(_inProSheet(find.byIcon(AppIcons.check)), findsOneWidget);
    await tester.tap(_inProSheet(find.text(l.authRoleLawyer)));
    await _settle(tester);
    expect(_inSlot(l.authProAccountLawyer), findsOneWidget);
    expect(_ticked(tester), isTrue);
    await tester.tapOnText(find.textRange.ofSubstring(l.legalDocTerms).first);
    await _settle(tester);
    expect(
      find.descendant(of: find.byType(LegalTermsScreen), matching: find.text('Hamkorlik ofertasi')),
      findsOneWidget,
    );
    expect(find.descendant(of: find.byType(LegalTermsScreen), matching: find.text('Tashkilot')), findsNothing);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);

    // "Mijoz sifatida davom etish" — kirish matni qaytadi, belgi qoladi.
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    await tester.tap(_inProSheet(find.text(l.authProStayClient)));
    await _settle(tester);
    expect(find.byType(ProRoleSheet), findsNothing);
    expect(_inSlot(l.authProEntryTitle), findsOneWidget);
    expect(_ticked(tester), isTrue);

    // Oyna tashqarisi yoki surib yopilsa — rol o'zgarmaydi.
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    await tester.tapAt(const Offset(540, 30));
    await _settle(tester);
    expect(find.byType(ProRoleSheet), findsNothing);
    expect(_inSlot(l.authProEntryTitle), findsOneWidget);
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    await tester.fling(find.byType(ProRoleSheet), const Offset(0, 800), 2500);
    await _settle(tester);
    expect(find.byType(ProRoleSheet), findsNothing);
    expect(_inSlot(l.authProEntryTitle), findsOneWidget);
    expect(repo.calls, isEmpty);
  });

  testWidgets('register: the chosen role reaches register/start', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()..starts.add(challenge('v1', method: 'telegram_gateway'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _pickPro(tester, l, RegisterRole.advocate);
    await _toCodeStep(tester, l);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.startRoles, ['advokat']);
    expect(repo.calls, ['start +998901234567 telegram_gateway']);
  });

  testWidgets('register flow: form → code sheet → code; "other method" reopens the sheet', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'sms'))
      ..starts.add(challenge('v2', method: 'telegram_gateway'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);

    // Forma "Davom etish"i kod so'ramaydi: kod oynasi ochiladi, sahifa 1/2 da.
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_inSheet(find.text(l.authChannelPickerLabel)), findsOneWidget);
    expect(_inSheet(find.text(l.authChannelSubtitle('+998 90 *** ** 67'))), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(repo.calls, isEmpty);
    // Ikki kanal (Telegram bot yo'q): avval Telegram Verification Codes (tanlangan), keyin SMS.
    expect(find.byType(OtpChannelOption), findsNWidgets(2));
    expect(find.text(l.authChannelTelegramBot), findsNothing);
    expect(
      [for (final o in tester.widgetList<OtpChannelOption>(find.byType(OtpChannelOption))) o.channel],
      [OtpChannel.telegramGateway, OtpChannel.sms],
    );
    // Belgilar fonsiz va bir rangli (`IconTile`): Telegram Verification Codes — Telegram belgisi.
    expect(find.byWidgetPredicate((w) => w is IconTile && w.icon == AppIcons.telegram), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is IconTile && w.icon == AppIcons.channelSms), findsOneWidget);
    expect(_option(tester, l.authChannelGateway).selected, isTrue);
    expect(_sheetButton(tester).label, l.authGetCode);

    // SMS → "Kod olish": oyna yopiladi, 2/2 — kod; "Tasdiqlash" kod to'lmaguncha o'chiq.
    await tester.tap(find.text(l.authChannelSms));
    await _settle(tester);
    expect(_option(tester, l.authChannelSms).selected, isTrue);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text(l.authOtpTitle), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.calls, ['start +998901234567 sms']);
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, l.commonConfirm)).onPressed, isNull);

    // "Kodni boshqa usulda olish" — oyna, boshqa kanal tanlangan; yangi kod 60 s kutishdan keyin.
    await _otherMethod(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_option(tester, l.authChannelGateway).selected, isTrue);
    final waitPrefix = l.authGetCodeIn('#').split('#').first;
    expect(_sheetButton(tester).label, startsWith(waitPrefix));
    expect(_sheetButton(tester).onPressed, isNull);
    _ctrl(tester).skipResendWait();
    await tester.pump(const Duration(seconds: 1));
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text(l.authOtpResent), findsOneWidget);
    expect(repo.calls, ['start +998901234567 sms', 'start +998901234567 telegram_gateway']);

    // Yana "boshqa usul" → amal qilayotgan kod kanali: "Davom etish" — so'rovsiz yopiladi.
    await _otherMethod(tester, l);
    expect(_option(tester, l.authChannelSms).selected, isTrue);
    await tester.tap(find.text(l.authChannelGateway));
    await _settle(tester);
    expect(_sheetButton(tester).label, l.commonContinue);
    await tester.tap(_inSheet(find.widgetWithText(AppButton, l.commonContinue)));
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.calls, hasLength(2));

    // Orqaga — forma, hammasi joyida; "Davom etish" amal qilayotgan kodni oynasiz ochadi.
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Aziz'), findsOneWidget);
    expect(_ticked(tester), isTrue);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.calls, hasLength(2));
  });

  testWidgets('register: changing the role after a code waits 60 s for a new one', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'telegram_gateway'))
      ..starts.add(challenge('v2', method: 'telegram_gateway'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toCodeStep(tester, l);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);

    // Advokat: hujjatlar ko'paydi — qayta belgilanadi; kod boshqa ma'lumot uchun — kutish.
    await _pickPro(tester, l, RegisterRole.advocate);
    await _tick(tester, l);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_sheetButton(tester).onPressed, isNull);
    expect(_sheetButton(tester).label, startsWith(l.authGetCodeIn('#').split('#').first));
    _ctrl(tester).skipResendWait();
    await tester.pump(const Duration(seconds: 1));
    await _getCode(tester, l);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.startRoles, ['client', 'advokat']);
  });

  testWidgets('register: a taken phone (409) closes the sheet and is marked right under the phone field', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(_conflict())
      ..starts.add(challenge('v1', method: 'sms'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);

    final phone = find.byType(PhoneField);
    final password = find.widgetWithText(TextFormField, l.commonPassword);
    final warning = _phoneWarning(l);

    // Oyna yopildi; ogohlantirish va "Kirish" telefon maydonining aynan ostida, maydon qizil.
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    expect(warning, findsOneWidget);
    expect(_phoneRed(tester), isTrue);
    expect(tester.getTopLeft(warning).dy, greaterThan(tester.getBottomLeft(phone).dy - 1));
    expect(tester.getBottomLeft(warning).dy, lessThan(tester.getTopLeft(password).dy));
    // Sahifada bitta "Kirish" — ogohlantirish ichida (forma oxiridagi qator yashirin).
    expect(find.widgetWithText(TextButton, l.authGoLogin), findsOneWidget);
    expect(find.descendant(of: warning, matching: find.widgetWithText(TextButton, l.authGoLogin)), findsOneWidget);
    expect(find.text(l.authHaveAccount), findsNothing);

    // Shu raqam bilan yana "Davom etish" — oyna ochilmaydi, kod so'ralmaydi.
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(warning, findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('start')), hasLength(1));

    // Raqam o'zgarsa — ogohlantirish yo'qoladi, forma oxiridagi "Kirish" qatori qaytadi; band raqam qayta
    // yozilsa — darhol chiqadi.
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234568');
    await _settle(tester);
    expect(warning, findsNothing);
    expect(_phoneRed(tester), isFalse);
    expect(find.text(l.authHaveAccount), findsOneWidget);
    expect(find.widgetWithText(TextButton, l.authGoLogin), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await _settle(tester);
    expect(warning, findsOneWidget);
    expect(_phoneRed(tester), isTrue);

    // Boshqa raqam — kod oynasi va kod shu raqamga so'raladi.
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234568');
    await _settle(tester);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    await _getCode(tester, l);
    expect(repo.calls.where((c) => c.startsWith('start')).last, 'start +998901234568 telegram_gateway');
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('register: "Log in" under a taken phone opens the login page', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()..starts.add(_conflict());
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    await tester.tap(find.descendant(of: _phoneWarning(l), matching: find.text(l.authGoLogin)));
    await _settle(tester);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('register: a taken phone found on resend goes back to the form with the warning', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'sms'))
      ..starts.add(_conflict());
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toCodeStep(tester, l);
    _ctrl(tester).skipResendWait();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(l.authOtpResend));
    await _settle(tester);
    expect(find.text('1/2'), findsOneWidget);
    expect(_phoneWarning(l), findsOneWidget);
    expect(_phoneRed(tester), isTrue);
  });

  testWidgets('register: 422 on a form field closes the sheet; on the channel it stays in the sheet', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(
        ApiError.fromResponse(422, {
          'detail': [
            {
              'loc': ['body', 'password'],
              'msg': 'Parol juda oddiy',
            },
          ],
        }),
      )
      ..starts.add(
        ApiError.fromResponse(422, {
          'detail': [
            {
              'loc': ['body', 'otp_delivery_method'],
              'msg': 'Bu usul mavjud emas',
            },
          ],
        }),
      );
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.descendant(of: find.byType(PasswordField), matching: find.text('Parol juda oddiy')), findsOneWidget);

    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_inSheet(find.text('Bu usul mavjud emas')), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('register: an unavailable channel (503) offers the other one inside the sheet', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(ApiError.fromResponse(503, {'detail': 'provider down'}))
      ..starts.add(challenge('v1', method: 'sms'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    // Oyna ochiq; boshlang'ich kanal — Telegram Verification Codes, ishlamasa faqat SMS taklif qilinadi.
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_inSheet(find.text(l.authChannelUnavailable(l.authChannelGateway))), findsOneWidget);
    expect(find.text(l.authSendVia(l.authChannelSms)), findsOneWidget);
    expect(find.text(l.authSendVia(l.authChannelGateway)), findsNothing);
    expect(find.text(l.authSendVia(l.authChannelTelegramBot)), findsNothing);
    expect(repo.calls, ['start +998901234567 telegram_gateway']);

    await tester.tap(find.text(l.authSendVia(l.authChannelSms)));
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
    expect(repo.calls, ['start +998901234567 telegram_gateway', 'start +998901234567 sms']);
  });

  testWidgets('register: 429 keeps the sheet open and the button counts down', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(ApiError.fromResponse(429, {'detail': 'Qayta yuborish uchun kuting', 'retry_after': 30}));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsOneWidget);
    expect(_inSheet(find.text('Qayta yuborish uchun kuting')), findsOneWidget);
    expect(_sheetButton(tester).label, startsWith(l.authGetCodeIn('#').split('#').first));
    expect(_sheetButton(tester).onPressed, isNull);
    expect(repo.calls, hasLength(1));
  });

  testWidgets('register: offline shows the message in the sheet; retry reaches the code', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(ApiError.network())
      ..starts.add(challenge('v1', method: 'telegram_gateway'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    expect(_inSheet(find.text(l.commonOffline)), findsOneWidget);
    expect(_sheetButton(tester).onPressed, isNotNull);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('register: the answer is shown even if the sheet was dragged closed during the request', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'telegram_gateway'))
      ..startGate = Completer<void>();
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await tester.tap(_inSheet(find.widgetWithText(AppButton, l.authGetCode)));
    await tester.pump();
    expect(_sheetButton(tester).loading, isTrue);
    await tester.fling(find.byType(RegisterChannelSheet), const Offset(0, 800), 2500);
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    // So'rov ketmoqda: forma qulf — kod aynan yuborilgan ma'lumotlarga beriladi.
    expect(_fieldsEnabled(tester), [false, false, false, false]);
    expect(tester.widget<AppSelectField<UzRegion>>(find.byType(AppSelectField<UzRegion>)).onChanged, isNull);
    expect(tester.widget<TickCheckbox>(find.byType(TickCheckbox)).onChanged, isNull);
    expect(tester.widget<RegisterRoleSlot>(find.byType(RegisterRoleSlot)).onTap, isNull);
    repo.startGate!.complete();
    await _settle(tester);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text(l.authChannelSubtitle('+998 90 *** ** 67')), findsNothing);
  });

  testWidgets('register: a 409 that arrives after the sheet was dragged closed still marks the phone', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(_conflict())
      ..startGate = Completer<void>();
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await tester.tap(_inSheet(find.widgetWithText(AppButton, l.authGetCode)));
    await tester.pump();
    await tester.fling(find.byType(RegisterChannelSheet), const Offset(0, 800), 2500);
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(_fieldsEnabled(tester), [false, false, false, false]);
    repo.startGate!.complete();
    await _settle(tester);
    expect(_phoneWarning(l), findsOneWidget);
    expect(_phoneRed(tester), isTrue);
    // Javob keldi — forma yana tahrirlanadi.
    expect(_fieldsEnabled(tester), [true, true, true, true]);
    expect(tester.widget<TickCheckbox>(find.byType(TickCheckbox)).onChanged, isNotNull);
  });

  testWidgets('register: retyping a taken phone over an old validation error marks it cleanly', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()..starts.add(_conflict());
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toChannelSheet(tester, l);
    await _getCode(tester, l);
    expect(_phoneWarning(l), findsOneWidget);

    // Noto'liq raqam → "Davom etish": tekshiruv xatosi maydon ostida.
    final phone = find.widgetWithText(TextFormField, l.commonPhone);
    final invalid = Validators.uzPhone(l, '90123')!;
    await tester.enterText(phone, '90123');
    await _settle(tester);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text(invalid), findsOneWidget);

    // Band raqam qayta yozildi: ogohlantirish va qizil chegara; eski xato matni yo'q, freymvork xatosi yo'q.
    await tester.enterText(phone, '901234567');
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(_phoneWarning(l), findsOneWidget);
    expect(_phoneRed(tester), isTrue);
    expect(find.text(invalid), findsNothing);
    expect(repo.calls.where((c) => c.startsWith('start')), hasLength(1));
  });

  testWidgets('register: a failed request for other details keeps the documents of the live code', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final session = FakeSession();
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'telegram_gateway'))
      ..starts.add(_conflict())
      ..verifies.add(RegisterSignedIn(tokens('t-new')));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo, session: session));
    await _settle(tester);
    // 1) Mijoz, 90 123 45 67 — kod berildi.
    await _toCodeStep(tester, l);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);

    // 2) Boshqa raqam, advokat: 409.
    final phone = find.widgetWithText(TextFormField, l.commonPhone);
    await tester.enterText(phone, '901234568');
    await _settle(tester);
    await _pickPro(tester, l, RegisterRole.advocate);
    await _tick(tester, l);
    await _continue(tester, l);
    await _getCode(tester, l);
    expect(_phoneWarning(l), findsOneWidget);

    // 3) Yana birinchi raqam va mijoz: amal qilayotgan kod so'rovsiz ochiladi.
    await tester.enterText(phone, '901234567');
    await _settle(tester);
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    await tester.tap(_inProSheet(find.text(l.authProStayClient)));
    await _settle(tester);
    expect(_ticked(tester), isTrue);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('2/2'), findsOneWidget);

    // 4) Tasdiqlanganda faqat mijoz hujjatlari navbatga yoziladi (advokatniki emas).
    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(session.signIns, ['t-new']);
    expect(repo.startRoles, ['client', 'advokat']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('pending_consents'), ['o1|1.0', 'p1|1.0', 'c1|1.0']);
  });

  testWidgets('register code step: Telegram button; wrong code, then locked after too many', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(
        OtpChallenge.fromJson({
          'verification_id': 'v1',
          'phone': '+998901234567',
          'delivery_method': 'telegram_bot',
          'telegram_bot_link': 'https://t.me/example_bot?start=v1',
          'expires_in': 120,
          'resend_after': 60,
        }),
      )
      ..verifies.add(ApiError.fromResponse(400, {'detail': "Tasdiqlash kodi noto'g'ri"}))
      ..verifies.add(ApiError.fromResponse(429, {'detail': "Kod 3 marta noto'g'ri kiritildi", 'retry_after': 900}));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toCodeStep(tester, l);

    expect(find.text(l.authSentToTelegramBot), findsOneWidget);
    expect(find.text(l.authOpenTelegram), findsOneWidget);
    expect(find.text(l.authOtherMethod), findsOneWidget);
    // Kod to'liq bo'lmaguncha "Tasdiqlash" bosilmaydi.
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, l.commonConfirm)).onPressed, isNull);

    // To'liq kod o'zi tekshiriladi: noto'g'ri.
    await _typeCode(tester, '111111');
    await _settle(tester);
    expect(find.text(l.authOtpIncorrect), findsOneWidget);
    expect(repo.calls.last, 'verify v1 111111');

    // Ko'p marta noto'g'ri: kod kiritish bloklanadi.
    await _typeCode(tester, '222222');
    await _settle(tester);
    expect(find.textContaining(l.authOtpBlockedTitle), findsOneWidget);
    expect(find.byType(OtpField), findsNothing);
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, l.commonConfirm)).onPressed, isNull);

    // Orqaga va yana "Davom etish": bloklangan kod qaytadi (yangi kod so'ralmaydi).
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.textContaining(l.authOtpBlockedTitle), findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('start')), hasLength(1));
  });

  testWidgets('register success (client): "Account created", then the session opens', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final session = FakeSession();
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1'))
      ..verifies.add(RegisterSignedIn(tokens('t-new')));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo, session: session));
    await _settle(tester);
    await _toCodeStep(tester, l);
    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 700));

    // Yakun: belgi va matn; sessiya animatsiyadan keyin ochiladi.
    expect(find.text(l.authRegisterDoneTitle), findsOneWidget);
    expect(find.text(l.authSigningIn), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('2/2'), findsNothing);
    expect(session.signIns, isEmpty);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(session.signIns, ['t-new']);
    // Qabul qilinadigan hujjatlar navbatda: mijoz hujjatlari, yosh tasdig'isiz.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('pending_consents'), ['o1|1.0', 'p1|1.0', 'c1|1.0']);
  });

  testWidgets('register success (advocate): the pro documents are queued too', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final session = FakeSession();
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1'))
      ..verifies.add(RegisterSignedIn(tokens('t-pro')));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo, session: session));
    await _settle(tester);
    await _pickPro(tester, l, RegisterRole.advocate);
    await _toCodeStep(tester, l);
    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(session.signIns, ['t-pro']);
    expect(repo.startRoles, ['advokat']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('pending_consents'), containsAll(['g1|1.0', 'h1|1.0']));
  });

  testWidgets('register (2FA role, 428): "Account created", then the login page', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1'))
      ..verifies.add(const RegisterLoginRequired(message: ''));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _pickPro(tester, l, RegisterRole.lawyer);
    await _toCodeStep(tester, l);
    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text(l.authRegisterDoneTitle), findsOneWidget);
    expect(find.text(l.authOpeningLogin), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('LOGIN'), findsNothing);
    await tester.pump(const Duration(milliseconds: 800));
    await _settle(tester);
    expect(find.text('LOGIN'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.text('LOGIN')));
    expect(container.read(authNoticeProvider)?.kind, AuthNoticeKind.loginRequired);
  });

  // ── Viloyat (2026-11-21, MOBILE §4) ─────────────────────────────────────

  Finder regionError(AppLocalizations l) =>
      find.descendant(of: find.byType(AppSelectField<UzRegion>), matching: find.text(l.authRegionInvalid));

  testWidgets('register: 422 region_invalid from register/start is marked under the region field', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(_regionInvalid())
      ..starts.add(challenge('v1'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _fillRegisterForm(tester, l);

    await _continue(tester, l);
    await _getCode(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    expect(regionError(l), findsOneWidget);
    expect(find.byType(AuthMessage), findsNothing, reason: 'no general message: the error has its field');

    await _continue(tester, l);
    await _getCode(tester, l);
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('register: register/verify says the region is wrong — back to the form, the field is marked', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1'))
      ..verifies.add(_regionInvalid());
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _fillRegisterForm(tester, l);
    await _continue(tester, l);
    await _getCode(tester, l);
    await _typeCode(tester, '123456');
    await _settle(tester);

    expect(repo.calls.last, 'verify v1 123456');
    expect(find.text('1/2'), findsOneWidget);
    expect(regionError(l), findsOneWidget);
  });

  testWidgets('register: a region error that only comes on resend goes back to the form under the field', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()
      ..starts.add(challenge('v1', method: 'sms'))
      ..starts.add(_regionInvalid());
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _fillRegisterForm(tester, l);
    await _continue(tester, l);
    await _getCode(tester, l);
    _ctrl(tester).skipResendWait();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(l.authOtpResend));
    await _settle(tester);
    expect(find.text('1/2'), findsOneWidget);
    expect(regionError(l), findsOneWidget);
  });

  testWidgets('register: back from an empty form leaves; with typed data it asks first', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), FakeAuthRepository()));
    await _settle(tester);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.text('WELCOME'), findsOneWidget);

    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), FakeAuthRepository()));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    expect(find.text(l.commonDiscardTitle), findsOneWidget);
    // Yagona qizil "Saqlanmagan o'zgarishlar" oynasi (showDiscardSheet): "Orqaga" — qolish.
    await tester.tap(find.text(l.commonBack));
    await _settle(tester);
    expect(find.text(l.commonDiscardTitle), findsNothing);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Aziz'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    await tester.tap(find.text(l.commonDiscardConfirm));
    await _settle(tester);
    expect(find.text('WELCOME'), findsOneWidget);
  });

  testWidgets('register, reduce motion: sheets and the role slot change without animation', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), FakeAuthRepository(), reduceMotion: true));
    await tester.pump();

    // Bitta kadrdan keyin oyna to'liq ochilgan (keyin joyi o'zgarmaydi).
    Future<void> expectSettled(Finder sheet) async {
      expect(sheet, findsOneWidget);
      final top = tester.getTopLeft(sheet).dy;
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(sheet).dy, top);
    }

    await tester.tap(find.byType(RegisterRoleSlot));
    await tester.pump();
    await expectSettled(find.byType(ProRoleSheet));

    // Karta bosilsa oyna darhol yopiladi, joy darhol "Advokat hisobi".
    await tester.tap(_inProSheet(find.text(l.authRoleAdvocate)));
    await tester.pump();
    expect(find.byType(ProRoleSheet), findsNothing);
    expect(_inSlot(l.authProAccountAdvocate), findsOneWidget);
    expect(_inSlot(l.authProEntryTitle), findsNothing);

    // Kod oynasi ham bitta kadrda.
    await _fillRegisterForm(tester, l);
    await tester.tap(
      find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, l.commonContinue)),
    );
    await tester.pump();
    await expectSettled(find.byType(RegisterChannelSheet));
  });

  testWidgets('register: "Log in" sits at the end of the form; the bottom panel is only the button, keyboard or not', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), FakeAuthRepository()));
    await _settle(tester);
    final login = find.widgetWithText(TextButton, l.authGoLogin);
    Finder inForm(Finder f) => find.descendant(of: find.byType(SingleChildScrollView), matching: f);
    final button = find.descendant(
      of: find.byType(AuthFlowScaffold),
      matching: find.widgetWithText(AppButton, l.commonContinue),
    );
    final viewHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;

    // Klaviatura yopiq: bitta "Kirish" — forma oxirida, rozilikdan keyin; panelda faqat tugma.
    expect(login, findsOneWidget);
    expect(inForm(login), findsOneWidget);
    expect(tester.getTopLeft(login).dy, greaterThan(tester.getBottomLeft(find.byType(RegisterConsent)).dy));
    expect(find.text(l.authHaveAccount), findsOneWidget);
    final gap = viewHeight - tester.getBottomLeft(button).dy;

    // Klaviatura ochiq: hammasi o'z joyida; tugma klaviatura ustida, panel balandligi o'zgarmaydi.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await _settle(tester);
    expect(login, findsOneWidget);
    expect(inForm(login), findsOneWidget);
    expect(viewHeight - 300 - tester.getBottomLeft(button).dy, closeTo(gap, 0.5));
  });

  testWidgets('register: the consent notice stays until the box is ticked again, and explains the error', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository();
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _fillRegisterForm(tester, l);
    final notice = l.authConsentAddedForPro(l.legalDocTerms);

    // Mijoz (belgilangan) → Advokat: belgi olindi, izoh.
    await _pickPro(tester, l, RegisterRole.advocate);
    expect(_ticked(tester), isFalse);
    expect(find.text(notice), findsOneWidget);

    // Advokat → Yurist: yurist hujjatlari ham belgilanmagan — izoh qoladi.
    await _pickPro(tester, l, RegisterRole.lawyer);
    expect(_inSlot(l.authProAccountLawyer), findsOneWidget);
    expect(_ticked(tester), isFalse);
    expect(find.text(notice), findsOneWidget);

    // "Davom etish": xato matni — umumiy "rozilik bildiring" emas, aynan sababi (qizil).
    await _continue(tester, l);
    expect(find.byType(RegisterChannelSheet), findsNothing);
    expect(find.text(l.authConsentMissing), findsNothing);
    expect(find.text(notice), findsOneWidget);
    final error = tester.widget<Text>(find.text(notice));
    expect(error.style?.color, Theme.of(tester.element(find.text(notice))).colorScheme.error);
    expect(repo.calls, isEmpty);

    // Mijozga qaytilsa — belgi tiklanadi, izoh va xato yo'q.
    await tester.tap(find.byType(RegisterRoleSlot));
    await _settle(tester);
    await tester.tap(_inProSheet(find.text(l.authProStayClient)));
    await _settle(tester);
    expect(_ticked(tester), isTrue);
    expect(find.text(notice), findsNothing);
    expect(find.text(l.authConsentMissing), findsNothing);
  });

  testWidgets('register: "other method" on the live code\'s channel offers "Get code" once that code expires', (
    tester,
  ) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = FakeAuthRepository()..starts.add(challenge('v1', method: 'telegram_gateway'));
    await tester.pumpWidget(await _flow(tester, const RegisterScreen(), repo));
    await _settle(tester);
    await _toCodeStep(tester, l);
    await _otherMethod(tester, l);
    await tester.tap(find.text(l.authChannelGateway));
    await _settle(tester);
    expect(_sheetButton(tester).label, l.commonContinue);

    // Kod oyna ochiq turganda eskiradi: tugma o'zi "Kod olish" bo'ladi (yopilib eski kodga qaytmaydi).
    _ctrl(tester).expireIn(const Duration(milliseconds: 300));
    await tester.pump();
    expect(_sheetButton(tester).label, l.commonContinue);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 450)));
    await tester.pump(const Duration(seconds: 1));
    expect(_sheetButton(tester).label, l.authGetCode);
    expect(_sheetButton(tester).onPressed, isNotNull);
    expect(repo.calls, hasLength(1));
  });

  testWidgets('forgot: phone → code → new password twice → done → signs in with the new password', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final session = FakeSession();
    final repo = FakeAuthRepository()
      ..forgots.add(challenge('r1'))
      ..resets.add(ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"}))
      ..resets.add(null)
      ..logins.add(
        LoginResult.fromJson({
          'access_token': 'acc-new',
          'refresh_token': 'ref',
          'user': {'id': 'u1', 'role': 'client'},
        }),
      );
    await tester.pumpWidget(await _flow(tester, const ForgotPasswordScreen(), repo, session: session));
    await _settle(tester);

    // 1-qadam: telefon; tepada foydalanuvchi bergan rangli illyustratsiya.
    expect(find.text(l.authResetTitle), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    final art = tester.widget<Image>(find.descendant(of: find.byType(AuthArt), matching: find.byType(Image)));
    expect((art.image as AssetImage).assetName, AuthArt.resetPassword);
    expect(art.color, isNull, reason: 'full colour, not tinted');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await _continue(tester, l);

    // 2-qadam: kod; raqam yashirilgan, hisob borligi aytilmaydi.
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text(l.authResetCodeSent('+998 90 *** ** 67')), findsOneWidget);
    expect(repo.calls, ['forgot +998901234567']);

    // Kod to'liq kiritilsa o'zi 3-qadamga o'tadi.
    await _typeCode(tester, '111111');
    await tester.pump(const Duration(milliseconds: 300));
    await _settle(tester);
    expect(find.text(l.authResetPasswordTitle), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);

    // Ikki parol bir xil bo'lmasa — so'rov yuborilmaydi.
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetNewPassword), 'new-secret-1');
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'other-secret');
    await _continue(tester, l);
    expect(find.text(l.authResetMismatch), findsOneWidget);
    expect(repo.calls, hasLength(1));

    // Kod noto'g'ri: kod qadamiga xato bilan qaytiladi, yangi parol saqlanadi.
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'new-secret-1');
    await _continue(tester, l);
    expect(repo.calls.last, 'reset r1 111111');
    expect(find.text(l.authOtpIncorrect), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);

    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await _settle(tester);
    expect(find.text(l.authResetPasswordTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, l.commonContinue));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(repo.calls.last, 'reset r1 123456');

    // Yakun: "Parol yangilandi", keyin yangi parol bilan o'zi kiradi.
    expect(find.text(l.authResetDone), findsOneWidget);
    expect(find.text(l.authSigningIn), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump();
    expect(repo.calls.last, 'login +998901234567 new-secret-1');
    expect(session.signIns, ['acc-new']);
  });
  testWidgets('forgot (2026-11-23): the code is checked at the code step; a wrong one stays there', (tester) async {
    _tallView(tester);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final session = FakeSession();
    final repo = FakeAuthRepository()
      ..forgots.add(challenge('r1'))
      ..codeChecks.add(ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"}))
      ..codeChecks.add(ResetCodeCheck.fromJson(const {'valid': true, 'reset_token': 'rt-1'}))
      ..resets.add(tokens('acc-reset'));
    await tester.pumpWidget(await _flow(tester, const ForgotPasswordScreen(), repo, session: session));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await _continue(tester, l);
    expect(find.text('2/3'), findsOneWidget);

    // Noto'g'ri kod: shu qadamda xato bilan qoladi, parol qadamiga o'tilmaydi.
    await _typeCode(tester, '111111');
    await tester.pump(const Duration(milliseconds: 300));
    await _settle(tester);
    expect(repo.codeCheckCalls, ['check r1 111111']);
    expect(find.text(l.authOtpIncorrect), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text(l.authResetPasswordTitle), findsNothing);

    // To'g'ri kod — yangi parol qadami; parol ruxsat bilan saqlanadi.
    await _typeCode(tester, '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await _settle(tester);
    expect(find.text(l.authResetPasswordTitle), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetNewPassword), 'new-secret-1');
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'new-secret-1');
    await tester.tap(find.widgetWithText(AppButton, l.commonContinue));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(repo.resetTokens, ['rt-1']);
    expect(find.text(l.authResetDone), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump();
    expect(session.signIns, ['acc-reset']);
  });
  testWidgets('splash shows the boot error with retry; pending and staff screens render', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.pumpWidget(
      _host(
        const SplashScreen(),
        overrides: [sessionProvider.overrideWith(() => FakeSession(SessionState(bootError: ApiError.network())))],
      ),
    );
    await tester.pump();
    // Xato kirish animatsiyasi tugagandan keyin ko'rsatiladi.
    expect(find.text(l.commonOffline), findsNothing);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.commonOffline), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const PendingApprovalScreen(),
        overrides: [
          authNoticeProvider.overrideWith(
            () => _PresetNotice(const AuthNotice(AuthNoticeKind.pending, message: "So'rov adminga yuborildi")),
          ),
        ],
      ),
    );
    await tester.pump();
    expect(find.text("So'rov adminga yuborildi"), findsOneWidget);
    expect(find.text(l.authPendingToLogin), findsOneWidget);

    await tester.pumpWidget(_host(const StaffUseWebScreen()));
    await tester.pump();
    expect(find.text(l.authStaffOpenWeb), findsOneWidget);
    expect(find.text(l.authSignOut), findsOneWidget);
  });
}
