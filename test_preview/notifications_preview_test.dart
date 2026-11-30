// Bildirishnomalar ko'rinishi: flutter test test_preview/notifications_preview_test.dart
// → build/previews/notifications_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/telegram_link_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notification_settings_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notifications_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_day.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_day_group.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_search.dart';

import 'fakes/base_fakes.dart';
import 'fakes/notifications_fakes.dart';
import 'preview_harness.dart';

/// Ekrandagi holatni (masalan, filtr tanlangandan keyin) qayta rasmga oladi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  testWidgets('notifications list', (tester) async {
    final overrides = [...basePreviewOverrides(), ...notificationsPreviewOverrides()];
    await savePreview(tester, 'notifications_list', const NotificationsScreen(), overrides: overrides);
    // "O'qilmagan" filtri 2026-11-18 da olib tashlangan — bo'limlar: Xabarlar, Buyurtmalar.
    await tester.tap(find.text('Xabarlar'));
    await _capture(tester, 'notifications_chat');
    await tester.tap(find.text('Buyurtmalar'));
    await _capture(tester, 'notifications_orders');
  });

  testWidgets('notifications dark', (tester) async {
    await savePreview(
      tester,
      'notifications_dark',
      const NotificationsScreen(),
      overrides: [...basePreviewOverrides(), ...notificationsPreviewOverrides()],
      dark: true,
    );
  });

  testWidgets('notifications empty', (tester) async {
    final repo = PreviewNotificationsRepository()..rows.clear();
    await savePreview(
      tester,
      'notifications_empty',
      const NotificationsScreen(),
      overrides: [...basePreviewOverrides(), notificationsRepositoryProvider.overrideWithValue(repo)],
    );
  });

  // ── Qo'ng'iroq va uchrashuv bildirishnomalari (MOBILE §7.3, m21-int-calls-notif) ──
  // `call_missed` — "O'tkazib yuborilgan qo'ng'iroq" (ism va tur), bosilsa —
  // chat xonasi; `meeting_in_progress` va `meeting_invite` — qatorda
  // "Qo'shilish"; `marketplace.assignment_revoked` — boshqa advokatga o'tdi.
  for (final (name, lang, size, scale, dark) in const [
    ('notifications_call_missed', 'uz', Size(393, 852), 1.0, false),
    ('notifications_call_missed_dark', 'uz', Size(393, 852), 1.0, true),
    ('notifications_call_missed_ru_375', 'ru', Size(375, 812), 1.0, false),
    ('notifications_meeting_join', 'uz', Size(375, 812), 1.0, false),
    ('notifications_meeting_join_cyrl_375_x13', 'uz_Cyrl', Size(375, 812), 1.3, false),
    ('notifications_meeting_join_en_320_x2', 'en', Size(320, 640), 2.0, false),
  ]) {
    testWidgets('call and meeting rows: $name', (tester) async {
      final repo = PreviewNotificationsRepository();
      repo.rows
        ..clear()
        ..addAll(_callRows(DateTime.now()));
      await savePreview(
        tester,
        name,
        const NotificationsScreen(),
        overrides: [...basePreviewOverrides(), notificationsRepositoryProvider.overrideWithValue(repo)],
        lang: lang,
        size: size,
        textScale: scale,
        dark: dark,
      );
    });
  }

  testWidgets('notification settings', (tester) async {
    await savePreview(
      tester,
      'notifications_settings',
      const NotificationSettingsScreen(),
      overrides: [...basePreviewOverrides(), ...notificationsPreviewOverrides()],
    );
  });

  // ── Telegram'ni ulash (2026-11-23, w3-account) ───────────────────────

  testWidgets('settings: Telegram not linked (advocate), link, expired, linked', (tester) async {
    // Sessiya har rasmda o'ziniki (rol va Telegram holati) — umumiy sessiyasiz.
    final base = [
      badgesProvider.overrideWith(PreviewBadges.new),
      userSocketProvider.overrideWithValue(PreviewUserSocket()),
      ...notificationsPreviewOverrides(),
    ];
    final now = DateTime.now();
    await savePreview(
      tester,
      'notifications_tg_not_linked',
      const NotificationSettingsScreen(),
      overrides: [
        ...base,
        sessionProvider.overrideWith(() => _Me(const {'role': 'advokat', 'telegram_linked': false})),
      ],
      size: const Size(393, 1100),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'notifications_tg_link',
      const NotificationSettingsScreen(),
      overrides: [
        ...base,
        sessionProvider.overrideWith(() => _Me(const {'role': 'advokat', 'telegram_linked': false})),
        telegramLinkProvider.overrideWith(
          () => _Preset(
            TelegramLinkState(
              link: TelegramActiveLink(
                url: 'https://t.me/tezkor_himoya_bot?start=abc',
                expiresAt: now.add(const Duration(minutes: 9, seconds: 41)),
                opened: true,
              ),
            ),
          ),
        ),
      ],
      size: const Size(393, 1350),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'notifications_tg_expired_dark',
      const NotificationSettingsScreen(),
      overrides: [
        ...base,
        sessionProvider.overrideWith(() => _Me(const {'role': 'client', 'telegram_linked': false})),
        telegramLinkProvider.overrideWith(
          () => _Preset(
            TelegramLinkState(
              link: TelegramActiveLink(url: 'https://t.me/tezkor_himoya_bot?start=abc', expiresAt: now, opened: true),
              finalChecked: true,
            ),
          ),
        ),
      ],
      dark: true,
      size: const Size(393, 1250),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'notifications_tg_linked_ru',
      const NotificationSettingsScreen(),
      overrides: [
        ...base,
        sessionProvider.overrideWith(() => _Me(const {'role': 'yurist', 'telegram_linked': true})),
      ],
      lang: 'ru',
      size: const Size(393, 1100),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'notifications_tg_link_320_x2',
      const NotificationSettingsScreen(),
      overrides: [
        ...base,
        sessionProvider.overrideWith(() => _Me(const {'role': 'advokat', 'telegram_linked': false})),
        telegramLinkProvider.overrideWith(
          () => _Preset(
            TelegramLinkState(
              link: TelegramActiveLink(
                url: 'https://t.me/tezkor_himoya_bot?start=abc',
                expiresAt: now.add(const Duration(minutes: 4, seconds: 12)),
                opened: true,
              ),
            ),
          ),
        ),
      ],
      lang: 'uz_Cyrl',
      textScale: 2,
      size: const Size(320, 2600),
    );
    await tester.pumpWidget(const SizedBox());
  });

  // ── Qidiruv (bildirishnomalar sahifasiga ulanishi — integratsiyada) ───

  testWidgets('search: field and matching rows', (tester) async {
    final repo = PreviewNotificationsRepository();
    final items = repo.rows.map(NotificationItem.fromJson).toList();
    await savePreview(
      tester,
      'notifications_search',
      const _SearchDemo(),
      overrides: [
        ...basePreviewOverrides(),
        notificationsRepositoryProvider.overrideWithValue(repo),
        _demoItems.overrideWithValue(items),
      ],
    );
    await tester.enterText(find.byType(TextField), 'hujjat');
    await _capture(tester, 'notifications_search_document');
    await tester.enterText(find.byType(TextField), 'yoq narsa');
    await _capture(tester, 'notifications_search_empty');
  });
}

/// Kirgan foydalanuvchi (rol va Telegram holati bilan).
class _Me extends SessionController {
  _Me(this.extra);

  final Map<String, dynamic> extra;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u1', 'name': 'Dilnoza Rahimova', ...extra}),
  );
}

/// Oldindan berilgan havola holati (taymersiz).
class _Preset extends TelegramLinkController {
  _Preset(this.preset);

  final TelegramLinkState preset;

  @override
  TelegramLinkState build() {
    super.build();
    return preset;
  }
}

final _demoItems = Provider<List<NotificationItem>>((ref) => const []);

/// Qidiruv namoyishi: filtr qatori o'rnida qidiruv maydoni va mos kunlar.
class _SearchDemo extends ConsumerWidget {
  const _SearchDemo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final query = ref.watch(notificationSearchProvider);
    final found = notificationsMatching(l, ref.watch(_demoItems), query);
    final groups = groupNotificationsByDay(found);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l.notificationsTitle)),
      body: Column(
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 8), child: NotificationSearchField()),
          Expanded(
            child: found.isEmpty
                ? const NotificationSearchEmpty()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      for (final (i, g) in groups.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
                          child: NotificationDayGroup(
                            label: notificationDayLabel(l, g.day, 'uz', now),
                            items: g.items,
                            onOpen: (_) {},
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Qo'ng'iroq va uchrashuv bildirishnomalari (yangisi birinchi): javobsiz
/// video va audio qo'ng'iroq, davom etayotgan uchrashuv, uchrashuvga taklif
/// va boshqa advokatga o'tgan buyurtma.
List<Map<String, dynamic>> _callRows(DateTime now) {
  String at(int minutesAgo) => now.subtract(Duration(minutes: minutesAgo)).toUtc().toIso8601String();
  Map<String, dynamic> row(String id, int minutesAgo, Map<String, dynamic> data, {bool read = false}) => {
    'id': id,
    'kind': 'in_app',
    'title': 'Server sarlavhasi',
    'body': 'Server matni',
    'read': read,
    'created_at': at(minutesAgo),
    'data': data,
  };
  return [
    row('cm-1', 2, {
      'event': 'call_missed',
      'room_id': 'r-1',
      'call_id': 'c-1',
      'call_type': 'video',
      'caller_user_id': 'u-2',
      'caller_name': 'Dilnoza Rahimova',
    }),
    row('mp-1', 9, {'event': 'meeting_in_progress', 'room_id': 'r-2', 'call_id': 'c-2', 'call_type': 'video'}),
    row('mi-1', 25, {'event': 'meeting_invite', 'room_id': 'r-3', 'call_id': 'c-3', 'caller_name': 'Aziz Karimov'}),
    row('cm-2', 70, {
      'event': 'call_missed',
      'room_id': 'r-4',
      'call_id': 'c-4',
      'call_type': 'audio',
      'caller_name': 'Jasur Toshmatov',
    }, read: true),
    row('rv-1', 140, {
      'event': 'marketplace.assignment_revoked',
      'order_id': 'o-1',
      'reason': 'reassigned',
    }, read: true),
  ];
}
