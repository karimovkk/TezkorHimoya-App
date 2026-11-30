import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/ui/register_screen.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/flow_header.dart';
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

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'auth_fakes.dart';

/// Ro'yxatdan o'tish joylashuvi haqiqiy shriftlar bilan: 320–430 pt ×
/// uz/uz_Cyrl/ru/en × matn ×1/×1,3/×2. Har holatda (mijoz formasi, kasb oynasi,
/// advokat formasi, taklif kodi — qator, xato va "Taklif qilgan", kod oynasi,
/// 422 `region_invalid` — viloyat ostida, 503 xabari, kod qadami; alohida —
/// 409) hech narsa toshmaydi, matn "…" bilan kesilmaydi va so'z o'rtasidan
/// bo'linmaydi, tugmalar ekranda, bosish maydonlari ≥ 48 pt.

class _Legal implements LegalRepository {
  static const _docs = [
    ('user_offer', 'Foydalanuvchi ofertasi'),
    ('privacy', 'Maxfiylik siyosati'),
    ('platform_rules', 'Platforma qoidalari'),
    ('cookie', 'Cookie siyosati'),
    ('personal_data_consent', "Shaxsiy ma'lumotlarni qayta ishlashga rozilik"),
    ('lawyer_partnership_offer', 'Hamkorlik ofertasi'),
    ('organization_agreement', 'Advokatlik tuzilmasi bilan shartnoma'),
  ];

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

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

final _sizes = <double, double>{320: 568, 375: 667, 393: 852, 430: 932};

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump(const Duration(milliseconds: 700));
}

Future<void> _pumpRegister(
  WidgetTester tester, {
  required FakeAuthRepository repo,
  required Size size,
  required String lang,
  required double scale,
  bool dark = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/flow',
    routes: [
      GoRoute(path: '/flow', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: Routes.welcome, builder: (_, _) => const SizedBox()),
      GoRoute(path: Routes.login, builder: (_, _) => const SizedBox()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        legalRepositoryProvider.overrideWithValue(_Legal()),
        prefsProvider.overrideWithValue(prefs),
        langCodeProvider.overrideWithValue(previewLocale(lang).languageCode),
        sessionProvider.overrideWith(FakeSession.new),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: _delegates,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// Matnlari tekshiriladigan joylar.
List<Finder> _roots(AppLocalizations l) => [
  find.byType(FlowHeader),
  find.byType(RegisterRoleSlot),
  find.byType(ProRoleSheet),
  find.byType(RegisterChannelSheet),
  find.byType(OtpChannelOption),
  find.byType(AppButton),
  find.byType(AuthMessage),
  find.byType(RegisterConsent),
  find.byType(AppSelectField<UzRegion>),
  find.byType(PhoneField),
  find.byType(OtpTimer),
  find.ancestor(of: find.widgetWithText(TextButton, l.authGoLogin), matching: find.byType(Wrap)),
];

/// Hech narsa toshmaydi; matn kesilmaydi va so'z o'rtasidan bo'linmaydi.
void _checkTexts(WidgetTester tester, AppLocalizations l, String where) {
  final ex = tester.takeException();
  expect(ex, isNull, reason: where);
  final seen = <RenderParagraph>{};
  for (final root in _roots(l)) {
    for (final e in find.descendant(of: root, matching: find.byType(RichText)).evaluate()) {
      final p = e.renderObject;
      if (p is! RenderParagraph || !p.hasSize || !seen.add(p)) continue;
      final text = p.text.toPlainText();
      expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
      expect(
        p.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(p.size.width + 0.5),
        reason: '$where: a word of "$text" is broken',
      );
    }
  }
}

/// Rol joyi: chapda belgi yoki rasm bo'lsa — sarlavha uning yonida bir qatorga
/// sig'adi (aks holda belgi yo'q — matnga joy); belgi — portfel yoki bolg'acha.
void _checkSlot(WidgetTester tester, String title, String where) {
  final slot = find.byType(RegisterRoleSlot);
  for (final e in find.descendant(of: slot, matching: find.byType(IconTile)).evaluate()) {
    expect((e.widget as IconTile).icon, anyOf(RolePicker.briefcase, AppIcons.gavel), reason: '$where: slot glyph');
  }
  if (find.descendant(of: slot, matching: find.byType(Image)).evaluate().isEmpty) return;
  final p = tester.renderObject<RenderParagraph>(find.descendant(of: slot, matching: find.text(title)));
  expect(
    p.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(p.size.width + 0.5),
    reason: '$where: "$title" wraps beside the slot glyph',
  );
}

/// Vidjet butunlay ekranda.
void _inView(WidgetTester tester, Finder f, Size view, String where) {
  final r = tester.getRect(f);
  expect(r.left, greaterThanOrEqualTo(-0.5), reason: where);
  expect(r.top, greaterThanOrEqualTo(-0.5), reason: where);
  expect(r.right, lessThanOrEqualTo(view.width + 0.5), reason: where);
  expect(r.bottom, lessThanOrEqualTo(view.height + 0.5), reason: where);
}

void _tall(WidgetTester tester, Finder f, String where) {
  for (final e in f.evaluate()) {
    final box = e.renderObject! as RenderBox;
    expect(box.size.height, greaterThanOrEqualTo(48 - 0.01), reason: '$where: ${e.widget.runtimeType} tap target');
  }
}

Finder _pageButton(AppLocalizations l, String label) =>
    find.descendant(of: find.byType(AuthFlowScaffold), matching: find.widgetWithText(AppButton, label));

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _fill(WidgetTester tester, AppLocalizations l, {required String region}) async {
  await tester.enterText(find.widgetWithText(TextFormField, l.authFirstName), 'Aziz');
  await tester.enterText(find.widgetWithText(TextFormField, l.authLastName), 'Karimov');
  await tester.enterText(find.widgetWithText(TextFormField, l.commonPhone), '901234567');
  await tester.enterText(find.widgetWithText(TextFormField, l.commonPassword), 'secret-pass');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  await _tapVisible(tester, find.byType(AppSelectField<UzRegion>));
  // Ro'yxat pastda bo'lsa — oynadagi ro'yxat suriladi.
  await tester.scrollUntilVisible(
    find.text(region),
    120,
    scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
  );
  await _tapVisible(tester, find.text(region).last);
  await _tapVisible(tester, find.text(l.authConsentTitle));
}

void main() {
  setUpAll(loadPreviewFonts);

  /// Butun yo'l: mijoz formasi → kasb oynasi → advokat formasi → kod oynasi →
  /// 503 → SMS orqali → kod qadami.
  Future<void> walk(
    WidgetTester tester, {
    required double width,
    required String lang,
    required double scale,
    bool dark = false,
  }) async {
    final view = Size(width, _sizes[width]!);
    final l = await AppLocalizations.delegate.load(previewLocale(lang));
    final repo = FakeAuthRepository()
      ..starts.add(
        ApiError.fromResponse(422, {
          'detail': {
            'code': 'region_invalid',
            'allowed': ['tashkent'],
          },
        }),
      )
      ..starts.add(ApiError.fromResponse(503, {'detail': 'provider down'}))
      ..starts.add(challenge('v1', method: 'sms'));
    await _pumpRegister(tester, repo: repo, size: view, lang: lang, scale: scale, dark: dark);
    final tag = '${width.toInt()} $lang ×$scale${dark ? ' dark' : ''}';

    // 1. Mijoz formasi: rol joyi pastki panel ustida (×2 dan boshqasida to'liq).
    _checkTexts(tester, l, '$tag client form');
    _checkSlot(tester, l.authProEntryTitle, '$tag client form');
    final continueButton = _pageButton(l, l.commonContinue);
    _inView(tester, continueButton, view, '$tag continue');
    final panelTop = tester.getTopLeft(continueButton).dy - 8;
    final slot = tester.getRect(find.byType(RegisterRoleSlot));
    expect(slot.top, lessThan(panelTop), reason: '$tag slot top');
    if (scale < 2) expect(slot.bottom, lessThanOrEqualTo(panelTop + 0.5), reason: '$tag whole slot');
    _tall(tester, find.byType(RegisterRoleSlot), tag);
    _tall(tester, find.widgetWithText(TextButton, l.authGoLogin), tag);

    // 2. Kasb oynasi.
    await _tapVisible(tester, find.byType(RegisterRoleSlot));
    _checkTexts(tester, l, '$tag pro sheet');
    expect(tester.getSize(find.byType(ProRoleSheet)).height, lessThanOrEqualTo(view.height * 0.9 + 0.5));
    final cards = find.descendant(
      of: find.byType(ProRoleSheet),
      matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.inMutuallyExclusiveGroup == true),
    );
    expect(cards, findsNWidgets(2));
    _tall(tester, cards, '$tag cards');
    _tall(tester, find.widgetWithText(TextButton, l.authProStayClient), '$tag stay client');
    await _tapVisible(tester, find.descendant(of: find.byType(ProRoleSheet), matching: find.text(l.authRoleAdvocate)));
    expect(find.byType(ProRoleSheet), findsNothing, reason: tag);

    // 3. Advokat formasi (eng uzun viloyat nomi bilan).
    _checkTexts(tester, l, '$tag advocate form');
    _checkSlot(tester, l.authProAccountAdvocate, '$tag advocate form');
    await _fill(tester, l, region: l.authRegionKarakalpakstan);
    _checkTexts(tester, l, '$tag advocate form filled');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    // 4. Kod oynasi → 422 `region_invalid`: oyna yopiladi, xato viloyat ostida.
    await tester.tap(continueButton);
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsOneWidget, reason: tag);
    await tester.tap(find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton)));
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsNothing, reason: '$tag region 422');
    final regionError = find.descendant(
      of: find.byType(AppSelectField<UzRegion>),
      matching: find.text(l.authRegionInvalid),
    );
    expect(regionError, findsOneWidget, reason: tag);
    final panelTop2 = tester.getTopLeft(continueButton).dy - 8;
    expect(tester.getTopLeft(regionError).dy, lessThan(panelTop2), reason: '$tag region error in view');
    expect(tester.getTopLeft(regionError).dy, greaterThan(0), reason: '$tag region error in view');
    _checkTexts(tester, l, '$tag region 422');

    // 4a. Yana kod oynasi.
    await tester.tap(continueButton);
    await _settle(tester);
    expect(find.byType(RegisterChannelSheet), findsOneWidget, reason: tag);
    _checkTexts(tester, l, '$tag code sheet');
    expect(tester.getSize(find.byType(RegisterChannelSheet)).height, lessThanOrEqualTo(view.height * 0.9 + 0.5));
    final sheetButton = find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton));
    _inView(tester, sheetButton, view, '$tag sheet button');
    _tall(tester, find.byType(OtpChannelOption), '$tag options');

    // 5. 503: xabar va boshqa kanal.
    await tester.tap(sheetButton);
    await _settle(tester);
    expect(find.text(l.authSendVia(l.authChannelSms)), findsOneWidget, reason: tag);
    _checkTexts(tester, l, '$tag 503');
    _inView(tester, sheetButton, view, '$tag sheet button (503)');

    // 6. SMS orqali → kod qadami.
    await _tapVisible(tester, find.text(l.authSendVia(l.authChannelSms)));
    expect(find.byType(RegisterChannelSheet), findsNothing, reason: tag);
    expect(find.text('2/2'), findsOneWidget, reason: tag);
    _checkTexts(tester, l, '$tag code step');
    _inView(tester, _pageButton(l, l.commonConfirm), view, '$tag confirm');
    await tester.pumpWidget(const SizedBox());
  }

  group('register layout: 320–430 pt × uz/uz_Cyrl/ru/en × text ×1/×1.3/×2', () {
    for (final width in _sizes.keys) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('$width pt, $lang, ×$scale', (tester) async {
            await walk(tester, width: width, lang: lang, scale: scale);
          });
        }
      }
    }
    testWidgets('320 pt, uz_Latn, ×2', (tester) async => walk(tester, width: 320, lang: 'uz_Latn', scale: 2));
    testWidgets('320 pt, uz, ×2, dark', (tester) async => walk(tester, width: 320, lang: 'uz', scale: 2, dark: true));
    testWidgets('393 pt, ru, ×1, dark', (tester) async => walk(tester, width: 393, lang: 'ru', scale: 1, dark: true));
  });

  group('register layout: a taken phone (409) on the form', () {
    for (final width in [320.0, 393.0]) {
      for (final lang in ['uz', 'ru']) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$width pt, $lang, ×$scale', (tester) async {
            final view = Size(width, _sizes[width]!);
            final l = await AppLocalizations.delegate.load(previewLocale(lang));
            final repo = FakeAuthRepository()
              ..starts.add(ApiError.fromResponse(409, {'detail': 'Bu phone bilan user mavjud'}));
            await _pumpRegister(tester, repo: repo, size: view, lang: lang, scale: scale);
            await _fill(tester, l, region: l.authRegionTashkent);
            await tester.tap(_pageButton(l, l.commonContinue));
            await _settle(tester);
            await tester.tap(find.descendant(of: find.byType(RegisterChannelSheet), matching: find.byType(AppButton)));
            await _settle(tester);
            expect(find.byType(RegisterChannelSheet), findsNothing);
            final warning = find.ancestor(of: find.text(l.authPhoneExists), matching: find.byType(AuthMessage));
            expect(warning, findsOneWidget);
            // Ogohlantirish ko'rinadigan joyda (telefon maydoniga aylantirilgan).
            final panelTop = tester.getTopLeft(_pageButton(l, l.commonContinue)).dy - 8;
            expect(tester.getTopLeft(warning).dy, lessThan(panelTop));
            _checkTexts(tester, l, '409 $width $lang ×$scale');
            _tall(tester, find.descendant(of: warning, matching: find.byType(TextButton)), '409 Kirish');
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });

  testWidgets('393×852 with the iPhone safe areas: the consent tick box is visible without scrolling', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    tester.view.padding = const FakeViewPadding(top: 177, bottom: 102);
    tester.view.viewPadding = const FakeViewPadding(top: 177, bottom: 102);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _pumpRegister(tester, repo: FakeAuthRepository(), size: const Size(393, 852), lang: 'uz', scale: 1);
    // Eng ko'p uchraydigan ekranda: kirishda portfel belgisi (sarlavha yonida, bir qatorda).
    expect(
      find.descendant(
        of: find.byType(RegisterRoleSlot),
        matching: find.byWidgetPredicate((w) => w is IconTile && w.icon == RolePicker.briefcase),
      ),
      findsOneWidget,
    );
    _checkSlot(tester, l.authProEntryTitle, '393 safe areas');
    final panelTop = tester.getTopLeft(_pageButton(l, l.commonContinue)).dy - 8;
    // Katakcha (22 pt) va "Shartlarga roziman" pastki panel ustida — surmasdan ko'rinadi.
    final tick = tester.getTopLeft(find.byType(TickCheckbox)).dy;
    expect(tick, greaterThan(0));
    expect(tick + 22, lessThanOrEqualTo(panelTop));
    expect(tester.getRect(find.text(l.authConsentTitle)).bottom, lessThanOrEqualTo(panelTop));
    // "Hisobingiz bormi? Kirish" — forma oxirida (pastki panelda faqat tugma): rozilikdan keyin, bir oz
    // surilsa ko'rinadi.
    final login = find.widgetWithText(TextButton, l.authGoLogin);
    expect(find.descendant(of: find.byType(SingleChildScrollView), matching: login), findsOneWidget);
    expect(tester.getTopLeft(login).dy, greaterThan(tester.getBottomLeft(find.byType(RegisterConsent)).dy));
    await tester.ensureVisible(login);
    await tester.pump();
    expect(tester.getRect(login).bottom, lessThanOrEqualTo(panelTop + 0.5));
    expect(tester.getRect(login).top, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
  });
}
