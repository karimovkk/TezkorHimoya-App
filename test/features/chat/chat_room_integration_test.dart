// Chat ekrani (integratsiyadan keyin, w2-chat): yozish qatorida mikrofon →
// ovozli xabar javob iqtibosi bilan yuboriladi va pufakda pleer; sarlavhada
// "⋮" (avtomatik o'chirish, chatni o'chirish); "+" oynasida Kamera;
// "Pastga" — "N ta yangi"; javob qatori bosilsa — asl xabarga.
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_recorder_bar.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_menu.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_reply_strip.dart';

import '../../core/voice_note/fake_voice_platform.dart';
import '../../helpers/app_harness.dart';
import 'chat_attach_menu_test.dart' show FakeCamera, FakeDocPicker;
import 'chat_fakes.dart';

class _Repo extends FakeChatRepository {
  final uploads = <({String fileName, String messageType, String replyToId})>[];

  @override
  Future<SecureMessage> upload(
    String roomId, {
    required String path,
    required String fileName,
    String messageType = 'file',
    String caption = '',
    String replyToId = '',
  }) async {
    uploads.add((fileName: fileName, messageType: messageType, replyToId: replyToId));
    return SecureMessage.fromJson({
      'id': 'srv-${uploads.length}',
      'sender_user_id': 'me',
      'message_type': messageType,
      'content': '',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'meta': {'file_name': fileName, 'size': 2048, if (replyToId.isNotEmpty) 'reply_to_message_id': replyToId},
    });
  }
}

void main() {
  late FakeVoicePlatform platform;
  late _Repo repo;
  late FakeWs ws;
  late Directory root;

  setUp(() {
    platform = FakeVoicePlatform();
    ws = FakeWs();
    root = Directory.systemTemp.createTempSync('chat_room_integration');
    Directory('${root.path}/voice_notes').createSync();
    final now = DateTime.now().toUtc();
    repo = _Repo()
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
        SecureMessage.fromJson({
          'id': 'h1',
          'sender_user_id': 'u2',
          'content': 'Pasport nusxasini yuboring',
          'created_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
        }),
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

  testWidgets('reply → microphone → send: a voice note with the quote, played in the bubble', (tester) async {
    await tester.pumpWidget(appHarness(const ChatRoomScreen(roomId: 'r1'), overrides: overrides()));
    await settle(tester);
    // Javob: xabarni bosib turish → "Javob berish".
    await tester.longPress(find.text('Pasport nusxasini yuboring'));
    await settle(tester);
    await tester.tap(find.text('Javob berish'));
    await settle(tester);
    expect(find.byType(ChatReplyStrip), findsOneWidget);
    // Matn bo'sh — mikrofon.
    await tester.tap(find.byTooltip('Ovozli xabar yozish'));
    await settle(tester, 4);
    expect(find.byType(VoiceNoteRecorderBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.descendant(of: find.byType(VoiceNoteRecorderBar), matching: find.byTooltip('Yuborish')));
    await settle(tester);
    expect(repo.uploads.single.messageType, 'voice');
    expect(repo.uploads.single.fileName, matches(RegExp(r'^voice-\d+\.m4a$')));
    expect(repo.uploads.single.replyToId, 'h1');
    expect(find.byType(ChatReplyStrip), findsNothing, reason: 'the quote went with the note');
    expect(find.byType(VoiceNotePlayerView), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget, reason: 'the text row is back');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('header "⋮" and the "+" sheet carry the new items', (tester) async {
    await tester.pumpWidget(appHarness(const ChatRoomScreen(roomId: 'r1'), overrides: overrides()));
    await settle(tester);
    await tester.tap(find.byTooltip('Chat amallari'));
    await settle(tester);
    expect(find.text("Avtomatik o'chirish"), findsOneWidget);
    expect(find.text("Chatni o'chirish"), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await tester.tap(find.byTooltip('Fayl biriktirish'));
    await settle(tester);
    // 📎 — Telegram'dagidek: birinchi katak Kamera, pastda Galereya · Fayl · Skaner.
    for (final row in ['Kamera', 'Galereya', 'Fayl', 'Skaner']) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scrolled up: new messages from the other side show "N ta yangi"', (tester) async {
    final start = DateTime.now().toUtc().subtract(const Duration(hours: 2));
    repo.history = [
      for (var i = 0; i < 40; i++)
        SecureMessage.fromJson({
          'id': 'h$i',
          'sender_user_id': i.isEven ? 'u2' : 'me',
          'content': 'Xabar $i: shartnoma bandlari va muddatlar haqida',
          'created_at': start.add(Duration(minutes: i)).toIso8601String(),
        }),
    ];
    await tester.pumpWidget(appHarness(const ChatRoomScreen(roomId: 'r1'), overrides: overrides()));
    await settle(tester);
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(600);
    await settle(tester, 4);
    for (var i = 0; i < 2; i++) {
      ws.frames.add({
        'id': 'n$i',
        'sender_user_id': 'u2',
        'content': 'Yangi $i',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    await settle(tester, 3);
    expect(find.text('2 ta yangi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
