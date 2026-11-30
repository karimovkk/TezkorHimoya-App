// Chat — Telegram'dagidek rasm va 📎 oynasi (2026-11-28, egasi):
// flutter test test_preview/chat_attach_preview_test.dart
// → build/previews/chat_photos_room{,_dark}.png, chat_attach_sheet{,_picked,_dark,_android}.png,
//   chat_profile{,_dark,_scrolled,_files}.png, chat_search.png
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart' show DownloadedFile;
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_gallery.dart';
import 'package:tezkor_himoya_app/features/chat/logic/picked_chat_file.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chats_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/chat_fakes.dart';
import 'preview_harness.dart';

/// "Galereya" rasmlari — ilovaning o'z rasmlari (shaxsiy suratlar emas).
const _photos = [
  'assets/images/banners/lawyers.jpg',
  'assets/images/banners/ai.jpg',
  'assets/images/areas/family.png',
  'assets/images/banners/lawyers.jpg',
  'assets/images/areas/property.png',
  'assets/images/areas/traffic.png',
  'assets/images/areas/labor.png',
  'assets/images/areas/business.png',
  'assets/images/areas/inheritance.png',
  'assets/images/areas/consumer.png',
  'assets/images/areas/criminal.png',
];

Uint8List _bytes(String path) => File(path).readAsBytesSync();

class _Gallery implements ChatGallery {
  _Gallery(this.access);

  final GalleryAccess access;
  late final _items = [
    for (final (i, p) in _photos.where((p) => File(p).existsSync()).indexed)
      GalleryItem(id: p, video: i == 4, duration: i == 4 ? const Duration(seconds: 47) : Duration.zero),
  ];

  @override
  bool get supported => access != GalleryAccess.unsupported;

  @override
  Future<GalleryAccess> request() async => access;

  @override
  Future<List<GalleryAlbum>> albums() async => [
    GalleryAlbum(id: 'all', name: 'Recents', count: _items.length, all: true),
    const GalleryAlbum(id: 'shots', name: 'Skrinshotlar', count: 6),
  ];

  @override
  Future<List<GalleryItem>> page(String album, {required int page, int size = 60}) async =>
      page == 0 ? _items : const [];

  @override
  Future<Uint8List?> thumbnail(GalleryItem item) async => _bytes(item.id);

  @override
  Future<PickedChatFile?> fileOf(GalleryItem item) async =>
      PickedChatFile(path: item.id, name: item.id.split('/').last, size: _bytes(item.id).length);

  @override
  Future<void> moreAccess() async {}

  @override
  Future<void> openSettings() async {}
}

/// Xona tarixi oxirida rasmlar: suhbatdoshniki (keng), o'zimniki (tik) va izohli.
class _PhotoRepo extends PreviewChatRepository {
  _PhotoRepo({required super.me});

  static const _shots = {
    'ph-1': 'assets/images/banners/lawyers.jpg',
    'ph-2': 'assets/images/banners/ai.jpg',
    'ph-3': 'assets/images/banners/lawyers.jpg',
  };

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    final base = await super.messages(roomId);
    final now = DateTime.now().toUtc();
    final other = base.firstWhere((m) => m.senderId != me, orElse: () => base.first).senderId;
    SecureMessage photo(String id, String from, int ago, {String caption = ''}) => SecureMessage.fromJson({
      'id': id,
      'sender_user_id': from,
      'message_type': 'file',
      'content': caption,
      'created_at': now.subtract(Duration(minutes: ago)).toIso8601String(),
      'meta': {
        'file_name': 'IMG_${id.toUpperCase()}.jpg',
        'mime_type': 'image/jpeg',
        'size': _bytes(_shots[id]!).length,
        'download_url': '/preview/$id.jpg',
      },
    });
    return [
      ...base,
      photo('ph-1', other, 6),
      photo('ph-2', me, 4),
      photo('ph-3', me, 2, caption: "Shartnomaning birinchi sahifasi, imzo joyi pastda"),
    ];
  }

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async {
    final path = _shots[messageId];
    if (path == null) return super.download(roomId, messageId);
    return DownloadedFile(bytes: _bytes(path), fileName: '$messageId.jpg', contentType: 'image/jpeg');
  }
}

List<Override> _overrides({GalleryAccess access = GalleryAccess.full}) => [
  ...basePreviewOverrides(),
  chatSocketFactoryProvider.overrideWith(
    (ref) => PreviewChatSocketFactory(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
  ),
  chatRepositoryProvider.overrideWith(
    (ref) => _PhotoRepo(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
  ),
  chatGalleryProvider.overrideWithValue(_Gallery(access)),
];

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

void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}

/// Rasmlar haqiqiy vaqtda yechiladi — bir necha marta kutib, keyin kadr.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 120));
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

Future<void> _open(WidgetTester tester, String name, {bool dark = false, List<Override>? overrides}) async {
  _iphone(tester);
  final router = _router(Routes.clientChat(chatPreviewRoomId));
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: overrides ?? _overrides(),
    dark: dark,
    size: const Size(393, 852),
  );
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });
  final l = lookupAppLocalizations(const Locale('uz'));

  for (final dark in [false, true]) {
    testWidgets('photos in the room — Telegram style${dark ? ' (dark)' : ''}', (tester) async {
      await _open(tester, 'chat_photos_room${dark ? '_dark' : ''}', dark: dark);
      await _capture(tester, 'chat_photos_room${dark ? '_dark' : ''}');
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final dark in [false, true]) {
    testWidgets('header → Telegram profile; scrolled to the shared files${dark ? ' (dark)' : ''}', (tester) async {
      final s = dark ? '_dark' : '';
      await _open(tester, 'chat_profile_base', dark: dark);
      File('build/previews/chat_profile_base.png').deleteSync();
      await tester.tap(find.byKey(const ValueKey('chat-header-open')));
      await _capture(tester, 'chat_profile$s');
      if (!dark) {
        await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -420));
        await _capture(tester, 'chat_profile_scrolled');
        await tester.tap(find.text(l.chatSharedFiles));
        await _capture(tester, 'chat_profile_files');
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('search in the chat: field on top, "1 / N" and arrows below', (tester) async {
    await _open(tester, 'chat_search_base');
    File('build/previews/chat_search_base.png').deleteSync();
    await tester.tap(find.byTooltip(l.chatToolsMenu));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.tap(find.text(l.commonSearch));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.enterText(find.byKey(const ValueKey('chat-search-field')), 'shartnoma');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await _capture(tester, 'chat_search');
    // Topilgan xabarning yoritilishi (1,2 s) tugasin.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('📎 sheet: gallery grid, three picked, dark', (tester) async {
    await _open(tester, 'chat_attach_base');
    File('build/previews/chat_attach_base.png').deleteSync();
    await tester.tap(find.byTooltip(l.chatAttach));
    await _capture(tester, 'chat_attach_sheet');
    for (final id in [_photos[0], _photos[1], _photos[3]]) {
      await tester.tap(find.byKey(ValueKey('attach-$id')));
      await tester.pump(const Duration(milliseconds: 250));
    }
    await _capture(tester, 'chat_attach_sheet_picked');
    await tester.pumpWidget(const SizedBox());

    await _open(tester, 'chat_attach_base', dark: true);
    File('build/previews/chat_attach_base.png').deleteSync();
    await tester.tap(find.byTooltip(l.chatAttach));
    await _capture(tester, 'chat_attach_sheet_dark');
    await tester.pumpWidget(const SizedBox());

    await _open(tester, 'chat_attach_base', overrides: _overrides(access: GalleryAccess.unsupported));
    File('build/previews/chat_attach_base.png').deleteSync();
    await tester.tap(find.byTooltip(l.chatAttach));
    await _capture(tester, 'chat_attach_sheet_android');
    await tester.pumpWidget(const SizedBox());
  });
}
