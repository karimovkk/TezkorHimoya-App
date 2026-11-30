// Suhbatdosh profili — Telegram'dagidek (2026-11-28, egasi): sarlavha bosilsa — katta avatar, ism, holat,
// Qo'ng'iroq · Ovozsiz · Qidirish · Yana, ma'lumot kartasi va xonadagi Media · Fayllar · Ovozli (bo'sh bo'limlar
// yo'q). "Qidirish" — chat ichida qidiruv: maydon, "1 / 2", ▲ eskiroq, ▼ yangiroq, "Bekor qilish".
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_local.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_shared.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_peer_profile_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_menu.dart';

import '../../core/voice_note/fake_voice_platform.dart';
import '../../helpers/app_harness.dart';
import 'chat_attach_menu_test.dart' show FakeCamera, FakeDocPicker;
import 'chat_fakes.dart';

SecureMessage _msg(
  String id,
  String from,
  int minutesAgo, {
  String text = '',
  String type = 'text',
  Map<String, dynamic>? meta,
}) => SecureMessage.fromJson({
  'id': id,
  'sender_user_id': from,
  'message_type': type,
  'content': text,
  'created_at': DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)).toIso8601String(),
  'meta': ?meta,
});

MessageEntry _entry(SecureMessage m, {ChatSendState state = ChatSendState.sent}) =>
    MessageEntry(key: m.id, order: 0, state: state, message: m);

void main() {
  group('shared media and search (logic)', () {
    final photo = _msg(
      'p1',
      'u2',
      30,
      type: 'file',
      meta: {'file_name': 'photo-1732000000000.jpg', 'mime_type': 'image/jpeg'},
    );
    final photo2 = _msg('p2', 'me', 10, type: 'file', meta: {'file_name': 'shartnoma.png', 'mime_type': 'image/png'});
    final pdf = _msg('f1', 'u2', 20, type: 'file', meta: {'file_name': 'Ijara shartnomasi.pdf', 'size': 48213});
    final voice = _msg('v1', 'me', 15, type: 'voice', meta: {'file_name': 'voice-1.m4a'});
    final text = _msg('t1', 'u2', 5, text: 'Shartnomani ko\'rib chiqdim');
    final text2 = _msg('t2', 'me', 2, text: 'Rahmat, shartnoma bo\'yicha savolim bor');

    test('media / files / voice, newest first; pending, hidden and deleted are left out', () {
      final shared = ChatShared.from(
        [
          _entry(photo),
          _entry(photo2),
          _entry(pdf),
          _entry(voice),
          _entry(text),
          _entry(
            _msg('x1', 'me', 1, type: 'file', meta: {'file_name': 'a.jpg'}),
            state: ChatSendState.pending,
          ),
          _entry(_msg('d1', 'u2', 3, type: 'file', meta: {'file_name': 'b.pdf'}).copyWith(isDeleted: true)),
          _entry(_msg('h1', 'u2', 4, type: 'file', meta: {'file_name': 'c.pdf'})),
        ],
        hidden: {'h1'},
      );
      expect(shared.media.map((e) => e.message.id), ['p2', 'p1']);
      expect(shared.files.map((e) => e.message.id), ['f1']);
      expect(shared.voice.map((e) => e.message.id), ['v1']);
      expect(shared.kinds, [ChatSharedKind.media, ChatSharedKind.files, ChatSharedKind.voice]);
      expect(ChatShared.from([_entry(text)]).kinds, isEmpty, reason: 'empty sections are not offered');
    });

    test('search: text and readable file names, any case, newest first; under 2 letters — nothing', () {
      final all = [_entry(photo2), _entry(pdf), _entry(text), _entry(text2), _entry(photo)];
      expect(chatSearchHits(all, 'SHARTNOMA'), ['t2', 't1', 'p2', 'f1']);
      expect(chatSearchHits(all, 'photo'), isEmpty, reason: 'machine names (photo-1732….jpg) are not searched');
      expect(chatSearchHits(all, 's'), isEmpty);
      expect(chatSearchHits(all, 'shartnoma', hidden: {'t2'}), ['t1', 'p2', 'f1']);
    });
  });

  group('in the room', () {
    late FakeVoicePlatform platform;
    late FakeChatRepository repo;
    late FakeWs ws;
    late Directory root;

    setUp(() {
      platform = FakeVoicePlatform();
      ws = FakeWs();
      root = Directory.systemTemp.createTempSync('chat_profile');
      Directory('${root.path}/voice_notes').createSync();
      repo = FakeChatRepository()
        ..roomList = [
          SecureRoom.fromJson({
            'id': 'r1',
            'status': 'active',
            'participants': [
              {'user_id': 'me', 'name': 'Men', 'role': 'client'},
              {'user_id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
            ],
          }),
        ]
        ..history = [
          _msg('h1', 'u2', 50, text: 'Shartnoma loyihasini yubordim'),
          _msg('h2', 'u2', 40, type: 'file', meta: {'file_name': 'Ijara shartnomasi.pdf', 'size': 48213}),
          _msg('h3', 'me', 30, text: 'Rahmat, shartnoma bo\'yicha savolim bor'),
          _msg('h4', 'u2', 20, text: 'Ertaga gaplashamiz'),
        ];
    });
    tearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    List<Override> overrides() => [
      ...voiceOverrides(platform),
      voiceNoteDirProvider.overrideWithValue(() async => Directory('${root.path}/voice_notes')),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
      chatCameraProvider.overrideWithValue(FakeCamera()),
      docPickerProvider.overrideWithValue(FakeDocPicker()),
    ];

    Future<void> settle(WidgetTester tester, [int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openRoom(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appHarness(const ChatRoomScreen(roomId: 'r1'), overrides: overrides()));
      await settle(tester);
    }

    testWidgets('header → Telegram profile: avatar, name, tiles, info card, Fayllar; back to the chat', (tester) async {
      await openRoom(tester);
      await tester.tap(find.byKey(const ValueKey('chat-header-open')));
      await settle(tester);
      expect(find.byType(ChatPeerProfileScreen), findsOneWidget);
      expect(find.text('Dilnoza Rahimova'), findsWidgets);
      for (final key in [
        ChatPeerProfileScreen.muteKey,
        ChatPeerProfileScreen.searchKey,
        ChatPeerProfileScreen.moreKey,
      ]) {
        expect(find.byKey(key), findsOneWidget);
      }
      // Onlayn holati noma'lum — ism ostida "Advokat" (kartada takrorlanmaydi); xavfsizlik; mijozga — "Profilni ko'rish".
      expect(find.text('Advokat'), findsOneWidget);
      expect(find.text('Tezkor Himoya himoyasida'), findsOneWidget);
      expect(find.text("Profilni ko'rish"), findsOneWidget);
      // Xonada faqat fayl bor — bitta bo'lim "Fayllar", unda shartnoma.
      expect(find.text('Media'), findsNothing);
      expect(find.text('Ovozli'), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await settle(tester, 4);
      expect(find.text('Ijara shartnomasi.pdf'), findsWidgets);
      // Tugmalar tegishli o'lchamda.
      expect(tester.getSize(find.byKey(ChatPeerProfileScreen.searchKey)).height, greaterThanOrEqualTo(48));
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.byType(ChatPeerProfileScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Ovozsiz → period sheet → muted (tile now says Ovozli); again → unmuted', (tester) async {
      await openRoom(tester);
      await tester.tap(find.byKey(const ValueKey('chat-header-open')));
      await settle(tester);
      await tester.tap(find.byKey(ChatPeerProfileScreen.muteKey));
      await settle(tester);
      await tester.tap(find.text('1 soatga'));
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(ChatPeerProfileScreen)));
      expect(container.read(chatLocalProvider).isMuted('r1', DateTime.now()), isTrue);
      expect(find.descendant(of: find.byKey(ChatPeerProfileScreen.muteKey), matching: find.text('Ovozli')), findsOne);
      await tester.tap(find.byKey(ChatPeerProfileScreen.muteKey));
      await settle(tester);
      expect(container.read(chatLocalProvider).isMuted('r1', DateTime.now()), isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Qidirish → search in the chat: "1 / 2", ▲ to the older one, Bekor qilish → the header', (
      tester,
    ) async {
      await openRoom(tester);
      await tester.tap(find.byKey(const ValueKey('chat-header-open')));
      await settle(tester);
      await tester.tap(find.byKey(ChatPeerProfileScreen.searchKey));
      await settle(tester);
      expect(find.byType(ChatPeerProfileScreen), findsNothing);
      expect(find.byKey(const ValueKey('chat-search-field')), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('chat-search-field')), 'shartnoma');
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(find.text('1 / 3'), findsOneWidget, reason: 'two messages and the readable file name');
      await tester.tap(find.byKey(const ValueKey('chat-search-older')));
      await settle(tester);
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-search-newer')));
      await settle(tester);
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('chat-search-field')), 'qwerty');
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(find.text('Topilmadi'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-search-cancel')));
      await settle(tester);
      expect(find.byKey(const ValueKey('chat-search-field')), findsNothing);
      expect(find.byKey(const ValueKey('chat-header-open')), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget, reason: 'the composer is back');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('"⋮" also starts the search', (tester) async {
      await openRoom(tester);
      await tester.tap(find.byTooltip('Chat amallari'));
      await settle(tester);
      await tester.tap(find.text('Qidirish'));
      await settle(tester);
      expect(find.byKey(const ValueKey('chat-search-field')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    for (final width in [320.0, 430.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('profile fits at $width pt × $scale (no overflow, names whole)', (tester) async {
          tester.view.physicalSize = Size(width, 820);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            appHarness(
              MediaQuery(
                data: MediaQueryData(size: Size(width, 820), textScaler: TextScaler.linear(scale)),
                child: const ChatPeerProfileScreen(
                  args: ChatPeerProfileArgs(
                    roomId: 'r1',
                    name: 'Dilnoza Abdurahmonova-Rahimova',
                    peerId: 'u2',
                    role: 'advokat',
                    audio: true,
                    video: true,
                    orderLabel: 'Ijara shartnomasini tekshirish · ISH #MP-4821',
                    orderRoute: '/c/orders/o1',
                    peerRoute: '/c/lawyers/u2',
                    peerRouteLabel: "Profilni ko'rish",
                  ),
                ),
              ),
              overrides: overrides(),
            ),
          );
          await settle(tester);
          expect(tester.takeException(), isNull);
          expect(find.byKey(ChatPeerProfileScreen.callKey), findsOneWidget);
        });
      }
    }
  });
}
