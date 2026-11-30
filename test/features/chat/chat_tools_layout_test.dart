// Chat vositalari joylashuvi haqiqiy shriftlar bilan: 320 / 375 / 393 / 430 pt
// × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 × yorug' / qorong'i.
// Ovozli pufakchalar (o'zim — iqtibos bilan, suhbatdosh), javob qatori,
// navbatdagi rasm, "↓ N ta yangi", mikrofonli yozish qatori; "⋮" oynasi,
// avtomatik o'chirish muddatlari, "Chatni o'chirasizmi?" va "+" oynasi —
// hech narsa toshmaydi, "…" bilan kesilmaydi, bosish joylari ≥ 48 pt.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/picked_chat_file.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_menu.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_composer.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_down_button.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_pending_files.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_reply_strip.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_menu.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../../core/voice_note/fake_voice_platform.dart';
import '../../core/voice_note/voice_harness.dart';
import 'chat_attach_menu_test.dart' show FakeCamera, FakeDocPicker;
import 'chat_fakes.dart';

class _Repo extends FakeChatRepository {
  @override
  Future<DownloadedFile> download(String roomId, String messageId) async =>
      const DownloadedFile(bytes: [1, 2, 3], fileName: 'voice-1.m4a');
}

const widths = [320.0, 375.0, 393.0, 430.0];
const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const scales = [1.0, 1.3, 2.0];

void main() {
  setUpAll(loadPreviewFonts);
  late FakeVoicePlatform platform;
  late _Repo repo;
  late FakeWs ws;
  late Directory dir;
  final text = TextEditingController();

  setUp(() {
    platform = FakeVoicePlatform()..probeDuration = const Duration(minutes: 9, seconds: 59);
    repo = _Repo()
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
    ws = FakeWs();
    dir = Directory.systemTemp.createTempSync('chat_tools_layout');
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  List<Override> overrides() => [
    ...voiceOverrides(platform),
    badgesProvider.overrideWith(FakeBadges.new),
    userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
    chatRepositoryProvider.overrideWithValue(repo),
    chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
    chatCameraProvider.overrideWithValue(FakeCamera()),
    docPickerProvider.overrideWithValue(FakeDocPicker()),
  ];

  MessageEntry voice(String id, String from, {bool quote = false}) => MessageEntry(
    key: id,
    order: 0,
    message: SecureMessage.fromJson({
      'id': id,
      'sender_user_id': from,
      'message_type': 'voice',
      'content': '',
      'created_at': '2026-11-23T09:41:00Z',
      'meta': {'file_name': 'voice-1.m4a', 'size': 3},
      if (quote) 'reply_to': {'id': 'h1', 'sender_user_id': 'u2', 'content': 'Pasport nusxasini ham yuboring'},
    }),
  );

  Future<void> settle(WidgetTester tester, [int n = 5]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final dark in [false, true]) {
    testWidgets('bubbles, reply strip, tray, "N ta yangi" and the composer fit${dark ? ' (dark)' : ''}', (
      tester,
    ) async {
      final photo = File('${dir.path}/p.jpg')..writeAsBytesSync([0]);
      for (final width in widths) {
        for (final lang in langs) {
          for (final scale in scales) {
            final where = '$width pt · $lang · ×$scale';
            await pumpVoice(
              tester,
              Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            ChatMessageBubble(
                              roomId: 'r1',
                              entry: voice('v1', 'me', quote: true),
                              mine: true,
                              quoteName: 'Dilnoza Rahimova',
                              quoteText: 'Pasport nusxasini ham yuboring',
                            ),
                            ChatMessageBubble(roomId: 'r1', entry: voice('v2', 'u2'), mine: false),
                          ],
                        ),
                        PositionedDirectional(
                          end: 16,
                          bottom: 12,
                          child: ChatDownButton(roomId: 'r1', visible: true, onPressed: () {}),
                        ),
                      ],
                    ),
                  ),
                  ChatReplyStrip(
                    title: 'Dilnoza Rahimova ga javob',
                    text: 'Ovozli xabar',
                    onCancel: () {},
                    onTap: () {},
                  ),
                  ChatPendingFiles(
                    files: [
                      PickedChatFile(path: photo.path, name: 'photo-1732101112000.jpg', size: 2457600, temp: true),
                    ],
                    onRemove: (_) {},
                    onClear: () {},
                  ),
                  ChatComposer(
                    controller: text,
                    hint: 'Xabar',
                    hasFiles: false,
                    onAttach: () {},
                    onSend: () {},
                    onVoiceNote: (_) {},
                  ),
                ],
              ),
              overrides: overrides(),
              width: width,
              height: 820,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            await settle(tester, 3);
            // Tugma chiqqandan keyin suhbatdoshdan 12 ta xabar — kapsula "12 ta yangi".
            for (var i = 0; i < 12; i++) {
              ws.frames.add({
                'id': 'n$i',
                'sender_user_id': 'u2',
                'content': 'x',
                'created_at': '2026-11-23T10:00:00Z',
              });
            }
            await settle(tester, 2);
            expect(find.byKey(const ValueKey('chat-down-new')), findsOneWidget, reason: where);
            expectWhole(tester, where);
            if (scale == 1.0 && (lang == 'uz' || lang == 'ru')) await expectTargets(tester, where);
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });

    testWidgets('"⋮", auto-delete options, delete confirm and "+" sheets fit${dark ? ' (dark)' : ''}', (tester) async {
      for (final width in widths) {
        for (final lang in langs) {
          for (final scale in scales) {
            final where = '$width pt · $lang · ×$scale';
            await pumpVoice(
              tester,
              Builder(
                builder: (context) => Scaffold(
                  appBar: AppBar(
                    title: const Text('Chat'),
                    actions: const [ChatRoomMenuButton(roomId: 'r1')],
                  ),
                  body: const SizedBox.expand(),
                ),
              ),
              overrides: overrides(),
              width: width,
              height: 820,
              lang: lang,
              scale: scale,
              dark: dark,
              bare: true,
            );
            await settle(tester, 2);
            final menu = find.byKey(const ValueKey('chat-room-menu'));
            // "⋮" oynasi.
            await tester.tap(menu);
            await settle(tester);
            expectWhole(tester, '$where · menu');
            // Muddatlar.
            await tester.tap(find.byIcon(AppIcons.timer).last);
            await settle(tester);
            expectWhole(tester, '$where · ttl');
            if (scale == 1.0 && lang == 'uz') await expectTargets(tester, '$where · ttl');
            await tester.tapAt(const Offset(8, 60));
            await settle(tester);
            // O'chirish tasdig'i.
            await tester.tap(menu);
            await settle(tester);
            await tester.tap(find.byIcon(AppIcons.delete).last);
            await settle(tester);
            expectWhole(tester, '$where · delete');
            if (scale == 1.0 && lang == 'uz') await expectTargets(tester, '$where · delete');
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });
  }

  testWidgets('"+" sheet with every row fits (320–430 × 4 languages × ×1/×2)', (tester) async {
    for (final width in widths) {
      for (final lang in langs) {
        for (final scale in [1.0, 2.0]) {
          final where = '$width pt · $lang · ×$scale';
          await pumpVoice(
            tester,
            Builder(
              builder: (context) => Consumer(
                builder: (context, ref, _) => Center(
                  child: TextButton(
                    onPressed: () => pickChatAttachments(context, ref, docAsk: (id: 'c-1', name: 'Aziz Karimov')),
                    child: const Text('plus'),
                  ),
                ),
              ),
            ),
            overrides: overrides(),
            width: width,
            height: 820,
            lang: lang,
            scale: scale,
          );
          await tester.tap(find.text('plus'));
          await settle(tester);
          expectWhole(tester, where);
          if (scale == 1.0) await expectTargets(tester, where);
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });
}
