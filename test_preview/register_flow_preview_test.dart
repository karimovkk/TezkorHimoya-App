// Ro'yxatdan o'tish (2026-11-20 — "Advokat yoki yuristmisiz?"): flutter test
// test_preview/register_flow_preview_test.dart → build/previews/register_*.png
//
// Mijoz formasi (393 va 430 pt), kasb oynasi, advokat formasi, kod oynasi,
// band raqam (409) ogohlantirishi, kod qadami va 320×568 da matn ×1,3.
// 422 `region_invalid` (xato viloyat ostida) → `register_region_invalid*.png`.
// Tarmoq yo'q: auth repozitoriysi, hujjatlar va sessiya soxta.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/ui/register_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/pro_role_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_role_slot.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';

import '../test/features/auth/auth_fakes.dart';
import 'preview_harness.dart';

/// Production'dagi hujjatlar (advokat va yurist hujjatlari ham).
const _docs = [
  ('user_offer', 'Foydalanuvchi ofertasi'),
  ('privacy', 'Maxfiylik siyosati'),
  ('platform_rules', 'Platforma qoidalari'),
  ('cookie', 'Cookie siyosati'),
  ('personal_data_consent', "Shaxsiy ma'lumotlarni qayta ishlashga rozilik"),
  ('remote_assistance_consent', 'Tezkor Himoya ichida masofaviy yordamga rozilik'),
  ('lawyer_partnership_offer', 'Hamkorlik ofertasi'),
  ('organization_agreement', 'Advokatlik tuzilmasi bilan shartnoma'),
  ('age_18', "18 yoshdan katta foydalanuvchi tasdig'i"),
];

class _Legal implements LegalRepository {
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
  Future<ConsentDoc> getDoc(String id, String lang) => throw UnimplementedError();

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) => throw UnimplementedError();
}

OtpChallenge _challenge(String method) => OtpChallenge.fromJson({
  'verification_id': 'v1',
  'phone': '+998901234567',
  'delivery_method': method,
  'expires_in': 120,
  'resend_after': 60,
});

void main() {
  setUpAll(loadPreviewFonts);

  late Prefs prefs;

  setUp(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
  });

  List<Override> overrides(FakeAuthRepository repo, String lang) => [
    authRepositoryProvider.overrideWithValue(repo),
    legalRepositoryProvider.overrideWithValue(_Legal()),
    prefsProvider.overrideWithValue(prefs),
    langCodeProvider.overrideWithValue(previewLocale(lang).languageCode),
    sessionProvider.overrideWith(FakeSession.new),
  ];

  GoRouter router() => GoRouter(
    initialLocation: '/flow',
    routes: [
      GoRoute(path: '/flow', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const SizedBox()),
    ],
  );

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
  }

  Future<AppLocalizations> open(
    WidgetTester tester,
    String name,
    FakeAuthRepository repo, {
    String lang = 'uz',
    Size size = const Size(393, 852),
    double textScale = 1,
    bool dark = false,
  }) async {
    await savePreview(
      tester,
      name,
      const SizedBox(),
      overrides: overrides(repo, lang),
      router: router(),
      lang: lang,
      size: size,
      textScale: textScale,
      dark: dark,
    );
    return AppLocalizations.delegate.load(previewLocale(lang));
  }

  Future<void> fill(WidgetTester tester, AppLocalizations l) async {
    await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
    await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tap(tester, find.byType(AppSelectField<UzRegion>));
    await tap(tester, find.text(l.authRegionTashkent).last);
    await tap(tester, find.text(l.authConsentTitle));
    // Sahifa boshiga (rol joyi va sarlavha ko'rinsin).
    await tester.ensureVisible(find.byType(RegisterRoleSlot));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder pageButton(String label) =>
      find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, label));

  testWidgets('client form (393, 430) and the profession sheet', (tester) async {
    await open(tester, 'register_client_form_393', FakeAuthRepository());
    final l = await open(tester, 'register_client_form_430', FakeAuthRepository(), size: const Size(430, 932));
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_pro_sheet_430');
    await open(tester, 'register_client_form_393', FakeAuthRepository());
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_pro_sheet');
    await tap(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleAdvocate)));
    await captureCurrent(tester, 'register_form_advocate');
    await fill(tester, l);
    await tap(tester, find.byType(RegisterRoleSlot));
    await tap(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleLawyer)));
    await captureCurrent(tester, 'register_form_lawyer_filled');
  });

  testWidgets('code sheet, 503 in the sheet, then the code step', (tester) async {
    final repo = FakeAuthRepository()
      ..starts.add(ApiError.fromResponse(503, {'detail': 'provider down'}))
      ..starts.add(_challenge('sms'));
    final l = await open(tester, 'register_client_form_393', repo);
    await fill(tester, l);
    await captureCurrent(tester, 'register_client_form_filled');
    await tap(tester, pageButton(l.commonContinue));
    await captureCurrent(tester, 'register_channel_sheet');
    await tap(tester, find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton)));
    await captureCurrent(tester, 'register_channel_sheet_503');
    await tap(tester, find.text(l.authSendVia(l.authChannelSms)));
    await captureCurrent(tester, 'register_code_step');
  });

  testWidgets('a taken phone (409): the warning on the form, right under the phone', (tester) async {
    final repo = FakeAuthRepository()..starts.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
    final l = await open(tester, 'register_client_form_393', repo);
    await fill(tester, l);
    await tap(tester, pageButton(l.commonContinue));
    await tap(tester, find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton)));
    await captureCurrent(tester, 'register_phone_taken');
  });

  testWidgets('320×568 with text ×1.3 (form, profession sheet, code sheet) and ×2', (tester) async {
    const small = Size(320, 568);
    final repo = FakeAuthRepository()..starts.add(_challenge('telegram_gateway'));
    final l = await open(tester, 'register_320_x1_3_form', repo, size: small, textScale: 1.3);
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_320_x1_3_pro_sheet');
    await tap(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleAdvocate)));
    await captureCurrent(tester, 'register_320_x1_3_form_advocate');
    await fill(tester, l);
    await tester.ensureVisible(find.byType(TickCheckbox));
    await tester.pump(const Duration(milliseconds: 400));
    await captureCurrent(tester, 'register_320_x1_3_form_consent');
    await tap(tester, pageButton(l.commonContinue));
    await captureCurrent(tester, 'register_320_x1_3_channel_sheet');
    await open(tester, 'register_320_x2_form', FakeAuthRepository(), size: small, textScale: 2);
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_320_x2_pro_sheet');
  });

  testWidgets('422 region_invalid: the sheet closes, the error is under the region field', (tester) async {
    const phone = Size(375, 812);
    final repo = FakeAuthRepository()
      ..starts.add(
        ApiError.fromResponse(422, {
          'detail': {
            'code': 'region_invalid',
            'allowed': ['tashkent'],
          },
        }),
      );
    final l = await open(tester, 'register_region_form_375', repo, size: phone);
    await fill(tester, l);
    // 422 `region_invalid` — oyna yopiladi, xato viloyat ostida (forma o'sha joyga suriladi).
    await tap(tester, pageButton(l.commonContinue));
    await tap(tester, find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton)));
    await captureCurrent(tester, 'register_region_invalid_375');
  });

  testWidgets('russian, cyrillic and dark', (tester) async {
    await open(tester, 'register_ru_form', FakeAuthRepository(), lang: 'ru');
    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_ru_pro_sheet');
    await tap(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(ru.authRoleLawyer)));
    await captureCurrent(tester, 'register_ru_form_lawyer');
    await open(tester, 'register_cyrl_form', FakeAuthRepository(), lang: 'uz_Cyrl');
    final l = await open(tester, 'register_dark_form', FakeAuthRepository(), dark: true);
    await tap(tester, find.byType(RegisterRoleSlot));
    await captureCurrent(tester, 'register_dark_pro_sheet');
    await tap(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleAdvocate)));
    await captureCurrent(tester, 'register_dark_form_advocate');
  });
}
