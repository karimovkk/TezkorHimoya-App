// Pastki menyu (Xabarlar o'rnida Buyurtmalar), sarlavhadagi "Xabarlar" tugmasi,
// profil boshi ("Yordam"), bildirishnoma filtrlari va "Yuridik hujjatlarim"
// (2026-11-18): flutter test test_preview/nav_profile_notif_preview_test.dart
// → build/previews/nav_*.png
//
// Host'da (iOS emas) Android/eski iOS menyusi — Material `NavigationBar` chiziladi.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notification_settings_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notifications_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/sessions_screen.dart';
import 'package:tezkor_himoya_app/features/shell/ui/client_shell.dart';

import 'fakes/base_fakes.dart';
import 'fakes/chat_fakes.dart';
import 'fakes/documents_fakes.dart';
import 'fakes/home_fakes.dart';
import 'fakes/notifications_fakes.dart';
import 'fakes/orders_fakes.dart';
import 'fakes/profile_fakes.dart';
import 'preview_harness.dart';

const _narrow = Size(320, 690);

Future<List<Override>> _overrides({String lang = 'uz'}) async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    ...basePreviewOverrides(),
    prefsProvider.overrideWithValue(prefs),
    ...homePreviewOverrides(),
    ...ordersPreviewOverrides(),
    ...profilePreviewOverrides(),
    ...chatPreviewOverrides(),
    ...notificationsPreviewOverrides(),
    ...documentsPreviewOverrides(),
  ];
}

/// Ilovadagi mijoz qobig'i (5 bo'lim); "Xizmatlar" va AI bu ko'rinishda kerak emas.
GoRouter _shell(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => ClientShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.clientHome, builder: (_, _) => const HomeScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.lawyers, builder: (_, _) => const SizedBox())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.ai, builder: (_, _) => const SizedBox())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.orders, builder: (_, _) => const OrdersScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.clientProfile, builder: (_, _) => const ProfileScreen())],
        ),
      ],
    ),
    GoRoute(path: Routes.clientChats, builder: (_, _) => const ChatsScreen()),
  ],
);

Future<void> _tab(
  WidgetTester tester,
  String name,
  String location, {
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 852),
}) async {
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: _shell(location),
    overrides: await _overrides(lang: lang),
    lang: lang,
    dark: dark,
    size: size,
  );
  // Taymerli vidjetlar (bannerlar, muddatlar) keyingi rasmga o'tmasin.
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  testWidgets('tabs: home, orders, profile (light, dark, narrow, ru/en)', (tester) async {
    await _tab(tester, 'nav_home', Routes.clientHome);
    await _tab(tester, 'nav_home_dark', Routes.clientHome, dark: true);
    await _tab(tester, 'nav_home_320', Routes.clientHome, size: _narrow);
    await _tab(tester, 'nav_home_ru_320', Routes.clientHome, lang: 'ru', size: _narrow);
    await _tab(tester, 'nav_orders', Routes.orders);
    await _tab(tester, 'nav_orders_dark', Routes.orders, dark: true);
    await _tab(tester, 'nav_orders_ru_320', Routes.orders, lang: 'ru', size: _narrow);
    await _tab(tester, 'nav_orders_en_320', Routes.orders, lang: 'en', size: _narrow);
    await _tab(tester, 'nav_profile', Routes.clientProfile);
    await _tab(tester, 'nav_profile_dark', Routes.clientProfile, dark: true);
    await _tab(tester, 'nav_profile_320', Routes.clientProfile, size: _narrow);
    await _tab(tester, 'nav_profile_ru_320', Routes.clientProfile, lang: 'ru', size: _narrow);
    await _tab(tester, 'nav_profile_en_320', Routes.clientProfile, lang: 'en', size: _narrow);
  });

  testWidgets('header chats button opens the chat list above the tabs', (tester) async {
    await savePreview(
      tester,
      'nav_chats_from_header_base',
      const SizedBox(),
      router: _shell(Routes.clientHome),
      overrides: await _overrides(),
    );
    await tester.tap(find.byType(ChatsButton));
    await captureCurrent(tester, 'nav_chats_from_header');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('side menu: "Yuridik hujjatlarim" and orders (uz 393, ru 320)', (tester) async {
    for (final (name, lang, size) in [
      ('nav_side_menu', 'uz', const Size(393, 852)),
      ('nav_side_menu_ru_320', 'ru', _narrow),
    ]) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      await savePreview(
        tester,
        '${name}_base',
        const SizedBox(),
        router: _shell(Routes.clientHome),
        overrides: await _overrides(lang: lang),
        lang: lang,
        size: size,
      );
      await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l.commonMenu));
      await captureCurrent(tester, name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });

  testWidgets('notifications: filters (light, dark, narrow, ru/en, selected)', (tester) async {
    final o = [...basePreviewOverrides(), ...notificationsPreviewOverrides()];
    await savePreview(tester, 'nav_notifications', const NotificationsScreen(), overrides: o);
    await tester.tap(find.text('Xabarlar'));
    await captureCurrent(tester, 'nav_notifications_chat');
    await savePreview(tester, 'nav_notifications_dark', const NotificationsScreen(), overrides: o, dark: true);
    await tester.tap(find.text('Hujjatlar'));
    await captureCurrent(tester, 'nav_notifications_dark_docs');
    await savePreview(tester, 'nav_notifications_320', const NotificationsScreen(), overrides: o, size: _narrow);
    await savePreview(
      tester,
      'nav_notifications_ru_320',
      const NotificationsScreen(),
      overrides: o,
      lang: 'ru',
      size: _narrow,
    );
    await savePreview(tester, 'nav_notifications_en', const NotificationsScreen(), overrides: o, lang: 'en');
    await savePreview(tester, 'nav_notification_settings', const NotificationSettingsScreen(), overrides: o);
    await savePreview(
      tester,
      'nav_notification_settings_ru_320',
      const NotificationSettingsScreen(),
      overrides: o,
      lang: 'ru',
      size: _narrow,
    );
  });

  // 2026-11-23 (pastki oynalar): mijozdagi tasdiqlar ham pastki oyna (confirmDialog —
  // Material AlertDialog emas), iPhone'dagidek xavfsiz hudud bilan: sessiyani yopish
  // va profildan chiqish.
  testWidgets('sheets with the iPhone safe area: revoke a session, sign out (light, dark)', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    for (final dark in [false, true]) {
      final suffix = dark ? '_dark' : '';
      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_profile_host',
        const SessionsScreen(),
        overrides: await _overrides(),
        dark: dark,
      )).deleteSync();
      await tester.tap(find.widgetWithText(FilledButton, l.profileSessionRevoke).last);
      await captureCurrent(tester, 'sheets_profile_revoke$suffix');
      await tester.pumpWidget(const SizedBox());

      _iphone(tester);
      (await savePreview(
        tester,
        'sheets_profile_host',
        const ProfileScreen(),
        overrides: await _overrides(),
        dark: dark,
      )).deleteSync();
      final out = find.text(l.profileSignOut);
      await tester.scrollUntilVisible(out, 300, scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(out);
      await captureCurrent(tester, 'sheets_profile_sign_out$suffix');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('"Yuridik hujjatlarim" page title fits (uz, ru 320)', (tester) async {
    final o = [...basePreviewOverrides(), ...documentsPreviewOverrides()];
    await savePreview(tester, 'nav_doc_requests', const DocumentRequestsScreen(), overrides: o);
    await savePreview(
      tester,
      'nav_doc_requests_ru_320',
      const DocumentRequestsScreen(),
      overrides: o,
      lang: 'ru',
      size: _narrow,
    );
    await savePreview(
      tester,
      'nav_doc_requests_en_320',
      const DocumentRequestsScreen(),
      overrides: o,
      lang: 'en',
      size: _narrow,
    );
  });
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}
