// Chat: "+" → "Mijozdan hujjat so'rash" (advokat, buyurtma xonasi) va nusxasi
// kelmagan xabar ("Yuborilmadi · Qayta yuborish", 12 s).
// flutter test test_preview/chat_reliability_preview_test.dart
// → build/previews/chat_attach_doc_request*.png, chat_doc_request_sheet.png, chat_send_failed.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import '../test/core/doc_requests/doc_requests_fakes.dart' show DrFakeApi, DrSellerSession;
import 'fakes/base_fakes.dart';
import 'fakes/chat_fakes.dart';
import 'preview_harness.dart';

const _roomId = 'chat-seller-order';

/// Advokat ko'zi bilan buyurtma xonasi: mijoz Aziz Karimov.
class _SellerRepo extends PreviewChatRepository {
  _SellerRepo({this.restDown = false}) : super(me: 'u-seller');

  /// REST ham ishlamaydi (internet yo'q) — "Yuborilmadi".
  final bool restDown;
  late final DateTime _at = DateTime.now().toUtc();

  @override
  Future<List<SecureRoom>> rooms() async => [
    SecureRoom.fromJson({
      'id': _roomId,
      'status': 'active',
      'order_id': 'ord-418',
      'client_user_id': 'u-client',
      'participants': [
        {'user_id': 'u-seller', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
        {'user_id': 'u-client', 'name': 'Aziz Karimov', 'role': 'client'},
      ],
    }),
  ];

  @override
  Future<List<SecureMessage>> messages(String roomId) async => [
    for (final (i, (from, text, ago)) in [
      ('u-client', "Assalomu alaykum! Ijara shartnomasini ko'rib chiqdingizmi?", 24),
      ('u-seller', "Ha, ko'rib chiqdim. 4-band bo'yicha izoh yozdim, pasport nusxangiz ham kerak bo'ladi.", 20),
      ('u-client', 'Yaxshi, qanday yuboray?', 18),
    ].indexed)
      SecureMessage.fromJson({
        'id': 'sp-$i',
        'sender_user_id': from,
        'content': text,
        'created_at': _at.subtract(Duration(minutes: ago)).toIso8601String(),
      }),
  ];

  @override
  Future<SecureMessage> sendText(String roomId, String content, {String replyToId = ''}) async {
    if (restDown) throw ApiError.network();
    return super.sendText(roomId, content, replyToId: replyToId);
  }
}

/// "Ochiq" ko'rinadigan, lekin yarim uzilgan xona socketi: yuborilgan matn
/// hech qayerga yetmaydi (nusxa kelmaydi).
class _SilentSocket extends PreviewRoomSocket {
  _SilentSocket() : super(me: 'u-seller');

  @override
  bool send(Map<String, dynamic> message) => isOpen;
}

class _SilentFactory extends PreviewChatSocketFactory {
  _SilentFactory() : super(me: 'u-seller');

  @override
  WsClient room(String roomId) => _SilentSocket();
}

List<Override> _overrides({bool silent = false}) => [
  sessionProvider.overrideWith(DrSellerSession.new),
  badgesProvider.overrideWith(PreviewBadges.new),
  userSocketProvider.overrideWithValue(PreviewUserSocket()),
  appResumesProvider.overrideWithValue(const Stream.empty()),
  chatRepositoryProvider.overrideWithValue(_SellerRepo(restDown: silent)),
  chatSocketFactoryProvider.overrideWithValue(silent ? _SilentFactory() : PreviewChatSocketFactory(me: 'u-seller')),
  docRequestsEnabledProvider.overrideWithValue(true),
  // Hujjat so'rash oynasi ro'yxatni o'qiydi — tarmoqsiz.
  apiClientProvider.overrideWithValue(DrFakeApi({'GET /workspace/document-requests': (_) => []})),
];

GoRouter _router() => GoRouter(
  initialLocation: Routes.sellerChat(_roomId),
  routes: [
    GoRoute(
      path: Routes.sellerChats,
      builder: (_, _) => const SizedBox(),
      routes: [
        GoRoute(
          path: ':roomId',
          builder: (_, s) => ChatRoomScreen(roomId: s.pathParameters['roomId']!),
        ),
      ],
    ),
  ],
);

/// Joriy kadr (oynalar bilan) — ildizdagi RepaintBoundary.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 250));
  }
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

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });
  final l = lookupAppLocalizations(const Locale('uz'));

  for (final dark in [false, true]) {
    testWidgets('seller order room: "+" offers to ask the client for a document${dark ? ' (dark)' : ''}', (
      tester,
    ) async {
      final router = _router();
      addTearDown(router.dispose);
      await savePreview(
        tester,
        'chat_attach_doc_request_room',
        const SizedBox(),
        router: router,
        overrides: _overrides(),
        dark: dark,
      );
      await tester.tap(find.byTooltip(l.chatAttach));
      await _capture(tester, 'chat_attach_doc_request${dark ? '_dark' : ''}');
      if (!dark) {
        await tester.tap(find.text(l.chatAttachAskDoc));
        await _capture(tester, 'chat_doc_request_sheet');
      }
      await _close(tester);
    });
  }

  testWidgets('no echo in 12 s and no internet: "Yuborilmadi · Qayta yuborish"', (tester) async {
    final router = _router();
    addTearDown(router.dispose);
    await savePreview(
      tester,
      'chat_send_failed',
      const SizedBox(),
      router: router,
      overrides: _overrides(silent: true),
    );
    await tester.enterText(find.byType(TextField), "Ertaga soat 10 da qo'ng'iroq qilaman");
    await tester.pump();
    await tester.tap(find.byTooltip(l.chatSend));
    await tester.pump();
    await tester.pump(ChatRoomController.echoTimeout);
    await tester.pump(const Duration(milliseconds: 100));
    // Tekshiruv (tarix, REST) tugadi: pufakcha ostida «Yuborilmadi · Qayta yuborish», pastda xabar.
    await tester.pump(const Duration(seconds: 2));
    await _capture(tester, 'chat_send_failed');
    await _close(tester);
  });
}
