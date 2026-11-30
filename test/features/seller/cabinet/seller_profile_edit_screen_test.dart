// "Profilni tahrirlash" (w3-seller-money integratsiyasi, web `SellerProfileEditor`):
// F.I.Sh. alohida maydonlarda — saqlashda bitta `name` ("Ism Familiya Otasining
// ismi") va e-pochta `PUT /clients/me` ga (faqat o'zgargani); xatolar maydon
// ostida; "Profil N% to'ldirilgan" — kapsula o'sha maydonga suradi; "Ko'rish" —
// saqlanmagan qiymatlar bilan ommaviy profil (hech narsa saqlanmaydi); 320–430
// pt × 4 til × matn ×1/1,3/2 (×2 da qorong'i) — butun. Tarmoq yo'q.
// Viloyat (2026-11-21, MOBILE §4): faqat 14 kalit; eski qiymat — "Ko'rsatilmagan"
// va izoh, saqlashda o'zgarmay yuboriladi; 422 `region_invalid` — qator ostida.
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/form_rows.dart';

import '../../../../test_preview/fakes/seller_profile_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

class _SpyProfile extends OwnProfileController {
  _SpyProfile(
    this.saved, {
    this.bio = "Oilaviy nizolar bo'yicha 12 yillik tajriba.",
    this.region = 'tashkent',
    this.error,
  });
  final List<OwnLawyerInput> saved;
  final String bio;

  /// Ilovada tahrirlanmaydigan, lekin PUT da qaytadigan qiymat.
  final int kept = 400000;
  final String region;

  /// Berilsa — `PUT /lawyers/me` shu xato bilan tugaydi.
  final Object? error;

  @override
  Future<OwnLawyerProfile> build() async => OwnLawyerProfile.fromJson({
    'lawyer_name': 'Dilnoza Rahimova',
    'region': region,
    'district': 'Yunusobod tumani',
    'languages': ['uz', 'ru'],
    'specializations': ['family-divorce'],
    'education': 'TDYU',
    'experience_years': 12,
    'lawyer_experience_years': 3,
    ownLawyerKeptKeys.single: kept,
    'total_cases': 64,
    'wins_count': 41,
    'partial_wins_count': 14,
    'bio': bio,
    'advocate_status_verification_status': 'pending_review',
  });

  @override
  Future<void> save(OwnLawyerInput input) async {
    saved.add(input);
    final e = error;
    if (e != null) throw e;
  }
}

void _tall(WidgetTester tester, {double height = 4200}) {
  tester.view.physicalSize = Size(1200, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Ekran "orqaga" bilan yopiladigan sahifa sifatida (saqlagach chiqadi).
Widget _host() => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SellerProfileEditScreen())),
        child: const Text('OPEN-EDIT'),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('OPEN-EDIT'));
  await tester.pumpAndSettle();
}

Future<void> _tapIn(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _field(String label) =>
    find.descendant(of: find.widgetWithText(FormTextRow, label), matching: find.byType(TextField));

void main() {
  testWidgets('F.I.Sh. alohida; saqlashda bitta name va e-pochta (faqat o\'zgargani)', (tester) async {
    _tall(tester);
    final saved = <OwnLawyerInput>[];
    final api = PreviewSellerAccountApi();
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(api: api),
          ownProfileProvider.overrideWith(() => _SpyProfile(saved)),
        ],
      ),
    );
    await _open(tester);
    expect(find.text(_l.sellerProfileV3FieldName), findsNothing, reason: 'the single field is gone');
    expect(tester.widget<TextField>(_field(_l.sellerProfileV3FieldLastName)).controller!.text, 'Rahimova');
    expect(tester.widget<TextField>(_field(_l.sellerProfileV3FieldFirstName)).controller!.text, 'Dilnoza');
    expect(tester.widget<TextField>(_field(_l.profileEmail)).controller!.text, 'dilnoza.rahimova@advokat.uz');

    await tester.enterText(_field(_l.sellerProfileV3FieldLastName), 'Karimova');
    await tester.enterText(_field(_l.sellerProfileV3FieldMiddleName), 'Akmalovna');
    await tester.enterText(_field(_l.profileEmail), 'd.karimova@mail.uz');
    await tester.pump();
    expect(find.text(_l.sellerProfileV3NameShown('Dilnoza Karimova Akmalovna')), findsOneWidget);
    await _tapIn(tester, find.text(_l.commonSave));
    expect(saved, hasLength(1), reason: 'professional profile first');
    expect(api.puts, [
      {'name': 'Dilnoza Karimova Akmalovna', 'email': 'd.karimova@mail.uz'},
    ]);
    expect(find.text('OPEN-EDIT'), findsOneWidget, reason: 'closes after saving');
  });

  testWidgets('familiya bo\'sh va e-pochta noto\'g\'ri — saqlanmaydi, xatolar maydon ostida', (tester) async {
    _tall(tester);
    final saved = <OwnLawyerInput>[];
    final api = PreviewSellerAccountApi();
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(api: api),
          ownProfileProvider.overrideWith(() => _SpyProfile(saved)),
        ],
      ),
    );
    await _open(tester);
    await tester.enterText(_field(_l.sellerProfileV3FieldLastName), '');
    await tester.enterText(_field(_l.profileEmail), 'ism@mail');
    await _tapIn(tester, find.text(_l.commonSave));
    expect(saved, isEmpty);
    expect(api.puts, isEmpty);
    expect(find.text(_l.sellerProfileV3LastNameRequired), findsOneWidget);
    expect(find.text(_l.profileEmailInvalid), findsOneWidget);
  });

  testWidgets('to\'liqlik: foiz va yetishmayotganlar; kapsula — o\'sha maydonga suradi', (tester) async {
    _tall(tester, height: 900);
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(),
          ownProfileProvider.overrideWith(() => _SpyProfile([], bio: '')),
        ],
      ),
    );
    await _open(tester);
    // Rasm, guvohnoma va matn yo'q (email bor): 4 / 7.
    expect(find.text(_l.sellerProfileV3Completeness('57%')), findsOneWidget);
    for (final k in ['license', 'bio']) {
      expect(find.byKey(ValueKey('profile-missing-$k')), findsOneWidget, reason: k);
    }
    // Rasm bloki kartaning o'zi ostida — kapsula emas, nomi yoziladi (2026-11-27: ikki tugma yonma-yon emas).
    expect(find.byKey(const ValueKey('profile-missing-photo')), findsNothing);
    expect(find.text('${_l.sellerProfileV3CompletenessMissing} · ${_l.sellerProfileV3ItemPhoto}'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-missing-email')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('profile-missing-bio')));
    await tester.pumpAndSettle();
    // Kapsula o'sha maydonga suradi: "O'zim haqimda" ekranda, pastdagi "Saqlash" panelidan yuqorida.
    final bio = find.text(_l.sellerProfileV3EditBio);
    expect(tester.getRect(bio).top, greaterThan(0));
    expect(tester.getRect(bio).bottom, lessThan(900 - 80), reason: 'the bio section is on screen above the save bar');
  });

  testWidgets('viloyat: eski (kalit bo\'lmagan) qiymat "Ko\'rsatilmagan" va izoh; oynada faqat 14 kalit; '
      'saqlashda qiymat tushirib qoldirilmaydi', (tester) async {
    _tall(tester);
    final saved = <OwnLawyerInput>[];
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(),
          ownProfileProvider.overrideWith(() => _SpyProfile(saved, region: 'Moskva')),
        ],
      ),
    );
    await _open(tester);
    final row = find.widgetWithText(FormFieldRow, _l.sellerCabinetRegion);
    expect(
      find.descendant(of: row, matching: find.text('Moskva')),
      findsNothing,
      reason: 'not shown as a value',
    );
    expect(find.descendant(of: row, matching: find.text(_l.commonErrRegionInvalid)), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-missing-region')), findsOneWidget, reason: 'counted as missing');

    await _tapIn(tester, row);
    final box = tester.widget<SelectBox<String>>(find.byType(SelectBox<String>));
    expect(box.value, isNull);
    expect(box.options.map((o) => o.value), regionKeyOrder, reason: 'only the 14 keys');
    await _tapIn(tester, find.text(_l.commonDone));

    await _tapIn(tester, find.text(_l.commonSave));
    expect(saved.single.region, 'Moskva', reason: 'PUT replaces the record — nothing is dropped');
  });

  testWidgets('viloyat: 422 region_invalid — xato qator ostida, forma o\'sha qatorga suriladi', (tester) async {
    _tall(tester, height: 900);
    final saved = <OwnLawyerInput>[];
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(),
          ownProfileProvider.overrideWith(
            () => _SpyProfile(
              saved,
              error: ApiError.fromResponse(422, {
                'code': 'region_invalid',
                'allowed': ['tashkent'],
              }),
            ),
          ),
        ],
      ),
    );
    await _open(tester);
    // Ro'yxat pastida turib saqlanadi.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetRegion).hitTestable(), findsNothing, reason: 'scrolled away');

    await tester.tap(find.text(_l.commonSave));
    await tester.pumpAndSettle();
    expect(saved, hasLength(1));
    final error = find.descendant(
      of: find.widgetWithText(FormFieldRow, _l.sellerCabinetRegion),
      matching: find.text(_l.commonErrRegionInvalid),
    );
    expect(error, findsOneWidget);
    final top = tester.getRect(error).top;
    expect(top, greaterThan(0));
    expect(top, lessThan(900 * 0.75), reason: 'the region row is on screen');
    expect(find.text('OPEN-EDIT'), findsNothing, reason: 'the form stays open');
  });

  testWidgets('"Ko\'rish": saqlanmagan qiymatlar bilan ommaviy profil, hech narsa saqlanmaydi', (tester) async {
    _tall(tester);
    final saved = <OwnLawyerInput>[];
    final api = PreviewSellerAccountApi();
    await tester.pumpWidget(
      appHarness(
        _host(),
        overrides: [
          ...sellerProfileOverrides(api: api),
          ownProfileProvider.overrideWith(() => _SpyProfile(saved)),
        ],
      ),
    );
    await _open(tester);
    await tester.enterText(_field(_l.sellerProfileV3FieldMiddleName), 'Akmalovna');
    await tester.pump();
    await _tapIn(tester, find.byKey(const ValueKey('profile-preview')));
    expect(find.byType(SellerPublicProfileScreen), findsOneWidget);
    expect(find.text('Dilnoza Rahimova Akmalovna'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-preview-draft')), findsOneWidget);
    await _tapIn(tester, find.byKey(const ValueKey('profile-preview-back')));
    expect(find.byType(SellerPublicProfileScreen), findsNothing);
    expect(find.text(_l.sellerProfileV3FieldMiddleName), findsOneWidget, reason: 'back in the form');
    expect(saved, isEmpty);
    expect(api.puts, isEmpty);
  });
}
