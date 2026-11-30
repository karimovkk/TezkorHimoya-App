// Dizayn sayohati — kirish bo'limi. Simulyatorda ekranlarni bosib o'tadi va
// `SHOT:<nom>` belgisini chiqaradi; `tool/design_tour.sh` shu paytda rasm oladi.
//
// Xavfsizlik: auth repozitoriysi va sessiya soxta (FakeAuthRepository,
// FakeSession) — kod so'rovi, kirish va parol tiklash production'ga
// YUBORILMAYDI, tokenlar qurilmaga yozilmaydi. Ishga tushirishda
// API_BASE/WS_BASE ham ulanib bo'lmaydigan manzilga qo'yiladi.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/pro_role_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_role_slot.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';

import '../test/features/auth/auth_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

/// Rasm olish belgisi: ekran tinchlangach chiqariladi, keyin skriptga vaqt beriladi.
Future<void> _shot(String name) async {
  await _wait(900);
  // ignore: avoid_print
  print('SHOT:01_kirish/$name');
  await _wait(2600);
}

const _docs = [
  ('user_offer', 'Foydalanuvchi ofertasi'),
  ('privacy', 'Maxfiylik siyosati'),
  ('platform_rules', 'Platforma qoidalari'),
  ('cookie', 'Cookie siyosati'),
  ('personal_data_consent', "Shaxsiy ma'lumotlarni qayta ishlashga rozilik"),
  ('remote_assistance_consent', 'Tezkor Himoya ichida masofaviy yordamga rozilik'),
  // Backendda bor, lekin mobil ilovada ko'rsatilmaydi (yosh cheklovi yo'q).
  ('age_18', "18 yoshdan katta foydalanuvchi tasdig'i"),
];

/// Huquqiy hujjatlar ham soxta (tarmoqsiz).
class _TourLegal implements LegalRepository {
  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => [
    for (final (slug, title) in _docs)
      ConsentDoc.fromJson({'id': slug, 'slug': slug, 'version': '1.0', 'title': title}),
  ];

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => getDocBySlug(id, lang);

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async {
    final title = _docs.firstWhere((d) => d.$1 == slug, orElse: () => (slug, slug)).$2;
    return ConsentDoc.fromJson({
      'id': slug,
      'slug': slug,
      'version': '1.0',
      'title': title,
      'created_at': '2026-11-01T09:00:00Z',
      'body':
          '1. Umumiy qoidalar\n\nUshbu hujjat Tezkor Himoya platformasidan foydalanish shartlarini '
          'belgilaydi. Platformadan foydalanish orqali siz quyidagi shartlarga rozilik bildirasiz.\n\n'
          '2. Tomonlarning huquq va majburiyatlari\n\nFoydalanuvchi o\'zi haqida to\'g\'ri ma\'lumot '
          'beradi va hisobining xavfsizligi uchun javob beradi.\n\n'
          '3. Maxfiylik\n\nShaxsiy ma\'lumotlar faqat xizmat ko\'rsatish uchun ishlatiladi.',
    });
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('kirish bo\'limi', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    final challengeJson = {
      'verification_id': 'demo',
      'phone': '+998901234567',
      'delivery_method': 'telegram_bot',
      'telegram_bot_link': 'https://t.me/example_bot?start=demo',
      'expires_in': 120,
      'resend_after': 60,
    };
    final repo = FakeAuthRepository()
      ..starts.add(OtpChallenge.fromJson(challengeJson))
      ..starts.add(OtpChallenge.fromJson({...challengeJson, 'verification_id': 'demo-2'}))
      ..forgots.add(
        OtpChallenge.fromJson({
          'verification_id': 'reset-demo',
          'phone': '+998901234567',
          'delivery_method': 'sms',
          'expires_in': 120,
          'resend_after': 60,
        }),
      )
      ..resets.add(null)
      ..logins.add(
        LoginResult.fromJson({
          'two_factor_required': true,
          'verification_id': '2fa-demo',
          'method': 'sms',
          'phone': '+998901234567',
          'expires_in': 120,
        }),
      )
      ..verifies.add(RegisterSignedIn(tokens('tour')));
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(repo),
          legalRepositoryProvider.overrideWithValue(_TourLegal()),
          sessionProvider.overrideWith(FakeSession.new),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    Future<void> go(String path) async {
      container.read(routerProvider).go(path);
      await _wait(900);
    }

    Future<void> next() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await _wait(300);
      // Sahifadagi tugma (kod oynasi ochiq bo'lsa ham — uning ortidagi emas).
      await tester.tap(
        find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, l.commonContinue)),
      );
      await _wait(1100);
    }

    /// Kod oynasidagi "Kod olish".
    Future<void> getCode() async {
      await tester.tap(
        find.descendant(of: find.byType(RegisterChannelSheet), matching: find.widgetWithText(AppButton, l.authGetCode)),
      );
      await _wait(1100);
    }

    Future<void> fillForm() async {
      await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
      await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
      await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
      await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
      FocusManager.instance.primaryFocus?.unfocus();
      await _wait(500);
      await tester.tap(find.byType(AppSelectField<UzRegion>));
      await _wait(900);
      await tester.tap(find.text(l.authRegionTashkent).last);
      await _wait(700);
    }

    await _wait(4200); // kirish animatsiyasi
    // Kirmagan foydalanuvchi: xush kelibsiz sahifasi ("Hisob yaratish" / "Kirish").
    await _shot('01_xush_kelibsiz');

    // ── Til tanlash oynasi
    await tester.tap(find.byType(LanguageSwitch));
    await _wait(900);
    await _shot('02_til_tanlash');
    await tester.tap(find.text(l.commonLanguageUz).last);
    await _wait(800);

    // ── Ro'yxatdan o'tish: forma ("Advokat yoki yuristmisiz?" → kasb oynasi) →
    // kod oynasi → kod
    await tester.tap(find.text(l.authCreateAccount));
    await _wait(1300);
    await _shot('03_forma');
    await tester.tap(find.byType(RegisterRoleSlot));
    await _wait(900);
    await _shot('04_kasb_oynasi');
    await tester.tap(find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleAdvocate)));
    await _wait(1000);
    await _shot('05_forma_advokat');
    await tester.tap(find.byType(RegisterRoleSlot));
    await _wait(900);
    await tester.tap(find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authProStayClient)));
    await _wait(900);
    await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
    await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
    FocusManager.instance.primaryFocus?.unfocus();
    await _wait(500);
    await tester.tap(find.byType(AppSelectField<UzRegion>));
    await _wait(1000);
    await _shot('06_viloyat_oynasi');
    await tester.tap(find.text(l.authRegionTashkent).last);
    await _wait(700);
    await tester.scrollUntilVisible(find.byType(TickCheckbox), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byType(TickCheckbox));
    await _wait(500);
    await tester.tap(find.text(l.authConsentTitle));
    await _wait(900);
    await _shot('07_forma_rozilik');
    // "Foydalanish shartlari" — alohida sahifa (2026-11-20, oyna emas); hujjat —
    // ko'ruvchida. Ko'ruvchidan va sahifadan "orqaga" — forma.
    await tester.tapOnText(find.textRange.ofSubstring(l.legalDocTerms));
    await _wait(1200);
    await _shot('08_shartlar_sahifasi');
    await tester.tap(find.text('Cookie siyosati'));
    await _wait(1200);
    await _shot('08b_hujjat_korish');
    await tester.tap(find.byIcon(AppIcons.back).last);
    await _wait(900);
    await tester.tap(find.byIcon(AppIcons.back).last);
    await _wait(900);
    await next();
    await _shot('09_kod_oynasi');
    await getCode();
    await _shot('10_kod_kiritish');

    // ── Parolni tiklash: telefon → kod → yangi parol → tayyor → (2FA)
    await go(Routes.login);
    await tester.tap(find.text(l.authForgotPassword));
    await _wait(1300);
    await _shot('11_parol_telefon');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await next();
    await _shot('12_parol_kod');
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '123456');
    await _wait(1400);
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetNewPassword), 'new-secret-1');
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'new-secret-1');
    FocusManager.instance.primaryFocus?.unfocus();
    await _wait(500);
    await _shot('13_parol_yangi');
    await tester.tap(find.widgetWithText(AppButton, l.commonContinue));
    await _wait(500);
    // ignore: avoid_print
    print('SHOT:01_kirish/14_parol_yangilandi');
    // Yakundan keyin yangi parol bilan kirish → 2FA sahifasi.
    await _wait(3600);
    await _shot('15_ikki_bosqich');

    // ── Ro'yxatdan o'tish yakuni: "Hisob yaratildi"
    await go(Routes.register);
    await _wait(600);
    await fillForm();
    await tester.scrollUntilVisible(find.byType(TickCheckbox), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(l.authConsentTitle));
    await _wait(600);
    await next();
    await getCode();
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '123456');
    // Yakun 1.3 s ko'rinadi: rasm undan oldin olinadi.
    await _wait(420);
    // ignore: avoid_print
    print('SHOT:01_kirish/16_hisob_yaratildi');
    await _wait(3000);
  });
}
