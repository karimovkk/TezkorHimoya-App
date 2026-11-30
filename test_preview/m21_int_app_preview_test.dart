// Backend 2026-11-21 yangilanishi, ilova integratsiyasi (m21-int-app) — iPhone 11
// Pro (375 × 812, GM telefoni) va tor ekran:
//
// - qaytarib olingan buyurtma (`marketplace.assignment_revoked`, MOBILE §8):
//   ish kartasida "Buyurtma boshqa mutaxassisga o'tdi" va javob tugmalarisiz;
//   buyurtma endi ko'rinmasa (404/403) — sababi va "Buyurtmalar";
// - advokat profili viloyati (MOBILE §4): kalit bo'lmagan eski qiymat izohi va
//   422 `region_invalid` xatosi.
//
//   flutter test test_preview/m21_int_app_preview_test.dart → build/previews/m21_*.png
//
// Tarmoq yo'q: soxta ApiClient va kontrollerlar (production'ga so'rov ketmaydi).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';

import '../test/features/seller/work/work_fakes.dart';
import 'fakes/seller_profile_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(375, 812);

String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, dynamic> _awaiting() => {
  'id': 'mo-1',
  'work_id': 'MP-20261121-0533',
  'status': 'assigned',
  'payment_status': 'paid',
  'service_title': 'Shartnoma ekspertizasi',
  'client': {'id': 'c-1', 'name': 'Nodira Yusupova'},
  'details': {
    'assignment_status': 'waiting_seller_response',
    'client_note': "Ijara shartnomasini tekshirib, xavfli bandlarni ko'rsating.",
    'acceptance_deadline_at': _in(const Duration(minutes: 18)),
  },
};

/// Kalit bo'lmagan eski viloyatli profil; saqlash — 422 `region_invalid`.
class _LegacyRegion extends OwnProfileController {
  @override
  Future<OwnLawyerProfile> build() async => OwnLawyerProfile.fromJson({
    'lawyer_name': 'Dilnoza Rahimova',
    'region': 'Moskva',
    'district': 'Yunusobod tumani',
    'languages': ['uz', 'ru'],
    'specializations': ['family-divorce'],
    'bio': "Oilaviy nizolar bo'yicha 12 yillik tajriba.",
  });

  @override
  Future<void> save(OwnLawyerInput input) async => throw ApiError.fromResponse(422, {'code': 'region_invalid'});
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final (lang, suffix) in const [('uz', ''), ('ru', '_ru'), ('uz_Cyrl', '_cyrl')]) {
    testWidgets('revoked order ($lang)', (tester) async {
      var gone = false;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders/mo-1': (_, _) => gone
            ? throw ApiError.fromResponse(404, {
                'detail': {'code': 'marketplace_order_not_found'},
              })
            : _awaiting(),
      });
      await savePreview(
        tester,
        'm21_seller_order_awaiting$suffix',
        const SellerOrderScreen(orderId: 'mo-1'),
        overrides: workOverrides(api),
        lang: lang,
        size: _phone,
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(SellerOrderScreen)));
      // Backend buyurtmani hali qaytaryapti — karta joyida, tugmalarsiz.
      container.read(answerProvider.notifier).revoke('mo-1');
      await captureCurrent(tester, 'm21_seller_order_revoked$suffix');
      // Endi ko'rinmaydi (404).
      gone = true;
      container.read(answerProvider.notifier).clearRevoke('mo-1');
      await tester.pump();
      container.read(answerProvider.notifier).revoke('mo-1');
      await captureCurrent(tester, 'm21_seller_order_revoked_gone$suffix');
    });
  }

  for (final (lang, suffix, size, scale) in const [
    ('uz', '', _phone, 1.0),
    ('ru', '_ru', _phone, 1.0),
    ('uz', '_320_x2', Size(320, 568), 2.0),
  ]) {
    testWidgets('profile region: the old value note and the 422 error ($lang $scale)', (tester) async {
      final prefs = await previewPrefs();
      await savePreview(
        tester,
        'm21_profile_region_legacy$suffix',
        const SellerProfileEditScreen(),
        overrides: [
          ...sellerProfileOverrides(prefs: prefs),
          ownProfileProvider.overrideWith(_LegacyRegion.new),
        ],
        lang: lang,
        size: size,
        textScale: scale,
      );
      final l = await AppLocalizations.delegate.load(previewLocale(lang));
      // Ro'yxat dangasa: viloyat qatori quriladi va ko'rinadigan joyga suriladi.
      await tester.scrollUntilVisible(
        find.text(l.commonErrRegionInvalid),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await captureCurrent(tester, 'm21_profile_region_legacy$suffix');
      await tester.tap(find.text(l.commonSave));
      await captureCurrent(tester, 'm21_profile_region_invalid$suffix');
    });
  }
}
