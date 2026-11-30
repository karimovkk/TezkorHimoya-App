// "Profilni tahrirlash" yangi bo'laklari (w3-seller-money, web
// `SellerProfileEditor`): F.I.Sh. alohida maydonlarda (bitta `name` bo'lib
// saqlanadi), e-pochta (`PUT /clients/me {email}`), "Profil N% to'ldirilgan"
// va yetishmayotganlar (bosilsa — o'sha maydonga suriladi), pastdagi
// "Ko'rish" / "Saqlash" va saqlanmagan o'zgarishlar bilan ommaviy profil
// ("Ko'rish" — qoralama rejimi). Haqiqiy shriftlar bilan 320–430 pt × uz /
// uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2, yorug' va qorong'i — hech narsa
// "…" bilan kesilmaydi, so'z bo'linmaydi; bosiladigan joylar ≥ 48 pt. Tarmoq
// yo'q (soxta API) — production'ga hech narsa ketmaydi.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/name_fields.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_completeness.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../home/seller_home_fixtures.dart';
import '../work/work_fakes.dart';

const _widths = [320.0, 375.0, 393.0, 430.0];
const _langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const _scales = [1.0, 1.3, 2.0];

/// Advokat: rasm, e-pochta, guvohnoma va matn yetishmaydi; [complete] — hammasi bor.
ProfileCompleteness _report({bool complete = false}) => ProfileCompleteness.of(
  advocate: true,
  photo: complete ? 'p' : '',
  email: complete ? 'd@mail.uz' : '',
  region: 'tashkent',
  languages: const ['uz'],
  licenseStatus: complete ? 'approved' : 'pending_review',
  areas: const ['family-divorce'],
  bio: complete ? 'Bio' : '',
);

const _draft = PublicProfileDraft(
  name: 'Dilshod Rahimov Akmalovich',
  advocate: true,
  avatarUrl: '',
  region: 'tashkent',
  district: 'Yunusobod',
  specializations: ['family-divorce'],
  languages: ['uz', 'ru'],
  bio: 'Saqlanmagan yangi matn: oilaviy nizolar bo\'yicha 12 yillik tajriba.',
  experienceYears: 8,
  totalCases: 40,
  barAssociation: 'Toshkent shahar advokatlar hay\'ati',
  organizationName: 'Adolat',
);

/// Ommaviy profil (mijoz ko'radigan javob): tasdiqlangan, baho va xizmat bilan.
Map<String, dynamic> _publicJson() => {
  'lawyer_name': 'Eski Ism',
  'seller_type': 'advokat',
  'verification_badge': {'visible': true},
  'rating_status': 'rated',
  'rating': 4.8,
  'reviews_count': 17,
  'region': 'samarkand',
  'bio': 'Eski matn',
  'reviews': [
    {'rating': 5, 'comment': 'Zo\'r', 'author_name': 'Karimova D.', 'reply': 'Rahmat!'},
  ],
};

FakeWorkApi _api({Object? publicError}) => homeApi(
  extra: {
    'GET /marketplace/lawyers/u-advocate': (_, _) {
      if (publicError != null) throw publicError;
      return _publicJson();
    },
    'GET /marketplace/lawyers/u-advocate/services': (_, _) => const {
      'items': [
        {'id': 's1', 'title': 'Ajrashish bo\'yicha maslahat'},
      ],
    },
    'GET /clients/me': (_, _) => const {'name': 'Dilnoza Rahimova', 'email': '', 'avatar_url': ''},
    'PUT /clients/me': (_, _) => const {'ok': true},
  },
);

Future<AppLocalizations> _pump(
  WidgetTester tester,
  Widget home, {
  double width = 393,
  double height = 1400,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  await initializeDateFormatting();
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  return AppLocalizations.of(tester.element(find.byType(Scaffold).first));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, "…" yo'q, hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Bosiladigan joylar ≥ 48 × 48 pt (ekran o'quvchi tugunlari bo'yicha).
Future<void> _expectTargets(WidgetTester tester, String where) async {
  final handle = tester.ensureSemantics();
  await tester.pump();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: where);
  handle.dispose();
}

/// Forma bo'laklari: to'liqlik qatori, shaxsiy ma'lumotlar va pastki amallar.
class _Form extends StatefulWidget {
  const _Form({required this.draft, this.showErrors = false, this.serverErrors = const {}, this.onOpen});

  final SellerIdentityDraft draft;
  final bool showErrors;
  final Map<String, String> serverErrors;
  final ValueChanged<ProfileItem>? onOpen;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final anchors = ProfileFieldAnchors();

  @override
  void initState() {
    super.initState();
    widget.draft.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ProfileCompletenessBar(report: _report(), anchors: anchors, onOpen: widget.onOpen),
        const SizedBox(height: 22),
        SellerIdentityGroup(
          draft: widget.draft,
          showErrors: widget.showErrors,
          serverErrors: widget.serverErrors,
          emailKey: anchors.of(ProfileItem.email),
        ),
        // Uzun forma (rasm, hudud, …) — e-pochtadan pastda yana maydonlar.
        const SizedBox(height: 900),
        KeyedSubtree(key: anchors.of(ProfileItem.bio), child: const Text('BIO-FIELD')),
        // Pastda ham joy bor: maydon ekran tepasiga chiqa oladi (pastki tugmalar paneli endi yo'q).
        const SizedBox(height: 1000),
      ],
    ),
  );
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  group('SellerIdentityDraft', () {
    test('saqlangan ism ajratiladi; o\'zgarmasa — "o\'zgarmagan", bo\'shliqlar farqi o\'zgarish emas', () {
      final d = SellerIdentityDraft(name: 'Dilshod  Rahimov Akmalovich', email: ' d@mail.uz ');
      addTearDown(d.dispose);
      expect((d.lastName.text, d.firstName.text, d.middleName.text), ('Rahimov', 'Dilshod', 'Akmalovich'));
      expect(d.email.text, 'd@mail.uz');
      expect(d.changed, isFalse);
      d.firstName.text = ' Dilshod ';
      expect(d.nameChanged, isFalse);
      d.middleName.text = '';
      expect(d.nameChanged, isTrue);
      expect(d.fullName, 'Dilshod Rahimov');
    });

    test('eski bir so\'zli ism: ism o\'zgarmasa — tekshirilmaydi; o\'zgarsa — familiya majburiy', () {
      final d = SellerIdentityDraft(name: 'Dilshod', email: '');
      addTearDown(d.dispose);
      expect(d.valid, isTrue);
      d.firstName.text = 'Dilshodbek';
      expect(d.valid, isFalse);
      d.lastName.text = 'Rahimov';
      expect(d.valid, isTrue);
      expect(d.fullName, 'Dilshodbek Rahimov');
      d.email.text = 'noto\'g\'ri';
      expect(d.valid, isFalse);
      d.email.text = '';
      expect(d.valid, isTrue, reason: 'empty e-mail removes it');
    });
  });

  group('SellerIdentityGroup', () {
    testWidgets('to\'rt qator; xatolar faqat "Saqlash"dan keyin; profildagi ism ko\'rinishi jonli', (tester) async {
      final d = SellerIdentityDraft(name: 'Dilshod Rahimov', email: '');
      addTearDown(d.dispose);
      final l = await _pump(tester, _Form(draft: d));
      for (final label in [
        l.sellerProfileV3EditPersonal,
        l.sellerProfileV3FieldLastName,
        l.sellerProfileV3FieldFirstName,
        l.sellerProfileV3FieldMiddleName,
        l.profileEmail,
        l.sellerProfileV3EmailNote,
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text(l.sellerProfileV3NameShown('Dilshod Rahimov')), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), 'Akmalovich');
      await tester.pump();
      expect(find.text(l.sellerProfileV3NameShown('Dilshod Rahimov Akmalovich')), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '');
      await tester.pump();
      expect(find.text(l.sellerProfileV3LastNameRequired), findsNothing, reason: 'not before saving');
      await _close(tester);
    });

    testWidgets('"Saqlash"dan keyin: familiya bo\'sh, ism qisqa, otasining ismi qisqa, e-pochta noto\'g\'ri', (
      tester,
    ) async {
      final d = SellerIdentityDraft(name: 'Dilshod Rahimov', email: '');
      addTearDown(d.dispose);
      d.lastName.text = '';
      d.firstName.text = 'D';
      d.middleName.text = 'A';
      d.email.text = 'ism@mail';
      final l = await _pump(tester, _Form(draft: d, showErrors: true));
      expect(find.text(l.sellerProfileV3LastNameRequired), findsOneWidget);
      expect(find.text(l.profileNameShort), findsNWidgets(2));
      expect(find.text(l.profileEmailInvalid), findsOneWidget);
      _expectWhole(tester, 'errors');
      await _close(tester);
    });

    testWidgets('server xatolari (422): ism — karta ostida, e-pochta — maydon ostida', (tester) async {
      final d = SellerIdentityDraft(name: 'Dilshod Rahimov', email: 'd@mail.uz');
      addTearDown(d.dispose);
      await _pump(tester, _Form(draft: d, serverErrors: const {'name': 'Ism juda uzun', 'email': 'Bu e-pochta band'}));
      expect(find.text('Ism juda uzun'), findsOneWidget);
      expect(find.text('Bu e-pochta band'), findsOneWidget);
      await _close(tester);
    });
  });

  group('ProfileCompletenessBar', () {
    testWidgets('foiz va yetishmayotganlar; kapsula bosilsa — o\'sha maydonga suriladi', (tester) async {
      final d = SellerIdentityDraft(name: 'Dilshod Rahimov', email: '');
      addTearDown(d.dispose);
      final l = await _pump(tester, _Form(draft: d), height: 852);
      final r = _report();
      expect(r.missing, [ProfileItem.photo, ProfileItem.email, ProfileItem.license, ProfileItem.bio]);
      expect(find.text(l.sellerProfileV3Completeness('${r.percent}%')), findsOneWidget);
      expect(find.text(l.sellerProfileV3CompletenessMissing), findsOneWidget);
      for (final i in r.missing) {
        expect(find.byKey(ValueKey('profile-missing-${i.name}')), findsOneWidget, reason: i.name);
      }
      // "O'zim haqimda" maydoni ekrandan pastda — kapsula bosilsa ko'rinadigan joyga keladi.
      final scrollable = find.byType(Scrollable).first;
      double offset() => tester.state<ScrollableState>(scrollable).position.pixels;
      expect(offset(), 0);
      await tester.tap(find.byKey(const ValueKey('profile-missing-bio')));
      await tester.pumpAndSettle();
      expect(offset(), greaterThan(400));
      final bio = tester.getRect(find.text('BIO-FIELD'));
      expect(bio.top, lessThan(852 * 0.4), reason: 'near the top');
      await _expectTargets(tester, 'chips');
      await _close(tester);
    });

    testWidgets('to\'liq profil: "Profil to\'liq to\'ldirilgan", kapsulasiz', (tester) async {
      final l = await _pump(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ProfileCompletenessBar(report: _report(complete: true), onOpen: (_) {}),
          ),
        ),
      );
      expect(find.text(l.sellerProfileV3CompletenessDone), findsOneWidget);
      expect(find.text(l.sellerProfileV3CompletenessDoneText), findsOneWidget);
      expect(find.text(l.sellerProfileV3CompletenessMissing), findsNothing);
      await _close(tester);
    });

    testWidgets('ekran o\'quvchi: kapsula — "Email: to\'ldirish" tugmasi', (tester) async {
      final d = SellerIdentityDraft(name: 'A B', email: '');
      addTearDown(d.dispose);
      ProfileItem? opened;
      final l = await _pump(tester, _Form(draft: d, onOpen: (i) => opened = i));
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel(l.sellerProfileV3CompletenessGo(l.sellerProfileV3ItemEmail)), findsOneWidget);
      handle.dispose();
      await tester.tap(find.byKey(const ValueKey('profile-missing-email')));
      expect(opened, ProfileItem.email);
      await _close(tester);
    });
  });

  group('ommaviy profil — qoralama ("Ko\'rish")', () {
    testWidgets('saqlanmagan qiymatlar joriy profil ustida: belgi, baho, xizmat va sharh — joriydan', (tester) async {
      final api = _api();
      final l = await _pump(
        tester,
        const SellerPublicProfileScreen(draft: _draft),
        overrides: homeOverrides(api, () => HomeSession(homeSessionState())),
      );
      expect(find.byKey(const ValueKey('profile-preview-draft')), findsOneWidget);
      expect(find.text(l.sellerProfileV3PreviewDraftTitle), findsOneWidget);
      expect(find.text('Dilshod Rahimov Akmalovich'), findsOneWidget);
      expect(find.text(_draft.bio), findsOneWidget);
      expect(find.text('Eski matn'), findsNothing);
      expect(find.text(l.commonVerified), findsOneWidget, reason: 'badge from the live profile');
      await tester.scrollUntilVisible(find.text('Ajrashish bo\'yicha maslahat'), 200);
      expect(find.text('Ajrashish bo\'yicha maslahat'), findsOneWidget);
      // Faqat o'qish: PUT/POST yo'q.
      expect(api.calls.where((c) => !c.startsWith('GET ')), isEmpty);
      _expectWhole(tester, 'draft');
      await _close(tester);
    });

    testWidgets('joriy profil o\'qilmadi (tasdiqlanmagan) — baribir qoralama va "hali ko\'rinmaydi"', (tester) async {
      final l = await _pump(
        tester,
        const SellerPublicProfileScreen(draft: _draft),
        overrides: homeOverrides(_api(publicError: ApiError(404)), () => HomeSession(homeSessionState())),
      );
      expect(find.text('Dilshod Rahimov Akmalovich'), findsOneWidget);
      expect(find.text(l.sellerProfileV3PublicHiddenTitle), findsOneWidget);
      expect(find.text(l.commonVerified), findsNothing);
      await _close(tester);
    });

    testWidgets('openPublicProfilePreview — ildiz navigatorida; "Tahrirga qaytish" — orqaga', (tester) async {
      final l = await _pump(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => openPublicProfilePreview(context, _draft),
                child: const Text('EDIT-FORM'),
              ),
            ),
          ),
        ),
        overrides: homeOverrides(_api(), () => HomeSession(homeSessionState())),
      );
      await tester.tap(find.text('EDIT-FORM'));
      await tester.pumpAndSettle();
      expect(find.byType(SellerPublicProfileScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-preview-back')));
      await tester.pumpAndSettle();
      expect(find.byType(SellerPublicProfileScreen), findsNothing);
      expect(find.text('EDIT-FORM'), findsOneWidget);
      expect(find.text(l.sellerProfileV3PreviewBack), findsNothing);
      await _close(tester);
    });
  });

  group('hisob yozuvi: e-pochta saqlash', () {
    testWidgets('PUT /clients/me — faqat o\'zgargan maydonlar (email, ism)', (tester) async {
      final api = _api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: homeOverrides(api, () => HomeSession(homeSessionState())),
      );
      addTearDown(c.dispose);
      final sub = c.listen(sellerAccountProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(sellerAccountProvider.notifier).save(email: 'd@mail.uz');
      expect(api.bodies['PUT /clients/me'], {'email': 'd@mail.uz'});
      await c.read(sellerAccountProvider.notifier).save(name: 'Dilshod Rahimov', email: '');
      expect(api.bodies['PUT /clients/me'], {'name': 'Dilshod Rahimov', 'email': ''});
      final puts = api.count('PUT /clients/me');
      await c.read(sellerAccountProvider.notifier).save();
      expect(api.count('PUT /clients/me'), puts, reason: 'nothing changed — no request');
    });
  });

  group('layout: 320–430 pt × uz / uz_Cyrl / ru / en × text ×1 / ×1.3 / ×2', () {
    for (final width in _widths) {
      for (final lang in _langs) {
        testWidgets('forma bo\'laklari va qoralama — butun ($width pt, $lang)', (tester) async {
          for (final scale in _scales) {
            for (final dark in const [false, true]) {
              if (dark && scale == 1.3) continue;
              final where = '$width/$lang/×$scale${dark ? '/dark' : ''}';
              final d = SellerIdentityDraft(name: 'Dilshod Rahimov Akmalovich', email: '');
              await _pump(
                tester,
                _Form(draft: d, showErrors: true),
                width: width,
                lang: lang,
                scale: scale,
                dark: dark,
                height: 2600,
              );
              _expectWhole(tester, 'form $where');
              await _close(tester);
              d.dispose();
              await _pump(
                tester,
                const SellerPublicProfileScreen(draft: _draft),
                width: width,
                lang: lang,
                scale: scale,
                dark: dark,
                height: 3000,
                overrides: homeOverrides(_api(), () => HomeSession(homeSessionState())),
              );
              _expectWhole(tester, 'draft $where');
              await _close(tester);
            }
          }
        });
      }
    }
  });
}
