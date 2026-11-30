import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notification_settings_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notifications_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_filter_bar.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_labels.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_search.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_tile.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notifications_skeleton.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';
import 'notifications_fakes.dart';

/// Bildirishnomalar sahifasi haqiqiy router ustida (bosilgan havola qayerga olib boradi).
Future<GoRouter> _routed(
  WidgetTester tester,
  FakeNotificationsRepository repo, {
  List<Override> extra = const [],
}) async {
  final router = GoRouter(
    initialLocation: Routes.clientHome,
    routes: [
      GoRoute(path: Routes.clientHome, builder: (_, _) => const Text('HOME')),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: Routes.meetingJoinPath, builder: (_, s) => Text('JOIN ${s.uri.queryParameters['call']}')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(FakeSession.new),
        badgesProvider.overrideWith(FakeBadges.new),
        userSocketProvider.overrideWithValue(FakeUserSocket()),
        notificationsRepositoryProvider.overrideWithValue(repo),
        ...extra,
      ],
      child: MaterialApp.router(
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  unawaited(router.push(Routes.notifications));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  late FakeNotificationsRepository repo;

  Widget app(Widget child, {Locale locale = const Locale('uz')}) => appHarness(
    child,
    locale: locale,
    overrides: [
      sessionProvider.overrideWith(FakeSession.new),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket()),
      notificationsRepositoryProvider.overrideWithValue(repo),
    ],
  );

  setUp(() => repo = FakeNotificationsRepository());

  // 2026-11-23 (rang va belgi izchilligi): bo'lim belgilari bitta brend ko'kida
  // (tizim — kulrang), sariq/yashil/qizil yo'q; "Buyurtmalar" — portfel
  // (AppIcons.work = roleLawyer kod nuqtasidagi advokat rasmi emas).
  test('category colours: blue for work sections, grey for system; orders use the briefcase', () {
    final cs = AppTheme.light().colorScheme;
    for (final c in NotificationCategory.values) {
      final quiet = c == NotificationCategory.system || c == NotificationCategory.hidden;
      expect(notificationCategoryColor(cs, c), quiet ? cs.onSurfaceVariant : cs.primary, reason: '$c');
    }
    expect(notificationCategoryIcon(NotificationCategory.orders), AppIcons.experience);
    expect(AppGlyphs.of(notificationCategoryIcon(NotificationCategory.orders)), 'assets/images/glyphs/briefcase.png');
  });

  testWidgets('NotificationsScreen shows one item per event and filters by section', (tester) async {
    final chat = {'event': 'secure_chat_message', 'room_id': 'r-1', 'is_blocked': true};
    repo.rows = [
      row('n-app', 'in_app', '2026-11-12T10:00:00Z', chat),
      row('n-tg', 'telegram', '2026-11-12T10:00:03Z', chat),
      row('n-doc', 'in_app', '2026-11-12T09:00:00Z', {'event': 'document_request_file_ready'}, read: true),
      // Hisob-kitob hodisasi — ko'rsatilmaydi.
      row('n-hidden', 'in_app', '2026-11-12T08:30:00Z', {'event': 'payment_paid', 'amount': 150000}, read: true),
      row('n-admin', 'in_app', '2026-11-12T08:00:00Z', {}, read: true),
    ];
    await tester.pumpWidget(app(const NotificationsScreen()));
    await tester.pumpAndSettle();
    // Kanal nusxalari bitta element; bloklangan chat xabari matni yashirilgan.
    expect(find.text('Xabar moderatsiya tekshiruviga yuborildi.'), findsOneWidget);
    expect(find.textContaining('Telegram orqali'), findsOneWidget);
    // Ma'lum hodisa — ilovaning shabloni; hodisasiz (admin) qator — server matni.
    final l = lookupAppLocalizations(const Locale('uz'));
    expect(find.text(l.notificationsEvDocumentRequestFileReadyTitle), findsOneWidget);
    expect(find.textContaining('150 000'), findsNothing, reason: 'a hidden row');
    expect(find.text('Salom'), findsOneWidget);
    expect(find.byTooltip('Barchasini o‘qilgan'), findsOneWidget);

    await tester.tap(find.text('Hujjatlar'));
    await tester.pumpAndSettle();
    expect(repo.pages.last.$1, NotificationCategory.documents);
    expect(find.text('Xabar moderatsiya tekshiruviga yuborildi.'), findsNothing);
    // Ko'rsatilganlar hammasi o'qilgan — "o'qilgan" tugmasi yo'q.
    expect(find.byTooltip("Ko'rsatilganlarni o'qilgan"), findsNothing);
  });

  testWidgets('filters: simple sections only — no "Unread", "System" or "Marketing"', (tester) async {
    repo.counts = const NotificationCategoryCounts({
      NotificationCategory.orders: 2,
      NotificationCategory.chat: 1,
      NotificationCategory.system: 4,
      NotificationCategory.hidden: 3,
    });
    // Ro'yxat to'liq emas (keyingi sahifa bor) — nishonlar server sonidan.
    repo.rows = [
      for (var i = 0; i < 20; i++)
        row('n-$i', 'in_app', '2026-11-12T10:${(i + 10).toString().padLeft(2, '0')}:00Z', {}, read: true),
    ];
    await tester.pumpWidget(app(const NotificationsScreen()));
    await tester.pumpAndSettle();
    final bar = find.byType(NotificationFilterBar);
    final labels = [
      for (final t in tester.widgetList<Text>(find.descendant(of: bar, matching: find.byType(Text))))
        if (int.tryParse(t.data!) == null) t.data,
    ];
    expect(labels, ['Hammasi', 'Buyurtmalar', 'Xabarlar', 'Hujjatlar']);
    for (final gone in ["O'qilmagan", 'Tizim', 'Marketing', "To'lovlar"]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    // "Hammasi" — ko'rsatiladigan o'qilmaganlar (tizim ham; yashirin bo'lim — yo'q), bo'limlar — o'ziniki.
    expect(find.descendant(of: bar, matching: find.text('7')), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('2')), findsOneWidget);
    expect(find.bySemanticsLabel('Buyurtmalar'), findsOneWidget);

    await tester.tap(find.text('Xabarlar'));
    await tester.pumpAndSettle();
    expect(repo.pages.last, (NotificationCategory.chat, false, 0));
    // Tanlangan bo'lim o'rtaga surilgan — "Hammasi" chetda qolgan bo'lishi mumkin.
    await tester.ensureVisible(find.text('Hammasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hammasi'));
    await tester.pumpAndSettle();
    expect(repo.pages.last, (null, false, 0));
  });

  testWidgets('a notification that leads to a tab root switches the tab instead of stacking it', (tester) async {
    repo.rows = [
      // Buyurtma raqamisiz — buyurtmalar ro'yxati (2026-11-18 dan pastki menyu bo'limi).
      row('n-1', 'in_app', '2026-11-12T10:00:00Z', {'event': 'order_status_changed'}),
    ];
    final router = GoRouter(
      initialLocation: Routes.clientHome,
      routes: [
        GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: Routes.clientHome, builder: (_, _) => const Text('HOME'))],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: Routes.orders, builder: (_, _) => const Text('ORDERS'))],
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(FakeSession.new),
          badgesProvider.overrideWith(FakeBadges.new),
          userSocketProvider.overrideWithValue(FakeUserSocket()),
          notificationsRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.push(Routes.notifications);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NotificationTile));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(router.state.uri.path, Routes.orders);
    expect(find.text('ORDERS'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  // MOBILE §7.3: javob berilmagan uchrashuv davom etadi — qatorda "Qo'shilish"
  // (qator bosilgandagi o'sha amal); id'siz qatorda tugma yo'q.
  testWidgets('a meeting still going on and a meeting invite show "Join" — it opens the join page', (tester) async {
    repo.rows = [
      row('n-1', 'in_app', '2026-11-21T10:00:00Z', {
        'event': 'meeting_in_progress',
        'room_id': 'r-1',
        'call_id': 'c-1',
        'call_type': 'video',
      }),
      row('n-2', 'in_app', '2026-11-21T09:00:00Z', {'event': 'meeting_invite', 'room_id': 'r-2'}),
    ];
    final router = await _routed(tester, repo);
    final l = AppLocalizations.of(tester.element(find.byType(NotificationsScreen)));
    expect(find.text(l.notificationsEvMeetingInProgressTitle), findsOneWidget);
    final join = find.widgetWithText(FilledButton, l.meetingsJoin);
    expect(join, findsOneWidget, reason: 'the invite without a call id has no button');
    expect(tester.getSize(join).height, greaterThanOrEqualTo(48), reason: 'a whole tap target');
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.meetingJoinPath);
    expect(find.text('JOIN c-1'), findsOneWidget);
    expect(repo.readIds, contains('n-1'));
  });

  // Yangi qatorlar (javobsiz qo'ng'iroq, davom etayotgan uchrashuv va
  // "Qo'shilish", boshqa advokatga o'tgan buyurtma): 320–430 pt × uz/uz_Cyrl/ru/en
  // × matn ×1/1,3/2, haqiqiy shriftlar — sarlavha va tugma kesilmaydi, "Qo'shilish"
  // ekranda butun va ≥ 48 pt, toshib chiqish yo'q.
  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    testWidgets('call and meeting rows fit at 320–430 pt in every language and text size (real fonts)', (tester) async {
      final items =
          [
                {
                  'event': 'call_missed',
                  'room_id': 'r-1',
                  'call_id': 'c-1',
                  'call_type': 'video',
                  'caller_name': 'Dilnoza Rahimova-Karimova',
                },
                {'event': 'meeting_in_progress', 'room_id': 'r-2', 'call_id': 'c-2'},
                {'event': 'meeting_invite', 'room_id': 'r-3', 'call_id': 'c-3', 'caller_name': 'Aziz Karimov'},
                {'event': 'marketplace.assignment_revoked', 'order_id': 'o-1'},
              ].indexed
              .map((e) => NotificationItem.fromJson(row('n-${e.$1}', 'in_app', '2026-11-21T10:00:00Z', e.$2)))
              .toList();
      addTearDown(tester.view.reset);
      for (final width in [320.0, 375.0, 393.0, 430.0]) {
        for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
          for (final scale in [1.0, 1.3, 2.0]) {
            final why = '$width pt · $lang · ×$scale';
            tester.view.physicalSize = Size(width, 900) * 3;
            tester.view.devicePixelRatio = 3;
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light(),
                locale: previewLocale(lang),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                ],
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [for (final n in items) NotificationTile(item: n, onTap: () {})],
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull, reason: why);
            for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
              expect(p.didExceedMaxLines, isFalse, reason: '$why: "${p.text.toPlainText()}" is cut');
            }
            final l = AppLocalizations.of(tester.element(find.byType(ListView)));
            final join = find.widgetWithText(FilledButton, l.meetingsJoin);
            expect(join, findsNWidgets(2), reason: why);
            for (final e in join.evaluate()) {
              final r = tester.getRect(find.byWidget(e.widget));
              if (r.bottom > 900) continue;
              expect(r.height, greaterThanOrEqualTo(48), reason: why);
              expect(r.left >= 0 && r.right <= width, isTrue, reason: '$why: $r');
            }
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('switching a section shows loading, not the previous section rows', (tester) async {
    repo.rows = [
      row('n-app', 'in_app', '2026-11-12T10:00:00Z', {
        'event': 'secure_chat_message',
        'room_id': 'r-1',
        'is_blocked': true,
      }),
      row('n-doc', 'in_app', '2026-11-12T09:00:00Z', {'event': 'document_request_file_ready'}),
    ];
    await tester.pumpWidget(app(const NotificationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Xabar moderatsiya tekshiruviga yuborildi.'), findsOneWidget);

    repo.gate = Completer<void>();
    await tester.tap(find.text('Hujjatlar'));
    await tester.pump();
    expect(find.byType(NotificationsSkeleton), findsOneWidget);
    // Eski qatorlar uchun "o'qilgan" tugmasi darhol yo'q.
    expect(find.byIcon(AppIcons.checks), findsNothing);
    // 2026-11-24: bo'lim almashishi silliq (FilterSwitcher) — eski qatorlar bir zumda so'nib yo'qoladi
    // (so'nayotganda bosilmaydi), yangi sahifa kelguncha faqat skelet.
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Xabar moderatsiya tekshiruviga yuborildi.'), findsNothing);
    expect(find.byType(NotificationsSkeleton), findsOneWidget);

    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsSkeleton), findsNothing);
    final l = lookupAppLocalizations(const Locale('uz'));
    expect(find.text(l.notificationsEvDocumentRequestFileReadyTitle), findsOneWidget);
    expect(find.text('Xabar moderatsiya tekshiruviga yuborildi.'), findsNothing);
    expect(find.byIcon(AppIcons.checks), findsOneWidget);
  });

  testWidgets('known events are shown in the interface language', (tester) async {
    repo.rows = [
      row('n-1', 'in_app', '2026-11-12T10:00:00Z', {'event': 'order_accepted', 'order_work_id': 'ORD-K1OWV'}),
    ];
    await tester.pumpWidget(app(const NotificationsScreen(), locale: const Locale('ru')));
    await tester.pumpAndSettle();
    expect(find.text('Заказ принят'), findsOneWidget);
    expect(find.text('Исполнитель принял ваш заказ ORD-K1OWV.'), findsOneWidget);
    expect(find.text('Yangi xabar'), findsNothing);
  });

  testWidgets('NotificationsScreen empty state', (tester) async {
    await tester.pumpWidget(app(const NotificationsScreen()));
    await tester.pumpAndSettle();
    // Birinchi qator — sarlavha, qolgani — izoh.
    expect(find.text('Bildirishnomalar yo‘q'), findsOneWidget);
    expect(find.textContaining('yangiliklar shu yerda'), findsOneWidget);
    // Hech narsa yo'q — qidiruv maydoni ham yo'q.
    expect(find.byType(NotificationSearchField), findsNothing);
  });

  // Qidiruv (w3-account, web NotificationsPanel): yuklanganlar ichida, ekrandagi
  // sarlavha va matn bo'yicha; serverga so'rov ketmaydi.
  testWidgets('search narrows the loaded notifications; "nothing found" clears back', (tester) async {
    repo.rows = [
      {...row('n-1', 'in_app', '2026-11-12T10:00:00Z', {}), 'title': 'Hujjat tayyor', 'body': 'Fayl yuklandi'},
      {...row('n-2', 'in_app', '2026-11-12T09:00:00Z', {}), 'title': 'Yangi xabar', 'body': 'Advokat javob berdi'},
    ];
    await tester.pumpWidget(app(const NotificationsScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationSearchField), findsOneWidget);
    expect(find.text('Hujjat tayyor'), findsOneWidget);
    expect(find.text('Advokat javob berdi'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'advokat');
    await tester.pumpAndSettle();
    expect(find.text('Advokat javob berdi'), findsOneWidget);
    expect(find.text('Hujjat tayyor'), findsNothing);

    await tester.enterText(find.byType(TextField), 'yoq narsa');
    await tester.pumpAndSettle();
    expect(find.text('Mos bildirishnoma topilmadi'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Qidiruvni tozalash'));
    await tester.pumpAndSettle();
    expect(find.text('Hujjat tayyor'), findsOneWidget);
    expect(find.text('Advokat javob berdi'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, isEmpty);
  });

  testWidgets('NotificationSettingsScreen toggles one key', (tester) async {
    repo.prefs = NotificationPrefs.fromJson({'push': true, 'orders': true});
    await tester.pumpWidget(app(const NotificationSettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(NotificationPrefKey.values.length));
    // Mavzular: buyurtmalar va xabarlar (hisob-kitob va aksiyalar yo'q).
    expect(find.text("To'lovlar"), findsNothing);
    expect(find.text('Aksiya va chegirmalar'), findsNothing);
    expect(find.text('Marketing'), findsNothing);
    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
    expect(repo.prefWrites, {'telegram': true});
  });
}
