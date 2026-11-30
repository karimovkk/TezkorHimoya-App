// Yozish qatori: matn bo'sh bo'lsa mikrofon ("Ovozli xabar yozish"), matn
// yoki fayl bo'lsa — "Yuborish"; mikrofon — yozish paneli; ruxsat rad
// etilsa — "Sozlamalarni ochish" oynasi; qo'ng'iroq paytida — qisqa xabar;
// [onVoiceNote] berilmasa — avvalgidek (mikrofon yo'q).
// "Pastga" tugmasi: chiqqandan keyin suhbatdoshdan kelganlar — "N ta yangi".
// Pufakchadagi ovozli xabar: davomiylik, o'ynatish, o'z yuborilayotgan
// ovozi telefondagi faylidan.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_recorder_bar.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/picked_chat_file.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_composer.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_down_button.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../core/voice_note/fake_voice_platform.dart';
import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

class _VoiceRepo extends FakeChatRepository {
  final downloads = <String>[];

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async {
    downloads.add(messageId);
    return const DownloadedFile(bytes: [1, 2, 3], fileName: 'voice-1.m4a', contentType: 'audio/mp4');
  }
}

void main() {
  late FakeVoicePlatform platform;
  late Directory root;
  late _VoiceRepo repo;
  late FakeWs ws;

  setUp(() {
    platform = FakeVoicePlatform();
    root = Directory.systemTemp.createTempSync('chat_composer_voice');
    Directory('${root.path}/voice_notes').createSync();
    repo = _VoiceRepo();
    ws = FakeWs();
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  List<Override> overrides({FakeActiveCall Function()? call}) => [
    ...voiceOverrides(platform, call: call),
    voiceNoteDirProvider.overrideWithValue(() async => Directory('${root.path}/voice_notes')),
    // Sessiya — voiceOverrides ichida (kirgan mijoz `me`).
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
  ];

  Future<void> settle(WidgetTester tester, [int frames = 6]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('composer', () {
    late TextEditingController text;
    final sent = <VoiceNoteFile>[];
    setUp(() {
      text = TextEditingController();
      sent.clear();
    });

    Future<void> pump(WidgetTester tester, {bool voice = true, FakeActiveCall Function()? call}) async {
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ChatComposer(
                controller: text,
                hint: 'Xabar yozing',
                hasFiles: false,
                onAttach: () {},
                onSend: () {},
                onVoiceNote: voice ? sent.add : null,
              ),
            ),
          ),
          overrides: overrides(call: call),
        ),
      );
      await tester.pump();
    }

    testWidgets('empty → microphone; typing → send', (tester) async {
      await pump(tester);
      expect(find.byTooltip('Ovozli xabar yozish'), findsOneWidget);
      expect(find.byTooltip('Yuborish'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Salom');
      await settle(tester, 5);
      expect(find.byTooltip('Yuborish'), findsOneWidget);
      expect(find.byTooltip('Ovozli xabar yozish'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('without onVoiceNote: the old composer — a disabled send, no microphone', (tester) async {
      await pump(tester, voice: false);
      expect(find.byTooltip('Ovozli xabar yozish'), findsNothing);
      final send = tester.widget<IconButton>(
        find.ancestor(of: find.byTooltip('Yuborish'), matching: find.byType(IconButton)).first,
      );
      expect(send.onPressed, isNull);
      await tester.pumpWidget(const SizedBox());
    });

    // Telegram'dagidek bosib turish (2026-11-26).
    Future<TestGesture> hold(WidgetTester tester) async {
      final g = await tester.startGesture(tester.getCenter(find.byTooltip('Ovozli xabar yozish')));
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester, 4);
      return g;
    }

    testWidgets('hold: recording strip and big circle; release sends', (tester) async {
      await pump(tester);
      final g = await hold(tester);
      expect(find.text('Bekor qilish uchun suring'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await g.up();
      await settle(tester, 4);
      expect(sent, hasLength(1));
      expect(find.byType(TextField), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('hold → slide left cancels: nothing is sent', (tester) async {
      await pump(tester);
      final g = await hold(tester);
      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle(tester, 4);
      expect(sent, isEmpty);
      expect(find.byType(TextField), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('hold → slide up locks: the panel stays after release', (tester) async {
      await pump(tester);
      final g = await hold(tester);
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(0, -15));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle(tester, 4);
      expect(sent, isEmpty);
      expect(find.byType(VoiceNoteRecorderBar), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('microphone → the recording panel replaces the row → send hands the note to the chat', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Ovozli xabar yozish'));
      await settle(tester, 6);
      expect(find.byType(VoiceNoteRecorderBar), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byTooltip('Yuborish'));
      await settle(tester, 3);
      expect(sent.single.duration, greaterThanOrEqualTo(const Duration(seconds: 2)));
      expect(find.byType(TextField), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('microphone denied → "Mikrofonga ruxsat yo\'q" → "Sozlamalarni ochish"', (tester) async {
      platform
        ..permission = VoiceMicPermission.undetermined
        ..requestAnswer = VoiceMicPermission.denied;
      await pump(tester);
      await tester.tap(find.byTooltip('Ovozli xabar yozish'));
      await settle(tester);
      expect(find.text("Mikrofonga ruxsat yo'q"), findsOneWidget);
      expect(find.byType(VoiceNoteRecorderBar), findsNothing);
      await tester.tap(find.text('Sozlamalarni ochish'));
      await settle(tester);
      expect(platform.settingsOpened, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('during a call: nothing opens, a short note', (tester) async {
      await pump(tester, call: () => FakeActiveCall(fakeCall()));
      await tester.tap(find.byTooltip('Ovozli xabar yozish'));
      await settle(tester, 3);
      expect(find.text("Qo'ng'iroq paytida ovozli xabar yozib bo'lmaydi"), findsOneWidget);
      expect(find.byType(VoiceNoteRecorderBar), findsNothing);
      expect(platform.calls, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('down button', () {
    Future<ProviderContainer> pump(WidgetTester tester, ValueNotifier<bool> visible) async {
      repo
        ..roomList = [
          SecureRoom.fromJson({'id': 'r1', 'status': 'active'}),
        ]
        ..history = [
          SecureMessage.fromJson({
            'id': 'h1',
            'sender_user_id': 'u2',
            'content': 'a',
            'created_at': '2026-11-23T09:00:00Z',
          }),
        ];
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (_, v, _) => ChatDownButton(roomId: 'r1', visible: v, onPressed: () {}),
              ),
            ),
          ),
          overrides: overrides(),
        ),
      );
      await settle(tester);
      final c = ProviderScope.containerOf(tester.element(find.byType(ChatDownButton)));
      c.listen(chatRoomProvider('r1'), (_, _) {});
      await settle(tester);
      return c;
    }

    void incoming(String id, {String from = 'u2', String type = 'text'}) => ws.frames.add({
      'id': id,
      'sender_user_id': from,
      'content': 'yangi $id',
      'message_type': type,
      'created_at': '2026-11-23T10:00:00Z',
    });

    testWidgets('counts the other side\'s messages since it appeared — not mine, not notices', (tester) async {
      final visible = ValueNotifier(false);
      await pump(tester, visible);
      incoming('before');
      await settle(tester, 2);
      visible.value = true;
      await settle(tester, 2);
      expect(find.byTooltip("So'nggi xabarlar"), findsOneWidget, reason: 'no count yet — a round arrow');
      incoming('n1');
      incoming('n2');
      incoming('mine', from: 'me');
      incoming('sys', type: 'system');
      await settle(tester, 2);
      expect(find.text('2 ta yangi'), findsOneWidget);
      visible.value = false;
      await settle(tester, 2);
      visible.value = true;
      await settle(tester, 2);
      expect(find.textContaining('ta yangi'), findsNothing, reason: 'back at the bottom resets the count');
      await tester.pumpWidget(const SizedBox());
    });

    test('unseen(): pure rule', () {
      MessageEntry e(String id, String from, {String type = 'text'}) => MessageEntry(
        key: id,
        order: 0,
        message: SecureMessage.fromJson({'id': id, 'sender_user_id': from, 'message_type': type, 'content': 'x'}),
      );
      final entries = [
        e('a', 'u2'),
        e('b', 'u2'),
        e('c', 'me'),
        e('d', 'u2', type: 'result'),
        e('r', 'u2', type: 'reaction'),
      ];
      expect(ChatDownButton.unseen(entries, {'a'}, 'me'), 1);
      expect(ChatDownButton.unseen(entries, {}, 'me'), 2);
    });
  });

  group('voice bubble', () {
    MessageEntry voice(
      String id, {
      String sender = 'u2',
      ChatSendState state = ChatSendState.sent,
      PickedChatFile? local,
    }) => MessageEntry(
      key: id,
      order: 0,
      state: state,
      localFile: local,
      message: SecureMessage.fromJson({
        'id': id,
        'sender_user_id': sender,
        'message_type': 'voice',
        'content': '',
        'created_at': '2026-11-23T09:41:00Z',
        'meta': {'file_name': 'voice-1.m4a', 'size': 3},
      }),
    );

    testWidgets('a received note: fetched once with the token, its length shown, plays in the bubble', (tester) async {
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: ChatMessageBubble(roomId: 'r1', entry: voice('v1'), mine: false),
          ),
          overrides: overrides(),
        ),
      );
      await settle(tester, 4);
      expect(repo.downloads, ['v1']);
      expect(find.text('0:42'), findsOneWidget, reason: 'probed duration');
      expect(find.text('Ovozli xabar'), findsNothing, reason: 'a player, not a file card');
      await tester.tap(find.byTooltip('Tinglash'));
      await settle(tester, 2);
      expect(platform.count('load'), 1);
      expect(platform.played, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('my note still uploading plays from the phone file (nothing downloaded)', (tester) async {
      final f = File('${root.path}/voice_notes/voice-9.m4a')..writeAsBytesSync([5, 6, 7]);
      final local = PickedChatFile(
        path: f.path,
        name: 'voice-9.m4a',
        size: 3,
        messageType: 'voice',
        duration: const Duration(seconds: 12),
        temp: true,
      );
      await tester.pumpWidget(
        appHarness(
          Scaffold(
            body: ChatMessageBubble(
              roomId: 'r1',
              entry: voice('tmp-1', sender: 'me', state: ChatSendState.pending, local: local),
              mine: true,
            ),
          ),
          overrides: overrides(),
        ),
      );
      await settle(tester, 3);
      expect(find.text('0:12'), findsOneWidget);
      expect(find.byType(VoiceNotePlayerView), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Tinglash'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await settle(tester, 2);
      expect(platform.loaded.single, [5, 6, 7]);
      expect(repo.downloads, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
