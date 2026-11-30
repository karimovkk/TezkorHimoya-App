// Advokat/yurist bosh sahifasi — production (v3 "A", egasi tasdiqlagan
// prototip `build/previews/seller_v3/home_*.png` bilan solishtirish uchun):
//   flutter test test_preview/seller_home_preview_test.dart
//   → build/previews/seller_home_*.png
//
// Haqiqiy vidjetlar: pastki menyu (SellerShell), sarlavha (HomeTopBar),
// AI maydoni (AiAskField), "Bo'limlar"
// (ServiceGrid), yangi buyurtma kartasi (DecisionCard), "Jarayondagi ishlar"
// (SellerCaseCard — "Faol" bilan bitta qoida), "Natijalarim"
// (SellerStatsSection), tasdiqdan o'tish kartasi (SellerVerifyCard). Tarmoq
// yo'q: hamma so'rov soxta API'dan.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/shell/ui/seller_shell.dart';

import '../test/features/seller/home/seller_home_fixtures.dart';
import '../test/features/seller/stats/seller_stats_fixtures.dart';
import '../test/features/seller/work/work_fakes.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

const _small = Size(375, 812);

final _cabinet = homeCabinetJson(
  newOrders: [
    homeCabinetOrder(),
    homeCabinetOrder(id: 'mo-9', workId: 'MP-20261121-0534', left: const Duration(minutes: 50)),
  ],
);

/// Bosh sahifadagi ishlar va 8 haftalik tarix (yakunlangan buyurtmalar —
/// "Natijalarim" chiziqlari uchun; "Jarayondagi ishlar"ga kirmaydi). Jami 20
/// dan kam — ro'yxat bitta sahifada (sonlar qo'shimcha so'rovsiz).
final _orders = [
  homeWaitingOrder(),
  homeWorkingOrder(),
  homePaidOrder(),
  homeWorkingOrder(id: 'mo-4', workId: 'MP-20261110-0471', due: const Duration(days: 8)),
  for (final o in statsSampleOrders(DateTime.now()).skip(3)) {...o, 'status': 'completed'},
];

/// Soxta API: buyurtmalar va reyting (4,8 · 17 baho).
FakeWorkApi _api({List<Map<String, dynamic>> orders = const [], Map<String, dynamic>? progress}) => homeApi(
  orders: orders,
  progress: progress,
  extra: {
    'GET /marketplace/me/rating': (_, _) => const {'rating_status': 'rated', 'public_rating': 4.8, 'reviews_count': 17},
  },
);

/// Soxta API va sessiya; qolgan umumiy holat (darvoza, socket, hisoblagichlar
/// 2/3, ilova qulfi) — ko'rinishlardagi kabi.
List<Override> _overrides(FakeWorkApi api, HomeSession Function() session) => [
  apiClientProvider.overrideWithValue(api),
  sessionProvider.overrideWith(session),
  for (final o in basePreviewOverrides().skip(1)) o,
];

class _Blank extends StatelessWidget {
  const _Blank(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)));
}

GoRouter _router() => GoRouter(
  initialLocation: Routes.cabinet,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => SellerShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.cabinet, builder: (_, _) => const CabinetScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerRequests, builder: (_, _) => const _Blank('Buyurtmalar'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.services, builder: (_, _) => const _Blank('Xizmatlarim'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerProfile, builder: (_, _) => const _Blank('Profil'))],
        ),
      ],
    ),
  ],
);

Future<void> _shot(
  WidgetTester tester,
  String name,
  FakeWorkApi api,
  HomeSession Function() session, {
  Size size = const Size(393, 852),
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
}) async {
  await savePreview(
    tester,
    'seller_home_$name',
    const SizedBox(),
    router: _router(),
    overrides: _overrides(api, session),
    size: size,
    dark: dark,
    lang: lang,
    textScale: textScale,
  );
  // Sanoq va belgilar taymerlari to'xtaydi.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

HomeSession Function() _session({String role = 'advokat', bool limited = false, Map<String, dynamic>? cabinet}) =>
    () => HomeSession(homeSessionState(role: role, limited: limited, cabinet: cabinet, lexgoId: 'TH-200342'));

const _allDone = {'profile', 'identity', 'documents', 'services', 'pricing'};

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  // 2026-11-28, egasi: "iPhone 11 Pro kichik — hamma qismni ko'r, qisilib g'alati bo'lib qolmasin".
  testWidgets('iPhone 11 Pro (375 pt) — butun bosh sahifa', (tester) async {
    await _shot(
      tester,
      'advokat_375',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      size: const Size(375, 2500),
    );
  });

  testWidgets('tasdiqlangan advokat va yurist', (tester) async {
    await _shot(tester, 'advokat', _api(orders: _orders), _session(cabinet: _cabinet));
    await _shot(
      tester,
      'advokat_full',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      size: const Size(393, 2500),
    );
    await _shot(
      tester,
      'advokat_375',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      size: _small,
    );
    await _shot(tester, 'advokat_dark', _api(orders: _orders), _session(cabinet: _cabinet), dark: true);
    await _shot(
      tester,
      'advokat_dark_full',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      dark: true,
      size: const Size(393, 2500),
    );
    final yurist = homeCabinetJson(role: 'yurist', newOrders: _cabinet['new_orders'] as List<Map<String, dynamic>>);
    await _shot(tester, 'yurist', _api(orders: _orders), _session(role: 'yurist', cabinet: yurist));
    await _shot(
      tester,
      'yurist_full',
      _api(orders: _orders),
      _session(role: 'yurist', cabinet: yurist),
      size: const Size(393, 2700),
    );
  });

  // 2026-11-23: bitta eslatma (qoidalar → guvohnoma), AI maydoni ostida.
  testWidgets('eslatma: qoidalar va guvohnoma', (tester) async {
    FakeWorkApi api(Map<String, WorkRoute> extra) => homeApi(orders: _orders, extra: extra);
    final rules = <String, WorkRoute>{
      'GET /marketplace/service-rules': (_, _) => {
        'items': [
          for (final id in ['r1', 'r2'])
            {'id': id, 'title': 'Qoida', 'effective_at': '2026-11-10T00:00:00Z', 'accepted': false},
        ],
      },
    };
    final license = <String, WorkRoute>{
      'GET /marketplace/me/advocate-practice': (_, _) => const {'verification_status': 'changes_requested'},
    };
    await _shot(tester, 'notice_rules', api(rules), _session(cabinet: _cabinet));
    await _shot(tester, 'notice_license', api(license), _session(cabinet: _cabinet));
    await _shot(tester, 'notice_rules_dark', api(rules), _session(cabinet: _cabinet), dark: true);
    await _shot(
      tester,
      'notice_license_320_ru_x2',
      api(license),
      _session(cabinet: _cabinet),
      size: const Size(320, 1400),
      lang: 'ru',
      textScale: 2,
    );
  });

  // 2026-11-23 (egasi: "Bo'limlar"da yaxshiroq, tushunarliroq, muhimroq bo'limlar):
  // advokat tashkiloti egasi (ishlar va Tashkilot oldinda), kirill va inglizcha.
  testWidgets('Bo\'limlar: tashkilot egasi, kirill, inglizcha (yurist)', (tester) async {
    await _shot(
      tester,
      'sections_org_owner',
      _api(orders: _orders),
      () => HomeSession(
        homeSessionState(
          role: 'advokat_tashkiloti',
          cabinet: homeCabinetJson(),
          hidden: const [],
          lexgoId: 'TH-200118',
        ),
      ),
    );
    await _shot(
      tester,
      'sections_uz_cyrl',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      lang: 'uz_Cyrl',
    );
    final yurist = homeCabinetJson(role: 'yurist');
    await _shot(
      tester,
      'sections_en_yurist',
      _api(),
      _session(role: 'yurist', cabinet: yurist),
      lang: 'en',
    );
    await _shot(
      tester,
      'sections_ru_yurist_x13',
      _api(),
      _session(role: 'yurist', cabinet: yurist),
      lang: 'ru',
      textScale: 1.3,
      size: const Size(393, 1100),
    );
  });

  testWidgets('yangi advokat (ish yo\'q) va 5 daqiqadan kam qolgan buyurtma', (tester) async {
    await _shot(tester, 'empty', homeApi(), _session(cabinet: homeCabinetJson()));
    await _shot(tester, 'empty_full', homeApi(), _session(cabinet: homeCabinetJson()), size: const Size(393, 1700));
    final late = homeCabinetJson(newOrders: [homeCabinetOrder(left: const Duration(minutes: 4, seconds: 12))]);
    await _shot(
      tester,
      'late',
      homeApi(
        orders: [
          homeWaitingOrder(left: const Duration(minutes: 4, seconds: 12)),
          homeWorkingOrder(),
        ],
      ),
      _session(cabinet: late),
    );
  });

  testWidgets('yangi buyurtma kartasi — 5 daqiqadan kam (qizil)', (tester) async {
    final item = (
      api: homeApi(orders: [homeWaitingOrder(left: const Duration(minutes: 4, seconds: 12))]),
      cabinet: homeCabinetJson(newOrders: [homeCabinetOrder(left: const Duration(minutes: 4, seconds: 12))]),
    );
    await savePreview(
      tester,
      'seller_home_card_late',
      const _CardOnly(),
      overrides: _overrides(item.api, _session(cabinet: item.cabinet)),
      size: const Size(393, 440),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('tasdiqlanmagan: a) qadamlar, b) yuborish, c) tekshiruvda, d) tuzatish (uz / ru)', (tester) async {
    await _shot(tester, 'limited_a_steps', homeApi(), _session(limited: true), size: const Size(393, 1400));
    await _shot(
      tester,
      'limited_a_yurist_375',
      homeApi(progress: homeProgressJson(done: {'profile', 'services'})),
      _session(role: 'yurist', limited: true),
      size: const Size(375, 1150),
    );
    await _shot(
      tester,
      'limited_b_ready',
      homeApi(progress: homeProgressJson(done: _allDone)),
      _session(limited: true),
      size: const Size(393, 1400),
    );
    await _shot(
      tester,
      'limited_c_submitted',
      homeApi(
        progress: homeProgressJson(done: _allDone, status: 'submitted'),
      ),
      _session(limited: true),
      size: const Size(393, 1350),
    );
    final changes = homeCabinetJson(
      limited: true,
      limitedReason: "Diplom nusxasi o'qilmaydi — aniqroq nusxasini qayta yuklang",
      verification: const {'status': 'changes_requested'},
    );
    await _shot(
      tester,
      'limited_d_changes',
      homeApi(progress: homeProgressJson(done: {'profile', 'identity', 'services', 'pricing'})),
      _session(limited: true, cabinet: changes),
      size: const Size(393, 1500),
    );
    await _shot(
      tester,
      'limited_d_changes_ru',
      homeApi(progress: homeProgressJson(done: {'profile', 'identity', 'services', 'pricing'})),
      _session(limited: true, cabinet: changes),
      size: const Size(393, 1500),
      lang: 'ru',
    );
  });

  testWidgets('tor ekran: 320 pt, ruscha, matn ×1,3 va ×2', (tester) async {
    await _shot(
      tester,
      '320_ru_x13',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      size: const Size(320, 2900),
      lang: 'ru',
      textScale: 1.3,
    );
    await _shot(
      tester,
      '320_uz_x2',
      _api(orders: _orders),
      _session(cabinet: _cabinet),
      size: const Size(320, 4700),
      textScale: 2,
    );
  });
}

/// Faqat yangi buyurtma kartasi (prototipdagi `card_new_order_late.png` kabi).
class _CardOnly extends StatelessWidget {
  const _CardOnly();

  @override
  Widget build(BuildContext context) => const Scaffold(body: SafeArea(child: _FirstCard()));
}

class _FirstCard extends ConsumerWidget {
  const _FirstCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(answerQueueProvider(AnswerQueueScope.home)).headline;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [if (item != null) DecisionCard(item: item)],
    );
  }
}
