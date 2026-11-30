// Dizayn sayohati — sotuvchi (advokat) roli. Kirgan advokat va soxta
// ma'lumotlar bilan ekranlarni ochadi va `SHOT:<papka/nom>` belgisini
// chiqaradi (`tool/design_tour.sh` rasmga oladi → img-live/).
//
// Xavfsizlik: hamma ma'lumot soxta (test_preview/fakes), API_BASE/WS_BASE
// ulanib bo'lmaydigan manzilga qo'yiladi — production'ga so'rov ketmaydi.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import '../test_preview/fakes/notifications_fakes.dart';
import '../test_preview/fakes/profile_fakes.dart';
import '../test_preview/fakes/seller_cabinet_fakes.dart';
import '../test_preview/fakes/seller_work_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _shot(String name) async {
  await _wait(1100);
  // ignore: avoid_print
  print('SHOT:$name');
  await _wait(2400);
}

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('sotuvchi roli', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        ...sellerBasePreviewOverrides(),
        ...sellerCabinetPreviewOverrides(),
        ...sellerWorkPreviewOverrides(),
        ...chatPreviewOverrides(),
        ...profilePreviewOverrides(),
        ...notificationsPreviewOverrides(),
      ],
      child: const TezkorHimoyaApp(),
    ));
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    Future<void> go(String path) async {
      container.read(routerProvider).go(path);
      await _wait(700);
    }

    Future<void> screen(String path, String name, {bool scroll = false}) async {
      await go(path);
      await _shot(name);
      if (scroll) {
        final s = find.byType(Scrollable);
        if (s.evaluate().isNotEmpty) {
          await tester.drag(s.first, const Offset(0, -700));
          await _shot('${name}_davomi');
        }
      }
    }

    await _wait(2500);
    // ── Kabinet tomoni
    await screen(Routes.cabinet, '20_sotuvchi_kabinet/01_kabinet', scroll: true);
    await screen(Routes.sellerProfile, '20_sotuvchi_kabinet/02_profil', scroll: true);
    await screen(Routes.sellerProfileEdit, '20_sotuvchi_kabinet/03_profilni_tahrirlash');
    await screen(Routes.services, '20_sotuvchi_kabinet/04_xizmatlar');
    await screen(Routes.availability, '20_sotuvchi_kabinet/05_ish_vaqti');
    await screen(Routes.license, '20_sotuvchi_kabinet/06_guvohnoma');
    await screen(Routes.achievements, '20_sotuvchi_kabinet/07_yutuqlar');
    await screen(Routes.experience, '20_sotuvchi_kabinet/08_tajriba');
    await screen(Routes.onboarding, '20_sotuvchi_kabinet/09_onboarding');
    // ── Ish tomoni
    await screen(Routes.sellerRequests, '21_sotuvchi_ish/01_sorovlar', scroll: true);
    await screen(Routes.sellerOffer(sellerWorkPreviewOfferId), '21_sotuvchi_ish/02_taklif');
    await screen(Routes.sellerOrder(sellerWorkPreviewOrderId), '21_sotuvchi_ish/03_buyurtma_jarayonda', scroll: true);
    await screen(Routes.sellerOrder(sellerWorkPreviewAwaitingOrderId), '21_sotuvchi_ish/04_javob_kutilmoqda');
    await screen(Routes.sellerDocument(sellerWorkPreviewDocumentId), '21_sotuvchi_ish/05_hujjat_sorovi');
    await screen(Routes.sellerUrgent(sellerWorkPreviewUrgentId), '21_sotuvchi_ish/06_tezkor_qongiroq');
    await screen(Routes.cases, '21_sotuvchi_ish/07_ishlar');
    await screen(Routes.caseDetail(sellerWorkPreviewCaseId), '21_sotuvchi_ish/08_ish_tafsiloti');
    await screen(Routes.sellerChats, '22_sotuvchi_chatlar/01_royxat');
  });
}
