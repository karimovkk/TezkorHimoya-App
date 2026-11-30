import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/side_menu.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Yon menyu (2026-11-21, advokat v3 "A" — prototip `side_menu*.png`):
/// advokat/yurist — guruhsiz tekis ro'yxat, rol siyosati, tasdiqlanmagan hisob,
/// chiqish oynasi; mijoz menyusi o'zgarmagan.
class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;
  int signOuts = 0;

  @override
  SessionState build() => initial;

  @override
  Future<void> signOut({bool expired = false}) async => signOuts++;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// Backend "Mijozlardan hujjatlar" ro'yxatini bermayapti (GET 403/404/405).
class _UnavailableOutgoing extends OutgoingDocRequests {
  @override
  Future<DocRequestList> build() async => const DocRequestList.unavailable();
}

SessionState _seller(
  String role, {
  List<String> hidden = const [],
  bool limited = false,
  PolicyStatus policy = PolicyStatus.ready,
  bool calls = true,
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': 'u1',
    'role': role,
    'name': 'Jamshid Usmonov',
    'lexgo_id': 'TH-200342',
    'account_status': limited ? 'pending' : 'active',
  }),
  policy: RolePolicyState(policy, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: SellerAccess.fromJson({
    'limited_access': limited,
    'available_actions': {'accept_orders': !limited, 'secure_chat': !limited, 'calls': calls && !limited},
  }),
);

final _client = SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson(const {'id': 'c1', 'role': 'client', 'name': 'Aziz Karimov', 'lexgo_id': 'TH-100245'}),
);

/// Advokat ([PageIds]) — oddiy profil: hamma rolga bog'liq bo'limlar yopiq.
const _plainAdvocate = [
  PageIds.opportunities,
  PageIds.lawyerWorks,
  PageIds.urgentJobs,
  PageIds.lawyerDocumentRequests,
  PageIds.organization,
];

/// Haqiqiy GoRouter: bosh sahifada menyuni ochuvchi tugma, qolgan yo'llar —
/// o'z manzilini ko'rsatuvchi sahifa (menyudagi `go`/`push` tekshiriladi).
Future<(_Session, GoRouter)> _pump(
  WidgetTester tester,
  SessionState state, {
  // Baland: dangasa ro'yxatning hamma bo'limi quriladi.
  Size size = const Size(393, 1600),
  double text = 1,
  Locale locale = const Locale('uz'),
  bool dark = false,
  List<Override> overrides = const [],
  // Menyu ochilishidan oldin (masalan, buyurtma sahifasi o'qigan ro'yxat).
  void Function(ProviderContainer c)? before,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final session = _Session(state);
  Widget page(GoRouterState s) => Scaffold(body: Center(child: Text('at ${s.uri}')));
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: Builder(
              builder: (context) =>
                  TextButton(onPressed: () => showSideMenu(context, verified: true), child: const Text('menu')),
            ),
          ),
        ),
      ),
      for (final p in [
        Routes.sellerRequests,
        Routes.sellerUrgentList,
        Routes.sellerDocumentsList,
        Routes.cases,
        Routes.services,
        Routes.availability,
        Routes.license,
        Routes.experience,
        Routes.achievements,
        Routes.sellerProfileEdit,
        Routes.onboarding,
        Routes.settingsProfile,
        Routes.settingsLanguage,
        Routes.settingsNotifications,
        Routes.support,
        Routes.settingsLegal,
        Routes.sellerDocRequests,
        Routes.recordings,
        Routes.scans,
        Routes.sellerAi,
        Routes.sellerResults,
        // 2026-11-23: ish joyi bo'limlari va "Xato va takliflar".
        Routes.sellerClients,
        Routes.sellerTasks,
        Routes.sellerCalendar,
        Routes.meetings,
        Routes.sellerFiles,
        Routes.sellerTemplates,
        Routes.organizations,
        Routes.supportNew,
        // 2026-11-24: «Sozlamalar».
        Routes.settings,
      ])
        GoRoute(path: p, builder: (_, s) => page(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      // Har chaqiruvda yangi konteyner (bir testda ikkinchi sessiya ham).
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(() => session), badgesProvider.overrideWith(_Badges.new), ...overrides],
      child: MaterialApp.router(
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  before?.call(ProviderScope.containerOf(tester.element(find.text('menu'))));
  await tester.tap(find.text('menu'));
  await tester.pumpAndSettle();
  return (session, router);
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  List<String> visibleTitles(WidgetTester tester) => [
    for (final t in tester.widgetList<Text>(find.descendant(of: find.byType(ListView), matching: find.byType(Text))))
      t.data ?? '',
  ];

  Finder headers() => find.byWidgetPredicate((w) => w is Semantics && (w.properties.header ?? false));

  /// Guruhlar orasidagi ajratgichlar (sarlavhasiz guruhlash, 2026-11-23).
  Finder gaps() => find.byWidgetPredicate((w) => w.runtimeType.toString() == '_GroupGap');

  // 2026-11-23 (web bilan tenglik): ish joyi bo'limlari qo'shildi — to'rt guruh
  // (Ish · Hujjatlar va vositalar · Kabinet · Yordam), sarlavhasiz, orasida
  // tasma; sozlamalar (shaxsiy ma'lumotlar, til, xabarnomalar) — Profil tabida.
  testWidgets('plain advokat: work, documents and tools, cabinet, help — grouped, no headers, no settings rows', (
    tester,
  ) async {
    await _pump(tester, _seller('advokat', hidden: _plainAdvocate));
    expect(visibleTitles(tester), [
      l.sellerClientsTitle,
      l.tasksTitle,
      l.calendarTitle,
      l.meetingsTitle,
      l.workspaceTitle,
      l.recordingsMenu,
      l.scannerMenu,
      l.sellerCabinetQuickSchedule,
      l.sellerCabinetQuickLicense,
      l.sellerStatsTitle,
      // 2026-11-24: «Sozlamalar» — "Yordam"dan oldin.
      l.settingsHubTitle,
      l.commonSupport,
      l.supportFbTitle,
    ]);
    // Pastki menyudagilar menyuda takrorlanmaydi (2026-11-23, egasi).
    for (final tab in [l.shellRequests, l.lawyerAiTitle, l.sellerV3KitTabServices]) {
      expect(find.text(tab), findsNothing, reason: tab);
    }
    expect(l.sellerV3KitTabServices, 'Xizmatlarim');
    expect(l.sellerCabinetQuickSchedule, 'Ish vaqti');
    // Guruh sarlavhalari yo'q — guruhlar orasida faqat ajratgich (3 ta).
    expect(headers(), findsNothing);
    expect(gaps(), findsNWidgets(3));
    expect(find.text(l.sellerCabinetQuickAchievements), findsNothing);
    expect(find.text(l.sellerCabinetQuickExperience), findsNothing);
    // Advokatda shablonlar yo'q, tashkilot — siyosat yopgan; sozlamalar — Profil tabida.
    for (final gone in [
      l.lawyerTemplatesTitle,
      l.organizationTitle,
      l.profileMenuPersonal,
      l.profileMenuLanguage,
      l.profileMenuNotifications,
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('yurist: urgent, document requests and cases (policy open), templates; experience, not the licence', (
    tester,
  ) async {
    await _pump(tester, _seller('yurist'));
    expect(visibleTitles(tester), [
      l.sellerKitMenuUrgent,
      l.sellerKitMenuDocuments,
      l.sellerWorkMyCases,
      l.sellerClientsTitle,
      l.tasksTitle,
      l.calendarTitle,
      l.meetingsTitle,
      l.workspaceTitle,
      l.lawyerTemplatesTitle,
      l.recordingsMenu,
      l.scannerMenu,
      l.sellerCabinetQuickSchedule,
      l.sellerCabinetQuickExperience,
      l.sellerStatsTitle,
      l.settingsHubTitle,
      l.commonSupport,
      l.supportFbTitle,
    ]);
    expect(find.text(l.sellerCabinetQuickLicense), findsNothing, reason: 'no licence page for a yurist');
    expect(find.text(l.sellerCabinetQuickAchievements), findsNothing);
    expect(find.text(l.organizationTitle), findsNothing, reason: 'no organization page for a yurist');
    expect(headers(), findsNothing);
    expect(gaps(), findsNWidgets(3));
  });

  testWidgets('advokat_tashkiloti: hidden pages come only from the backend (nothing assumed)', (tester) async {
    await _pump(tester, _seller('advokat_tashkiloti', hidden: const [PageIds.organization]));
    final titles = visibleTitles(tester);
    expect(titles, containsAll([l.sellerWorkMyCases, l.sellerKitMenuUrgent, l.sellerKitMenuDocuments]));
    expect(titles, contains(l.sellerCabinetQuickLicense));
    expect(titles, isNot(contains(l.organizationTitle)));
  });

  testWidgets('organization owner: "Tashkilot" after meetings; meetings hidden without the calls right', (
    tester,
  ) async {
    var (_, router) = await _pump(tester, _seller('advokat_tashkiloti'));
    var titles = visibleTitles(tester);
    expect(titles.indexOf(l.organizationTitle), titles.indexOf(l.meetingsTitle) + 1);
    final row = find.ancestor(of: find.text(l.organizationTitle), matching: find.byType(InkWell)).first;
    final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
    expect((icon.icon!.codePoint, icon.icon!.fontFamily), (AppIcons.organizationFill.codePoint, 'PhosphorFill'));
    await tester.tap(find.text(l.organizationTitle));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.organizations);
    expect(router.canPop(), isTrue);

    (_, router) = await _pump(tester, _seller('yurist', calls: false));
    titles = visibleTitles(tester);
    expect(titles, isNot(contains(l.meetingsTitle)), reason: 'available_actions.calls = false');
    expect(titles.indexOf(l.workspaceTitle), titles.indexOf(l.calendarTitle) + 1);
  });

  testWidgets('workspace rows: white filled icons, each pushes its own page above the current one', (tester) async {
    final on = AppTheme.light().colorScheme.onPrimary;
    for (final (title, route, code) in [
      (l.sellerClientsTitle, Routes.sellerClients, AppIcons.groupFill.codePoint),
      (l.tasksTitle, Routes.sellerTasks, AppIcons.tasksFill.codePoint),
      (l.calendarTitle, Routes.sellerCalendar, AppIcons.calendarFill.codePoint),
      (l.meetingsTitle, Routes.meetings, AppIcons.videoFill.codePoint),
      (l.workspaceTitle, Routes.sellerFiles, AppIcons.folderFill.codePoint),
      (l.lawyerTemplatesTitle, Routes.sellerTemplates, AppIcons.copyFill.codePoint),
      (l.supportFbTitle, Routes.supportNew, AppIcons.lightbulbFill.codePoint),
    ]) {
      final (_, router) = await _pump(tester, _seller('yurist'));
      final row = find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48), reason: title);
      final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
      expect((icon.icon!.codePoint, icon.icon!.fontFamily, icon.color), (code, 'PhosphorFill', on), reason: title);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, route, reason: title);
      expect(router.canPop(), isTrue, reason: '$title: its own page above the current one');
      if (route == Routes.supportNew) expect(router.state.uri.queryParameters['kind'], 'feedback');
    }
  });

  // Uzun menyu (yurist, past ekran): ro'yxat "Chiqish" paneli ostiga kirsa —
  // chegarada chiziq va so'nish; oxiriga surilganda — yo'q (2026-11-23 tekshiruvi).
  testWidgets('a long menu on a short screen: an edge line above "Sign out" until the end is reached', (tester) async {
    await _pump(tester, _seller('yurist'), size: const Size(393, 700));
    final more = find.byKey(const ValueKey('side-menu-more-below'));
    expect(more, findsOneWidget);
    await tester.drag(find.text(l.sellerKitMenuUrgent), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(more, findsNothing);
    await tester.drag(find.text(l.supportFbTitle), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(more, findsOneWidget);
  });

  testWidgets('a short menu that fits: no edge line', (tester) async {
    await _pump(tester, _seller('yurist'));
    expect(find.byKey(const ValueKey('side-menu-more-below')), findsNothing);
  });

  testWidgets('one hidden page drops only its own row', (tester) async {
    await _pump(tester, _seller('yurist', hidden: const [PageIds.urgentJobs]));
    final titles = visibleTitles(tester);
    expect(titles, isNot(contains(l.sellerKitMenuUrgent)));
    expect(titles, containsAll([l.sellerKitMenuDocuments, l.sellerWorkMyCases]));
  });

  testWidgets('policy still loading: role-sensitive sections wait; the rest are there', (tester) async {
    await _pump(tester, _seller('yurist', policy: PolicyStatus.loading));
    final titles = visibleTitles(tester);
    expect(titles.first, l.sellerClientsTitle);
    for (final hidden in [l.sellerWorkMyCases, l.sellerKitMenuUrgent, l.sellerKitMenuDocuments]) {
      expect(titles, isNot(contains(hidden)));
    }
  });

  testWidgets('limited seller: "Get verified" first; no work sections (my services — in the tab bar)', (tester) async {
    await _pump(tester, _seller('advokat', limited: true));
    expect(visibleTitles(tester), [
      l.sellerKitMenuVerify,
      l.recordingsMenu,
      l.scannerMenu,
      l.sellerCabinetQuickSchedule,
      l.sellerCabinetQuickLicense,
      l.settingsHubTitle,
      l.commonSupport,
      l.supportFbTitle,
    ]);
    expect(gaps(), findsNWidgets(3));
    // Ish joyi bo'limlari tasdiqlanmagan hisobga yopiq (web PENDING_ALLOWED).
    for (final closed in [l.sellerClientsTitle, l.tasksTitle, l.calendarTitle, l.meetingsTitle, l.workspaceTitle]) {
      expect(find.text(closed), findsNothing, reason: closed);
    }
    expect(find.descendant(of: find.byType(ListView), matching: find.byIcon(AppIcons.sealCheckFill)), findsOneWidget);

    await _pump(tester, _seller('yurist', limited: true));
    final titles = visibleTitles(tester);
    expect(titles.first, l.sellerKitMenuVerify);
    expect(titles, isNot(contains(l.shellRequests)));
    expect(titles, isNot(contains(l.sellerV3KitTabServices)));
    expect(titles, contains(l.sellerCabinetQuickExperience));
  });

  testWidgets('rows: white filled icons (as in the client menu), every row at least 48 pt tall', (tester) async {
    await _pump(tester, _seller('yurist'));
    final on = AppTheme.light().colorScheme.onPrimary;
    for (final (code, title) in [
      (AppIcons.lightningFill.codePoint, l.sellerKitMenuUrgent),
      (AppIcons.documentFill.codePoint, l.sellerKitMenuDocuments),
      // 2026-11-23: papka — "Fayllar"niki, ishlar — bolg'a; "Kalendar" — kalendar, ish vaqti — soat.
      (AppIcons.gavelFill.codePoint, l.sellerWorkMyCases),
      (AppIcons.clockFill.codePoint, l.sellerCabinetQuickSchedule),
      (AppIcons.workActive.codePoint, l.sellerCabinetQuickExperience),
      (AppIcons.supportFill.codePoint, l.commonSupport),
    ]) {
      final row = find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48), reason: title);
      final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
      expect(icon.icon!.codePoint, code, reason: title);
      expect(icon.icon!.fontFamily, 'PhosphorFill', reason: '$title — filled, like the client menu');
      expect(icon.color, on, reason: title);
    }
  });

  // 2026-11-23: pastki menyudagi tablar (Buyurtmalar, AI, Xizmatlarim) menyuda yo'q — har qator o'z sahifasini ochadi.
  testWidgets('no tab rows (they live in the tab bar); every row pushes its own page', (tester) async {
    var (_, router) = await _pump(tester, _seller('yurist'));
    for (final tab in [l.shellRequests, l.lawyerAiTitle, l.sellerV3KitTabServices]) {
      expect(find.text(tab), findsNothing, reason: tab);
    }
    await tester.tap(find.text(l.sellerKitMenuUrgent));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.sellerUrgentList);
    expect(router.canPop(), isTrue, reason: 'its own page above the current one');

    (_, router) = await _pump(tester, _seller('yurist'));
    await tester.tap(find.text(l.sellerKitMenuDocuments));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.sellerDocumentsList);
    expect(router.canPop(), isTrue);

    (_, router) = await _pump(tester, _seller('advokat', limited: true));
    await tester.tap(find.text(l.sellerKitMenuVerify));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.onboarding);
    expect(router.canPop(), isTrue);
  });

  testWidgets('seller sign-out: an app action sheet (red), not a Material dialog', (tester) async {
    final (session, _) = await _pump(tester, _seller('yurist'));
    await tester.tap(find.text(l.profileSignOut));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final sheet = find.byType(ActionSheet);
    expect(sheet, findsOneWidget);
    expect(tester.widget<ActionSheet>(sheet).danger, isTrue);
    expect(find.text(l.profileSignOutTitle), findsOneWidget);

    await tester.tap(find.text(l.commonBack));
    await tester.pumpAndSettle();
    expect(session.signOuts, 0);

    await tester.tap(find.text(l.profileSignOut));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(ActionSheet), matching: find.text(l.profileSignOut)));
    await tester.pumpAndSettle();
    expect(session.signOuts, 1);
    expect(find.byType(ActionSheet), findsNothing);
  });

  testWidgets('client menu: flat list, no group headers; "Meeting recordings" after "My legal documents"', (
    tester,
  ) async {
    await _pump(tester, _client);
    expect(visibleTitles(tester), [
      l.urgentTitle,
      l.profileMenuOrders,
      l.commonMenuDocuments,
      l.profileMenuDocumentRequests,
      l.recordingsMenu,
      l.scannerMenu,
      // 2026-11-24: shaxsiy ma'lumotlar, til, xabarnomalar va huquqiy hujjatlar — «Sozlamalar» sahifasida.
      l.settingsHubTitle,
      l.commonSupport,
      // 2026-11-23: "Xato va takliflar" — yordamdan keyin (ikkala rolda).
      l.supportFbTitle,
    ]);
    // Bir bo'lim ikki joyda takrorlanmaydi: bu qatorlar «Sozlamalar» ichida.
    for (final moved in [
      l.profileMenuPersonal,
      l.profileMenuLanguage,
      l.profileMenuNotifications,
      l.profileMenuLegal,
    ]) {
      expect(find.text(moved), findsNothing, reason: moved);
    }
    expect(headers(), findsNothing);
    expect(gaps(), findsNothing, reason: 'the client menu is not grouped');
    // 2026-11-23: mijozda ham pastki oyna (confirmDialog — ActionSheet; Material dialog yo'q).
    await tester.tap(find.text(l.profileSignOut));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final sheet = find.byType(ActionSheet);
    expect(sheet, findsOneWidget);
    expect(tester.widget<ActionSheet>(sheet).danger, isTrue);
    expect(find.text(l.profileSignOutTitle), findsOneWidget);
    await tester.tap(find.text(l.commonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
  });

  // 2026-11-21 (INT-1): "Mijozlardan hujjatlar" — imkoniyat yoqilgan va backend
  // "ishlamayapti" demagan bo'lsa; 2026-11-23 dan "Hujjatlar va vositalar"
  // guruhida — Fayllar (yuristda Shablonlar)dan keyin, yozuvlardan oldin.
  testWidgets('doc requests from clients: after Files/Templates; pushed; hidden when limited or unavailable', (
    tester,
  ) async {
    final on = [docRequestsEnabledProvider.overrideWithValue(true)];
    var (_, router) = await _pump(tester, _seller('yurist'), overrides: on);
    final titles = visibleTitles(tester);
    expect(titles.indexOf(l.docRequestsSellerMenu), titles.indexOf(l.lawyerTemplatesTitle) + 1);
    expect(titles.indexOf(l.recordingsMenu), titles.indexOf(l.docRequestsSellerMenu) + 1);
    final row = find.ancestor(of: find.text(l.docRequestsSellerMenu), matching: find.byType(InkWell)).first;
    final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
    expect((icon.icon!.codePoint, icon.icon!.fontFamily), (AppIcons.documentAddFill.codePoint, 'PhosphorFill'));
    await tester.tap(find.text(l.docRequestsSellerMenu));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.sellerDocRequests);
    expect(router.canPop(), isTrue, reason: 'its own page above the current one');

    // Oddiy advokat (shablonlarsiz) — Fayllardan keyin.
    await _pump(tester, _seller('advokat', hidden: _plainAdvocate), overrides: on);
    final plain = visibleTitles(tester);
    expect(plain.sublist(plain.indexOf(l.workspaceTitle), plain.indexOf(l.workspaceTitle) + 3), [
      l.workspaceTitle,
      l.docRequestsSellerMenu,
      l.recordingsMenu,
    ]);

    // Tasdiqlanmagan hisob mijozdan hujjat so'ramaydi (router yopadi).
    await _pump(tester, _seller('advokat', limited: true), overrides: on);
    expect(visibleTitles(tester), isNot(contains(l.docRequestsSellerMenu)));
    expect(visibleTitles(tester), contains(l.recordingsMenu));

    // Backend ro'yxatni bermayapti (o'qilgan, 403/404/405) — qator yo'q.
    await _pump(
      tester,
      _seller('yurist'),
      overrides: [...on, outgoingDocRequestsProvider.overrideWith(_UnavailableOutgoing.new)],
      before: (c) => c.listen(outgoingDocRequestsProvider, (_, _) {}),
    );
    await tester.pumpAndSettle();
    expect(visibleTitles(tester), isNot(contains(l.docRequestsSellerMenu)));
    expect(visibleTitles(tester), contains(l.recordingsMenu));

    // Widget testlarida imkoniyat o'chiq — qator yo'q (boshqa testlar o'zgarmaydi).
    (_, router) = await _pump(tester, _seller('yurist'));
    expect(visibleTitles(tester), isNot(contains(l.docRequestsSellerMenu)));
  });

  // «Natijalarim» — Kabinet guruhining oxirida, faqat tasdiqlangan hisobda. TH AI 2026-11-23 dan pastki menyuda — bu yerda yo'q.
  testWidgets('"Natijalarim": the last cabinet row, pushed; hidden when limited; TH AI lives in the tab bar', (
    tester,
  ) async {
    var (_, router) = await _pump(tester, _seller('yurist'));
    var titles = visibleTitles(tester);
    expect(titles, isNot(contains(l.lawyerAiTitle)));
    expect(titles.indexOf(l.sellerStatsTitle), titles.indexOf(l.sellerCabinetQuickExperience) + 1);
    final on = AppTheme.light().colorScheme.onPrimary;
    final row = find.ancestor(of: find.text(l.sellerStatsTitle), matching: find.byType(InkWell)).first;
    expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
    expect((icon.icon!.codePoint, icon.color), (AppIcons.chartBarFill.codePoint, on));
    await tester.tap(find.text(l.sellerStatsTitle));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.sellerResults);
    expect(router.canPop(), isTrue, reason: 'its own page above the current one');

    // Tasdiqlanmagan hisob: yo'q.
    (_, router) = await _pump(tester, _seller('advokat', limited: true));
    titles = visibleTitles(tester);
    expect(titles, isNot(contains(l.sellerStatsTitle)));
  });

  testWidgets('meeting recordings: a white filled waveform row in every menu, pushed above the current page', (
    tester,
  ) async {
    final on = AppTheme.light().colorScheme.onPrimary;
    for (final state in [_seller('yurist'), _seller('advokat', limited: true), _client]) {
      final (_, router) = await _pump(tester, state);
      final row = find.ancestor(of: find.text(l.recordingsMenu), matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
      expect(icon.icon!.codePoint, AppIcons.waveformFill.codePoint);
      expect(icon.icon!.fontFamily, 'PhosphorFill');
      expect(icon.color, on);
      await tester.tap(find.text(l.recordingsMenu));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.recordings);
      expect(router.canPop(), isTrue);
    }
  });

  // 2026-11-21: "Skanerlarim" — yozuvlardan keyin, hamma menyuda (tasdiqlanmagan hisobda ham).
  testWidgets('"My scans": a white filled scan row right after recordings in every menu, pushed', (tester) async {
    final on = AppTheme.light().colorScheme.onPrimary;
    for (final state in [_seller('yurist'), _seller('advokat', limited: true), _client]) {
      final (_, router) = await _pump(tester, state);
      final titles = visibleTitles(tester);
      expect(titles.indexOf(l.scannerMenu), titles.indexOf(l.recordingsMenu) + 1);
      final row = find.ancestor(of: find.text(l.scannerMenu), matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      final icon = tester.widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)));
      expect(
        (icon.icon!.codePoint, icon.icon!.fontFamily, icon.color),
        (AppIcons.scanFill.codePoint, 'PhosphorFill', on),
      );
      await tester.tap(find.text(l.scannerMenu));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.scans);
      expect(router.canPop(), isTrue);
    }
  });

  // 2026-11-24 (egasi: "burger menu ichida hammasi bor, lekin «Sozlamalar» degan qismi — o'sha qismini ham qil"):
  // ikkala rolda (tasdiqlanmagan advokatda ham) "Yordam"dan oldin, oq to'ldirilgan tishli g'ildirak, `/settings`.
  testWidgets('"Settings": a white filled gear row right before "Support" in every menu, pushed', (tester) async {
    final on = AppTheme.light().colorScheme.onPrimary;
    for (final state in [
      _client,
      _seller('yurist'),
      _seller('advokat', hidden: _plainAdvocate),
      _seller('advokat', limited: true),
    ]) {
      final (_, router) = await _pump(tester, state);
      final titles = visibleTitles(tester);
      expect(titles.indexOf(l.settingsHubTitle), titles.indexOf(l.commonSupport) - 1);
      final row = find.ancestor(of: find.text(l.settingsHubTitle), matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      final gear = tester.widget<Image>(find.descendant(of: row, matching: find.byType(Image)));
      expect((gear.image as AssetImage).assetName, 'assets/images/glyphs/settings.png');
      expect(gear.color, on, reason: 'white, like the filled icons of the other rows');
      expect(gear.colorBlendMode, BlendMode.srcIn);
      await tester.tap(find.text(l.settingsHubTitle));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.settings);
      expect(router.canPop(), isTrue, reason: 'its own page above the current one');
    }
  });

  group('real fonts', () {
    setUpAll(loadPreviewFonts);

    for (final (lang, width, text, dark) in [
      ('uz', 320.0, 1.0, false),
      ('uz', 320.0, 2.0, false),
      ('uz_Cyrl', 320.0, 2.0, false),
      ('ru', 320.0, 1.3, false),
      ('ru', 320.0, 2.0, true),
      ('en', 375.0, 2.0, false),
      ('en', 430.0, 1.3, false),
    ]) {
      testWidgets('$lang ${width.toInt()} pt ×$text${dark ? ' dark' : ''}: names wrap whole, nothing is cut', (
        tester,
      ) async {
        await _pump(
          tester,
          _seller('yurist'),
          size: Size(width, 900),
          text: text,
          locale: previewLocale(lang),
          dark: dark,
        );
        expect(tester.takeException(), isNull);
        final list = find.byType(ListView);
        for (final e in find.descendant(of: list, matching: find.byType(RichText)).evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          if (!p.attached || !p.hasSize) continue;
          final s = p.text.toPlainText();
          expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
          expect(
            p.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(p.size.width + 0.5),
            reason: '"$s" splits a word',
          );
        }
      });
    }

    // 2026-11-24: mijoz qatorlari ham "…" siz (avval 2 qatorda kesilardi).
    for (final (lang, width, text) in [
      ('uz', 320.0, 2.0),
      ('uz_Cyrl', 320.0, 2.0),
      ('ru', 320.0, 2.0),
      ('en', 375.0, 1.3),
    ]) {
      testWidgets('client $lang ${width.toInt()} pt ×$text: names wrap whole, no ellipsis', (tester) async {
        await _pump(tester, _client, size: Size(width, 1400), text: text, locale: previewLocale(lang));
        expect(tester.takeException(), isNull);
        for (final e in find.descendant(of: find.byType(ListView), matching: find.byType(RichText)).evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          if (!p.attached || !p.hasSize) continue;
          final s = p.text.toPlainText();
          expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
          expect(
            p.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(p.size.width + 0.5),
            reason: '"$s" splits a word',
          );
        }
      });
    }
  });
}
