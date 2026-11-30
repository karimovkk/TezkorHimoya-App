// Dizayn sayohati — mijoz roli. Kirgan mijoz va soxta ma'lumotlar bilan
// ekranlarni ochadi va `SHOT:<papka/nom>` belgisini chiqaradi
// (`tool/design_tour.sh` rasmga oladi → img-live/).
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

import '../test_preview/fakes/ai_fakes.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import '../test_preview/fakes/documents_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';
import '../test_preview/fakes/notifications_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';
import '../test_preview/fakes/profile_fakes.dart';
import '../test_preview/fakes/urgent_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _shot(String name) async {
  await _wait(1100);
  // ignore: avoid_print
  print('SHOT:$name');
  await _wait(2400);
}

/// Kirish animatsiyasi o'tkazib yuboriladi.
class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('mijoz roli', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
          ...lawyersPreviewOverrides(),
          ...urgentPreviewOverrides(),
          ...aiPreviewOverrides(),
          ...chatPreviewOverrides(),
          ...ordersPreviewOverrides(),
          ...documentsPreviewOverrides(),
          ...profilePreviewOverrides(),
          ...notificationsPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    Future<void> go(String path) async {
      container.read(routerProvider).go(path);
      await _wait(700);
    }

    await _wait(2500);
    await go(Routes.clientHome);
    await _shot('02_mijoz/01_bosh_sahifa');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -620));
    await _shot('02_mijoz/02_bosh_sahifa_davomi');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await _shot('02_mijoz/03_bosh_sahifa_oxiri');

    // Har ekran: yo'l → rasm (ixtiyoriy ravishda pastga aylantirib, yana rasm).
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

    // ── Mutaxassislar
    await screen(Routes.lawyers, '03_mutaxassislar/01_royxat', scroll: true);
    await screen(Routes.lawyer(lawyersPreviewLawyerId), '03_mutaxassislar/02_profil', scroll: true);
    // Xizmat sahifasi (2026-11-19) — faqat ma'lumot.
    await screen(
      Routes.lawyerService(lawyersPreviewLawyerId, lawyersPreviewServiceId),
      '03_mutaxassislar/03_xizmat',
      scroll: true,
    );

    // ── Tezkor advokat
    await screen(Routes.urgent, '04_tezkor_advokat/01_katalog', scroll: true);
    await screen(Routes.urgentNew(urgentPreviewFormKind), '04_tezkor_advokat/02_sorov_formasi', scroll: true);
    await screen(Routes.urgentRequests, '04_tezkor_advokat/03_sorovlarim');
    await screen(Routes.urgentRequest(urgentPreviewRequestId), '04_tezkor_advokat/04_qongiroq', scroll: true);
    await screen(Routes.urgentRequest(urgentPreviewWaitingRequestId), '04_tezkor_advokat/05_kutilmoqda');
    await screen(Routes.urgentRequest(urgentPreviewCompletedRequestId), '04_tezkor_advokat/06_yakunlangan');

    // ── AI yordamchi
    await screen(Routes.ai, '05_ai/01_ai_bosh');
    await screen(Routes.aiChat(aiPreviewChatId), '05_ai/02_ai_suhbat');

    // ── Chatlar
    await screen(Routes.clientChats, '06_chatlar/01_royxat');
    await screen(Routes.clientChat(chatPreviewRoomId), '06_chatlar/02_suhbat');
    await screen(Routes.clientChat(chatPreviewClosedRoomId), '06_chatlar/03_yopilgan_suhbat');

    // ── Buyurtmalar
    await screen(Routes.orders, '07_buyurtmalar/01_royxat');
    await screen(Routes.order(ordersPreviewOrderId), '07_buyurtmalar/02_jarayonda', scroll: true);
    await screen(Routes.order(ordersPreviewAwaitingOrderId), '07_buyurtmalar/03_qabul_kutilmoqda');
    await screen(Routes.order(ordersPreviewDoneOrderId), '07_buyurtmalar/04_yakunlangan');

    // ── Hujjatlar
    await screen(Routes.documents, '09_hujjatlar/01_katalog', scroll: true);
    await screen(Routes.documentTemplate(documentsPreviewTemplateId), '09_hujjatlar/02_shablon', scroll: true);
    await screen(Routes.documentRequests, '09_hujjatlar/03_sorovlar');
    await screen(Routes.documentRequest(documentsPreviewRequestId), '09_hujjatlar/04_tayyor_hujjat');
    await screen(Routes.documentRequest(documentsPreviewGeneratingRequestId), '09_hujjatlar/05_tayyorlanmoqda');

    // ── Profil, sozlamalar, bildirishnomalar
    await screen(Routes.clientProfile, '10_profil/01_profil', scroll: true);
    await screen(Routes.settingsProfile, '10_profil/02_profilni_tahrirlash');
    await screen(Routes.reviews, '10_profil/06_sharhlar');
    await screen(Routes.settingsSecurity, '10_profil/07_xavfsizlik');
    await screen(Routes.settingsSessions, '10_profil/08_seanslar');
    await screen(Routes.settingsLanguage, '10_profil/09_til');
    await screen(Routes.settingsOtpChannel, '10_profil/10_kod_kanali');
    await screen(Routes.settingsNotifications, '10_profil/11_bildirishnoma_sozlamalari');
    await screen(Routes.settingsLegal, '10_profil/12_huquqiy_hujjatlar');
    await screen(Routes.notifications, '11_bildirishnomalar/01_royxat');
  });
}
