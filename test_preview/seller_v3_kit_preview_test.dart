// Advokat v3 "A" — KIT (umumiy bo'laklar) ko'rinishi (2026-11-21):
//   flutter test test_preview/seller_v3_kit_preview_test.dart
//   → build/previews/seller_v3_kit/*.png
//
// Haqiqiy vidjetlar: pastki menyu (SellerShell — Bosh sahifa · Buyurtmalar ·
// Xizmatlarim · Profil, nishon, qulf), sarlavha (HomeTopBar — "Xabarlar"
// advokatda ham), "Bo'limlar" to'ri (ServiceGrid, kichik son), yon menyu
// (tekis ro'yxat), qulfli oyna (SellerLockSheet), Profil paneli
// (ProfilePanel). Sahifalarning o'zi (bosh sahifa kartalari, Buyurtmalar,
// Xizmatlarim) — quruvchilar ishi; bu yerda ularning o'rnida oddiy qoliplar.
// Tarmoq yo'q.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/shell/ui/seller_shell.dart';

import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

const _dir = 'seller_v3_kit';
const _small = Size(375, 812);

/// Kirgan advokat/yurist: tasdiqlangan yoki tasdiqlanmagan, javob kutayotgan
/// buyurtmalar soni bilan.
class _KitSession extends SessionController {
  _KitSession({this.role = 'advokat', this.limited = false, this.newOrders = 2});

  final String role;
  final bool limited;
  final int newOrders;

  /// Oddiy advokatning rol siyosati (production): Tezkor so'rovlar, hujjat
  /// so'rovlari, ishlar, takliflar va tashkilot yopiq; yuristda hammasi ochiq.
  static const _plainAdvocate = [
    PageIds.opportunities,
    PageIds.lawyerWorks,
    PageIds.urgentJobs,
    PageIds.lawyerDocumentRequests,
    PageIds.organization,
  ];

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-seller',
      'role': role,
      'name': role == 'yurist' ? "Sardor Yo'ldoshev" : 'Dilnoza Rahimova',
      'phone': role == 'yurist' ? '+998904127705' : '+998935551122',
      'lexgo_id': role == 'yurist' ? 'TH-200342' : 'TH-200118',
      'account_status': limited ? 'pending' : 'active',
    }),
    policy: RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({'hidden_page_ids': role == 'advokat' ? _plainAdvocate : const <String>[]}),
    ),
    seller: SellerAccess.fromJson({
      'limited_access': limited,
      'available_actions': {'accept_orders': !limited, 'secure_chat': !limited},
      'new_orders': [
        for (var i = 0; i < newOrders; i++) {'id': 'o$i', 'status': 'pending'},
      ],
    }),
  );
}

List<Override> _overrides(_KitSession Function() session) => [
  sessionProvider.overrideWith(session),
  for (final o in basePreviewOverrides().skip(1)) o,
  // Yon menyuda "Mijozlardan hujjatlar" ham ko'rinsin (ilovadagidek; ro'yxat so'ralmaydi).
  docRequestsEnabledProvider.overrideWithValue(true),
];

/// Bosh sahifa qolipi: haqiqiy sarlavha va "Bo'limlar" to'ri (kichik son bilan).
class _KitHome extends ConsumerWidget {
  const _KitHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(sessionProvider);
    final limited = s.sellerLimited;
    final advocate = s.user?.appRole == AppRole.advocate;
    final waiting = s.seller?.pendingAnswerCount ?? 0;
    String g(String n) => 'assets/images/glyphs/$n.png';
    String sv(String n) => 'assets/images/services/$n.png';
    final items = [
      if (!limited) ...[
        ServiceItem(label: l.sellerCabinetNewOrders, image: g('inbox'), count: waiting, onTap: () {}),
        ServiceItem(label: 'Faol buyurtmalar', image: sv('orders'), onTap: () {}),
      ],
      ServiceItem(label: l.sellerV3KitTabServices, image: g('store'), onTap: () {}),
      ServiceItem(label: l.sellerCabinetQuickSchedule, image: g('calendar'), onTap: () {}),
      if (advocate)
        ServiceItem(label: l.sellerCabinetQuickLicense, image: g('certificate'), onTap: () {})
      else
        ServiceItem(label: l.sellerCabinetQuickExperience, image: g('briefcase'), onTap: () {}),
      ServiceItem(label: l.commonSupport, image: g('support'), onTap: () {}),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 28 + MediaQuery.paddingOf(context).bottom),
          children: [
            HomeTopBar(verified: !limited),
            const SizedBox(height: 18),
            SectionHeader(title: "Bo'limlar", padding: const EdgeInsets.only(top: 4, bottom: 14)),
            ServiceGrid(items: items, labelLines: 2, maxLabelLines: 3, lineFitScale: 0.82, iconScale: 1.3),
          ],
        ),
      ),
    );
  }
}

/// Profil tabi qolipi: haqiqiy ko'k panel.
class _KitProfile extends ConsumerWidget {
  const _KitProfile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(sessionProvider);
    final u = s.user!;
    final advocate = u.appRole == AppRole.advocate;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          ProfilePanel(
            name: u.name,
            verified: !s.sellerLimited,
            subtitle: advocate ? 'Advokat · Toshkent shahri' : 'Yurist · Samarqand viloyati',
            phone: u.phone,
            userId: u.lexgoId,
            onCamera: () {},
            primaryLabel: l.profileEditTitle,
            onPrimary: () {},
            secondaryLabel: l.commonSupport,
            onSecondary: () {},
          ),
        ],
      ),
    );
  }
}

class _Blank extends StatelessWidget {
  const _Blank(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: const [ChatsButton(), SizedBox(width: 4)]),
  );
}

GoRouter _router({String initial = Routes.cabinet}) => GoRouter(
  initialLocation: initial,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => SellerShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.cabinet, builder: (_, _) => const _KitHome())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerRequests, builder: (_, _) => const _Blank('Buyurtmalar'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.services, builder: (_, _) => const _Blank('Xizmatlarim'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerProfile, builder: (_, _) => const _KitProfile())],
        ),
      ],
    ),
    for (final p in [Routes.sellerChats, Routes.onboarding, Routes.support, Routes.notifications])
      GoRoute(path: p, builder: (_, _) => _Blank(p)),
  ],
);

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  _KitSession Function() session, {
  String initial = Routes.cabinet,
  Size size = const Size(393, 852),
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
  bool keep = false,
}) async {
  await savePreview(
    tester,
    '$_dir/$name',
    const SizedBox(),
    router: _router(initial: initial),
    overrides: _overrides(session),
    size: size,
    dark: dark,
    lang: lang,
    textScale: textScale,
  );
  if (!keep) await _close(tester);
}

Future<void> _openMenu(WidgetTester tester) async {
  final l = AppLocalizations.of(tester.element(find.byType(HomeTopBar)));
  await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu));
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);
  tearDownAll(() {
    final probe = File('build/previews/$_dir/_probe.png');
    if (probe.existsSync()) probe.deleteSync();
  });

  testWidgets('pastki menyu va sarlavha: tasdiqlangan, qorong\'i, tasdiqlanmagan', (tester) async {
    await _shot(tester, 'home', _KitSession.new);
    await _shot(tester, 'home_dark', _KitSession.new, dark: true);
    await _shot(tester, 'home_yurist_375', () => _KitSession(role: 'yurist', newOrders: 12), size: _small);
    await _shot(tester, 'home_limited', () => _KitSession(limited: true, newOrders: 0));
    await _shot(tester, 'tab_services', _KitSession.new, initial: Routes.services);
  });

  testWidgets('qulfli oyna: Buyurtmalar va Xabarlar (tasdiqlanmagan)', (tester) async {
    await _shot(tester, 'home_limited', () => _KitSession(limited: true, newOrders: 0), keep: true);
    final l = AppLocalizations.of(tester.element(find.byType(HomeTopBar)));
    await tester.tap(find.text(l.shellRequests));
    await captureCurrent(tester, '$_dir/lock_orders', frames: 8);
    await _close(tester);

    await _shot(tester, 'home_limited', () => _KitSession(limited: true, newOrders: 0), keep: true);
    await tester.tap(find.byType(ChatsButton));
    await captureCurrent(tester, '$_dir/lock_chats', frames: 8);
    await _close(tester);
  });

  testWidgets('yon menyu: advokat, yurist (375), tasdiqlanmagan, qorong\'i', (tester) async {
    for (final (name, session, size, dark) in [
      ('side_menu', _KitSession.new, const Size(393, 852), false),
      ('side_menu_yurist_375', () => _KitSession(role: 'yurist'), _small, false),
      ('side_menu_limited', () => _KitSession(limited: true, newOrders: 0), const Size(393, 852), false),
      ('side_menu_dark', _KitSession.new, const Size(393, 852), true),
    ]) {
      await _shot(tester, '_probe', session, size: size, dark: dark, keep: true);
      await _openMenu(tester);
      await captureCurrent(tester, '$_dir/$name', frames: 6);
      await _close(tester);
    }
  });

  testWidgets('Profil paneli: advokat, yurist, qorong\'i, 320 pt ×2 (ru)', (tester) async {
    await _shot(tester, 'profile', _KitSession.new, initial: Routes.sellerProfile);
    await _shot(
      tester,
      'profile_yurist_375',
      () => _KitSession(role: 'yurist'),
      initial: Routes.sellerProfile,
      size: _small,
    );
    await _shot(tester, 'profile_dark', _KitSession.new, initial: Routes.sellerProfile, dark: true);
    await _shot(
      tester,
      'profile_320_ru_x2',
      _KitSession.new,
      initial: Routes.sellerProfile,
      size: const Size(320, 900),
      lang: 'ru',
      textScale: 2,
    );
  });
}
