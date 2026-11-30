// Xabarlar ko'rinishi: flutter test test_preview/chat_preview_test.dart
// → build/previews/chat_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/chat_fakes.dart';
import 'preview_harness.dart';

/// Qo'ng'iroq boshlay oladigan mijoz (sarlavhada qo'ng'iroq tugmalari ko'rinsin).
class _CallerSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-client',
      'role': 'client',
      'name': 'Aziz Karimov',
      'permissions': ['meetings.manage'],
    }),
  );
}

List<Override> _overrides({bool loading = false, bool empty = false, bool caller = false}) => [
  if (caller) ...[
    sessionProvider.overrideWith(_CallerSession.new),
    badgesProvider.overrideWith(PreviewBadges.new),
    userSocketProvider.overrideWithValue(PreviewUserSocket()),
  ] else
    ...basePreviewOverrides(),
  ...chatPreviewOverrides(loading: loading, empty: empty),
];

/// `app_router.dart` dagi mijoz chat yo'llari (orqaga tugmasi ham ko'rinsin).
GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: Routes.clientChats,
      builder: (_, _) => const ChatsScreen(),
      routes: [
        GoRoute(
          path: ':roomId',
          builder: (_, s) => ChatRoomScreen(roomId: s.pathParameters['roomId']!),
        ),
      ],
    ),
  ],
);

/// Daraxt yopiladi: taymerlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Joriy holatni qayta PNG qiladi (bosish/yozishdan keyin).
Future<void> _capture(WidgetTester tester, String name) async {
  // Rasmlar (holat belgilari — IconBadge ham) haqiqiy vaqtda yechiladi; soxta vaqt surilmaydi.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  String location, {
  List<Override>? overrides,
  bool dark = false,
  Size size = const Size(393, 852),
  bool keepOpen = false,
}) async {
  final router = _router(location);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: overrides ?? _overrides(),
    dark: dark,
    size: size,
  );
  if (!keepOpen) await _close(tester);
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    // Ilovadagi kabi (`main.dart`): oy nomlari bilan sanalar.
    await initializeDateFormatting();
  });
  final l = lookupAppLocalizations(const Locale('uz'));

  testWidgets('chats list: rooms, loading, empty', (tester) async {
    await _shot(tester, 'chat_list', Routes.clientChats);
    await _shot(tester, 'chat_list_loading', Routes.clientChats, overrides: _overrides(loading: true));
    await _shot(tester, 'chat_list_empty', Routes.clientChats, overrides: _overrides(empty: true));
    await _shot(tester, 'chat_list_dark', Routes.clientChats, dark: true);
  });

  // Telegram imkoniyatlari (2026-11-26): bosib turish menyusi, surish, qadalgan/ovozsiz, arxiv qatori, tanlash.
  testWidgets('chats list: long-press menu, swipe, pinned, muted, archive, select', (tester) async {
    await _shot(tester, 'chat_list_local', Routes.clientChats, keepOpen: true);
    // Qatorlar har safar qayta topiladi (tartib o'zgaradi).
    Finder row(int i) => find.byWidgetPredicate((w) => w is GestureDetector && w.key is GlobalKey).at(i);
    await tester.longPress(row(2));
    await tester.pumpAndSettle();
    await _capture(tester, 'chat_list_menu');
    await tester.tap(find.text('Qadash'));
    await tester.pumpAndSettle();
    await tester.longPress(row(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ovozsiz qilish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doim'));
    await tester.pumpAndSettle();
    await tester.longPress(row(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arxivga'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.byType(ChatsScreen))).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await _capture(tester, 'chat_list_pinned_muted_archive');
    await tester.drag(row(0), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await _capture(tester, 'chat_list_swipe_left');
    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    await tester.drag(row(1), const Offset(150, 0));
    await tester.pumpAndSettle();
    await _capture(tester, 'chat_list_swipe_right');
    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    await tester.longPress(row(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tanlash'));
    await tester.pumpAndSettle();
    await tester.tap(row(1));
    await tester.pumpAndSettle();
    await _capture(tester, 'chat_list_select');
    await _close(tester);
  });

  testWidgets('chat room: mixed messages, dark, urgent, closed, composing', (tester) async {
    final room = Routes.clientChat(chatPreviewRoomId);
    await _shot(tester, 'chat_room', room, overrides: _overrides(caller: true));
    await _shot(tester, 'chat_room_full', room, overrides: _overrides(caller: true), size: const Size(393, 1400));
    await _shot(tester, 'chat_room_dark', room, overrides: _overrides(caller: true), dark: true);
    await _shot(tester, 'chat_room_urgent', Routes.clientChat(chatPreviewUrgentRoomId));
    await _shot(tester, 'chat_room_closed', Routes.clientChat(chatPreviewClosedRoomId));
    await _shot(tester, 'chat_room_group', Routes.clientChat('chat-preview-group'));
    // Boshqa bo'lim soxtasidagi xona (masalan, buyurtmadan ochilgan).
    await _shot(tester, 'chat_room_other', Routes.clientChat('room-418'));

    // Yozish: matn kiritilgan, yuborish tugmasi faol.
    await _shot(tester, 'chat_room_compose', room, overrides: _overrides(caller: true), keepOpen: true);
    await tester.enterText(find.byType(TextField), "Rahmat! Ertaga soat 10 da ko'rishamizmi?");
    // Tugma rangi o'tishi (≈200 ms) tugashi uchun bir necha kadr.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, 'chat_room_compose');
    // Yuborildi: pufakcha paydo bo'ladi va server nusxasi bilan "yuborildi" bo'ladi.
    await tester.tap(find.byTooltip(l.chatSend));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, 'chat_room_sent');
    await _close(tester);
  });

  // 2026-11-23 (pastki oynalar): iPhone'dagidek xavfsiz hudud bilan — "+" va xabar
  // amallari (ilovaning tanlash oynasi, sarlavhali, "›" yo'q), advokatning
  // "Chatni yakunlash" oynasi (Tezkor sahifasidagi bilan bitta) va rasmni ko'rish.
  testWidgets('sheets with the iPhone safe area: "+", message actions, complete, image viewer', (tester) async {
    _iphone(tester);
    final room = Routes.clientChat(chatPreviewRoomId);
    await _shot(tester, 'sheets_chat_host', room, overrides: _overrides(caller: true), keepOpen: true);
    File('build/previews/sheets_chat_host.png').deleteSync();
    await tester.tap(find.byTooltip(l.chatAttach));
    await _settle(tester);
    await _capture(tester, 'sheets_chat_attach');
    await _back(tester);
    await _settle(tester);
    await tester.longPress(find.text("Muddat bo'yicha ham izoh qo'shdim. Ko'rib chiqing."));
    await _settle(tester);
    await _capture(tester, 'sheets_chat_message');
    await _close(tester);

    for (final dark in [false, true]) {
      final name = dark ? 'sheets_chat_complete_dark' : 'sheets_chat_complete';
      await _shot(
        tester,
        '${name}_host',
        Routes.clientChat(chatPreviewUrgentRoomId),
        overrides: [
          sessionProvider.overrideWith(PreviewSellerSession.new),
          ...basePreviewOverrides().skip(1),
          ...chatPreviewOverrides(),
        ],
        dark: dark,
        keepOpen: true,
      );
      File('build/previews/${name}_host.png').deleteSync();
      // "Chatni yakunlash" — "⋮" oynasida (2026-11-23).
      await tester.tap(find.byTooltip(l.chatToolsMenu));
      await _settle(tester);
      await tester.tap(find.text(l.chatComplete));
      await _settle(tester);
      await _capture(tester, name);
      await _close(tester);
    }
  });
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}

/// Oyna chiqish harakati tugashi uchun kadrlar (soxta vaqt).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// "Orqaga" (tizim tugmasi kabi): ildiz navigatorida eng ustidagi oyna yoki sahifa
/// (`PopScope` hisobga olinadi — saqlanmagan o'zgarishda oyna so'raydi).
Future<void> _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
