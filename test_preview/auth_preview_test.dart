// Kirish oqimlari ko'rinishi: flutter test test_preview/auth_preview_test.dart
// → build/previews/auth_*.png
//
// Ro'yxatdan o'tish (forma → kasb oynasi → kod oynasi → kod → tayyor) va
// parolni tiklash (telefon → kod → yangi parol → tayyor) qadamlari, qorong'i
// tema, rus tili, kirill va kichik ekranlar (×2 matn bilan). Tarmoq yo'q: auth
// repozitoriysi va sessiya soxta.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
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
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/ui/forgot_password_screen.dart';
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

const _docs = [
  ('user_offer', 'Foydalanuvchi ofertasi'),
  ('privacy', 'Maxfiylik siyosati'),
  ('platform_rules', 'Platforma qoidalari'),
  ('cookie', 'Cookie siyosati'),
  ('personal_data_consent', "Shaxsiy ma'lumotlarni qayta ishlashga rozilik"),
  ('remote_assistance_consent', 'Tezkor Himoya ichida masofaviy yordamga rozilik'),
  // Advokat va yurist uchun ("Foydalanish shartlari" ichida).
  ('lawyer_partnership_offer', 'Hamkorlik ofertasi'),
  ('organization_agreement', 'Advokatlik tuzilmasi bilan shartnoma'),
  // Backendda bor, lekin mobil ilovada ko'rsatilmaydi (yosh cheklovi yo'q).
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
  Future<ConsentDoc> getDoc(String id, String lang) => getDocBySlug(id, lang);

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async => ConsentDoc.fromJson({
    'id': slug,
    'slug': slug,
    'version': '1.0',
    'title': _docs.firstWhere((d) => d.$1 == slug, orElse: () => (slug, slug)).$2,
    'created_at': '2026-11-01T09:00:00Z',
    'body':
        '1. Umumiy qoidalar\n\nUshbu hujjat Tezkor Himoya platformasidan foydalanish shartlarini '
        'belgilaydi.\n\n2. Tomonlarning huquq va majburiyatlari\n\nFoydalanuvchi o\'zi haqida '
        'to\'g\'ri ma\'lumot beradi va hisobining xavfsizligi uchun javob beradi.',
  });
}

OtpChallenge _challenge(String id, String method) => OtpChallenge.fromJson({
  'verification_id': id,
  'phone': '+998901234567',
  'delivery_method': method,
  'telegram_bot_link': 'https://t.me/example_bot?start=$id',
  'expires_in': 120,
  'resend_after': 60,
});

/// Joriy kadrni (oynalar bilan) `build/previews/<name>.png` ga yozadi.
Future<void> _snap(WidgetTester tester, String name, {int frames = 4}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Kichik ekran va katta matnda — avval ko'rinadigan joyga suriladi.
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f, warnIfMissed: false);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  setUpAll(loadPreviewFonts);

  late Prefs prefs;
  late AppLocalizations l;

  setUp(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  List<Override> overrides(FakeAuthRepository repo, {String lang = 'uz'}) => [
    authRepositoryProvider.overrideWithValue(repo),
    legalRepositoryProvider.overrideWithValue(_Legal()),
    prefsProvider.overrideWithValue(prefs),
    langCodeProvider.overrideWithValue(lang),
    sessionProvider.overrideWith(FakeSession.new),
  ];

  GoRouter router(Widget screen) => GoRouter(
    initialLocation: '/flow',
    routes: [
      GoRoute(path: '/flow', builder: (_, _) => screen),
      GoRoute(path: Routes.login, builder: (_, _) => const SizedBox()),
    ],
  );

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
    await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.byType(AppSelectField<UzRegion>));
    await _tap(tester, find.byType(AppSelectField<UzRegion>));
    await _tap(tester, find.text(l.authRegionTashkent).last);
    await tester.ensureVisible(find.text(l.authConsentTitle));
    await tester.pump();
  }

  Future<void> next(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await _tap(
      tester,
      find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, l.commonContinue)),
    );
  }

  Finder inSheet(Type sheet, Finder f) => find.descendant(of: find.byType(sheet), matching: f);

  Future<void> slotTo(WidgetTester tester, String card) async {
    await _tap(tester, find.byType(RegisterRoleSlot));
    await _tap(tester, inSheet(ProRoleSheet, find.text(card)));
  }

  Future<void> getCode(WidgetTester tester) async =>
      _tap(tester, inSheet(RegisterChannelSheet, find.byType(AppButton)));

  testWidgets('register flow', (tester) async {
    final repo = FakeAuthRepository()
      ..starts.add(_challenge('v1', 'telegram_gateway'))
      ..verifies.add(RegisterSignedIn(tokens('t')));
    await savePreview(
      tester,
      'auth_reg_1_form',
      const SizedBox(),
      overrides: overrides(repo),
      router: router(const RegisterScreen()),
    );
    // "Advokat yoki yuristmisiz?" → kasb oynasi; "Mijoz sifatida davom etish".
    await _tap(tester, find.byType(RegisterRoleSlot));
    await _snap(tester, 'auth_reg_1_pro_sheet');
    await _tap(tester, inSheet(ProRoleSheet, find.text(l.authProStayClient)));
    await _tap(tester, find.byType(AppSelectField<UzRegion>));
    await _snap(tester, 'auth_reg_1_region_sheet');
    await _tap(tester, find.text(l.authRegionTashkent).last);
    await fillForm(tester);
    // Belgisiz "Davom etish" — rozilik xatosi.
    await next(tester);
    await _snap(tester, 'auth_reg_1_form_consent_error');
    await _tap(tester, find.text(l.authConsentTitle));
    await tester.ensureVisible(find.byType(TickCheckbox));
    await _snap(tester, 'auth_reg_1_form_filled');
    // "Foydalanish shartlari" — alohida sahifa (2026-11-20, oyna emas); hujjat —
    // ko'ruvchida. Forma ostida (offstage) qoladi — "orqaga" ikki marta.
    await tester.tapOnText(find.textRange.ofSubstring(l.legalDocTerms).first);
    await _snap(tester, 'auth_reg_1_terms_page');
    await _tap(tester, find.text('Cookie siyosati'));
    await _snap(tester, 'auth_reg_1_terms_doc');
    final form = find.byType(TickCheckbox, skipOffstage: false);
    Navigator.of(tester.element(form)).pop();
    await tester.pump(const Duration(milliseconds: 600));
    Navigator.of(tester.element(form)).pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tapOnText(find.textRange.ofSubstring('Maxfiylik siyosati'));
    await _snap(tester, 'auth_reg_1_doc_viewer');
    Navigator.of(tester.element(form)).pop();
    await tester.pump(const Duration(milliseconds: 600));
    // Advokat: hujjatlari "Foydalanish shartlari"ga qo'shildi — belgi olinadi, izoh chiqadi.
    await slotTo(tester, l.authRoleAdvocate);
    await tester.ensureVisible(find.byType(TickCheckbox));
    await _snap(tester, 'auth_reg_1_form_advocate');
    // Belgisiz "Davom etish": xato — umumiy matn emas, aynan sababi (qizil).
    await next(tester);
    await tester.ensureVisible(find.byType(TickCheckbox));
    await tester.pump();
    await _snap(tester, 'auth_reg_1_form_advocate_error');
    await _tap(tester, find.text(l.authConsentTitle));
    await next(tester);
    await _snap(tester, 'auth_reg_1_channel_sheet');
    await getCode(tester);
    await _snap(tester, 'auth_reg_2_code');
    await _tap(tester, find.text(l.authOtherMethod));
    await _snap(tester, 'auth_reg_2_other_method');
    Navigator.of(tester.element(find.byType(RegisterChannelSheet))).pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await _snap(tester, 'auth_reg_3_done', frames: 1);
    // Yakundan keyin sessiya ochiladi (taymer tugasin).
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('register: a taken phone (409) and the 2FA professional (428)', (tester) async {
    final taken = FakeAuthRepository()
      ..starts.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
    await savePreview(
      tester,
      'auth_reg_1_form',
      const SizedBox(),
      overrides: overrides(taken),
      router: router(const RegisterScreen()),
    );
    await fillForm(tester);
    await _tap(tester, find.text(l.authConsentTitle));
    await next(tester);
    await getCode(tester);
    await _snap(tester, 'auth_reg_1_phone_taken');

    final pro = FakeAuthRepository()
      ..starts.add(_challenge('v1', 'sms'))
      ..verifies.add(const RegisterLoginRequired(message: ''));
    await savePreview(
      tester,
      'auth_reg_1_form',
      const SizedBox(),
      overrides: overrides(pro),
      router: router(const RegisterScreen()),
    );
    await slotTo(tester, l.authRoleLawyer);
    await fillForm(tester);
    await _tap(tester, find.text(l.authConsentTitle));
    await next(tester);
    await getCode(tester);
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await _snap(tester, 'auth_reg_3_done_pro', frames: 1);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('forgot flow', (tester) async {
    final repo = FakeAuthRepository()
      ..forgots.add(_challenge('r1', 'sms'))
      ..resets.add(tokens('t'));
    await savePreview(
      tester,
      'auth_forgot_1_phone',
      const SizedBox(),
      overrides: overrides(repo),
      router: router(const ForgotPasswordScreen()),
    );
    await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
    await next(tester);
    await _snap(tester, 'auth_forgot_2_code');
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetNewPassword), 'new-secret-1');
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'other');
    await next(tester);
    await _snap(tester, 'auth_forgot_3_password_mismatch');
    await tester.enterText(find.widgetWithText(TextFormField, l.authResetRepeat), 'new-secret-1');
    await tester.pump();
    await next(tester);
    await _snap(tester, 'auth_forgot_4_done', frames: 1);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('dark, russian, cyrillic and small screens', (tester) async {
    final repo = FakeAuthRepository()..starts.add(_challenge('v1', 'telegram_gateway'));
    await savePreview(
      tester,
      'auth_dark_form',
      const SizedBox(),
      overrides: overrides(repo),
      router: router(const RegisterScreen()),
      dark: true,
    );
    await _tap(tester, find.byType(RegisterRoleSlot));
    await _snap(tester, 'auth_dark_pro_sheet');
    await _tap(tester, inSheet(ProRoleSheet, find.text(l.authRoleAdvocate)));
    await _snap(tester, 'auth_dark_form_advocate');
    await fillForm(tester);
    await _tap(tester, find.text(l.authConsentTitle));
    await next(tester);
    await _snap(tester, 'auth_dark_channel_sheet');

    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    await savePreview(
      tester,
      'auth_ru_form',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository(), lang: 'ru'),
      router: router(const RegisterScreen()),
      lang: 'ru',
    );
    await _tap(tester, find.byType(RegisterRoleSlot));
    await _snap(tester, 'auth_ru_pro_sheet');
    await _tap(tester, inSheet(ProRoleSheet, find.text(ru.authProStayClient)));
    await savePreview(
      tester,
      'auth_cyrl_form',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository()),
      router: router(const RegisterScreen()),
      lang: 'uz_Cyrl',
    );

    await savePreview(
      tester,
      'auth_se_form',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository()),
      router: router(const RegisterScreen()),
      size: const Size(375, 667),
    );
    await savePreview(
      tester,
      'auth_320_form',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository()),
      router: router(const RegisterScreen()),
      size: const Size(320, 568),
    );
    final small = FakeAuthRepository()..starts.add(_challenge('v1', 'telegram_gateway'));
    await savePreview(
      tester,
      'auth_320_x2_form',
      const SizedBox(),
      overrides: overrides(small),
      router: router(const RegisterScreen()),
      size: const Size(320, 568),
      textScale: 2,
    );
    await _tap(tester, find.byType(RegisterRoleSlot));
    await _snap(tester, 'auth_320_x2_pro_sheet');
    await _tap(tester, inSheet(ProRoleSheet, find.text(l.authProStayClient)));
    await fillForm(tester);
    await tester.ensureVisible(find.text(l.authConsentTitle));
    await _tap(tester, find.text(l.authConsentTitle));
    await next(tester);
    await _snap(tester, 'auth_320_x2_channel_sheet');

    await savePreview(
      tester,
      'auth_se_forgot',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository()),
      router: router(const ForgotPasswordScreen()),
      size: const Size(375, 667),
    );
    await savePreview(
      tester,
      'auth_dark_forgot',
      const SizedBox(),
      overrides: overrides(FakeAuthRepository()),
      router: router(const ForgotPasswordScreen()),
      dark: true,
    );
  });
}
