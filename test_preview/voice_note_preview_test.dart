// Chat vositalari (2026-11-23, w2-chat): ovozli xabar (pufakdagi pleer, yozish
// paneli, pauza, eshitib ko'rish, 10 daqiqa, mikrofon ruxsati), "⋮"
// (avtomatik o'chirish, chatni o'chirish), "+" (kamera, skaner), iqtibosdan
// o'tish va "↓ N ta yangi".
//
// Chat ekrani (`chat_room_screen.dart`) hozir boshqa paketda: bu yerda u
// integratsiyadan keyingi ko'rinishda yig'iladi — sarlavha, tasma, "Pastga",
// javob qatori va yozish qatori aynan ekrandagi vidjetlar.
//
//   flutter test test_preview/voice_note_preview_test.dart
//   → build/previews/voice_note_*.png, chat_tools_*.png
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_recorder_bar.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_voice_clip.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_composer.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_down_button.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_reply_strip.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_header.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_menu.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_attach_menu.dart';

import '../test/core/voice_note/fake_voice_platform.dart';
import '../test/core/voice_note/voice_harness.dart' show FixedRecorder;
import '../test/features/chat/chat_attach_menu_test.dart' show FakeCamera, FakeDocPicker;
import 'fakes/base_fakes.dart';
import 'fakes/chat_fakes.dart';
import 'preview_harness.dart';

const _room = 'chat-voice-demo';

/// Jonli to'lqin ko'rinsin: ovoz balandligi to'lqinlanadi.
class _LivelyPlatform extends FakeVoicePlatform {
  int _i = 0;

  @override
  Future<VoiceRecStatus> recordingStatus() async {
    final s = await super.recordingStatus();
    _i++;
    final v = 0.25 + 0.6 * (0.5 + 0.5 * math.sin(_i * 0.9)) * (0.6 + 0.4 * math.sin(_i * 0.23));
    return VoiceRecStatus(elapsed: s.elapsed, level: v.clamp(0, 1).toDouble(), recording: s.recording);
  }
}

/// Advokat (men) va mijoz Aziz Karimov: matn, ovozli xabarlar, iqtibosli javob.
class _Repo extends PreviewChatRepository {
  _Repo({this.failUpload = false}) : super(me: 'u-seller');

  /// Internet yo'q: ovozli xabar "Yuborilmadi · Qayta yuborish".
  final bool failUpload;

  @override
  Future<SecureMessage> upload(
    String roomId, {
    required String path,
    required String fileName,
    String messageType = 'file',
    String caption = '',
    String replyToId = '',
  }) async {
    if (failUpload) throw ApiError.network();
    return super.upload(
      roomId,
      path: path,
      fileName: fileName,
      messageType: messageType,
      caption: caption,
      replyToId: replyToId,
    );
  }

  late final DateTime _at = DateTime.now().toUtc();

  @override
  Future<List<SecureRoom>> rooms() async => [
    SecureRoom.fromJson({
      'id': _room,
      'status': 'active',
      'order_id': 'ord-418',
      'client_user_id': 'u-client',
      'auto_delete_hours': 168,
      'participants': [
        {'user_id': 'u-seller', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
        {'user_id': 'u-client', 'name': 'Aziz Karimov', 'role': 'client'},
      ],
    }),
  ];

  @override
  Future<List<SecureMessage>> messages(String roomId) async {
    String ago(int m) => _at.subtract(Duration(minutes: m)).toIso8601String();
    Map<String, dynamic> voice(String id, String from, int m, {Map<String, dynamic>? reply}) => {
      'id': id,
      'sender_user_id': from,
      'message_type': 'voice',
      'content': '',
      'created_at': ago(m),
      'meta': {'file_name': 'voice-$id.m4a', 'size': 33000},
      'reply_to': ?reply,
    };
    final question = {
      'id': 'v-3',
      'sender_user_id': 'u-client',
      'sender': {'id': 'u-client', 'name': 'Aziz Karimov', 'role': 'client'},
      'content': "Pasport nusxasini qanday yuboray? Skaner yo'q.",
    };
    return [
      for (final raw in [
        {
          'id': 'v-1',
          'sender_user_id': 'u-client',
          'content': "Assalomu alaykum! Ijara shartnomasini ko'rib chiqdingizmi?",
          'created_at': ago(31),
        },
        voice('v-2', 'u-seller', 29),
        {...question, 'created_at': ago(12)},
        voice('v-4', 'u-client', 11),
        voice('v-5', 'u-seller', 4, reply: question),
      ])
        SecureMessage.fromJson(raw),
    ];
  }

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async =>
      DownloadedFile(bytes: [messageId.hashCode & 0xFF, 1, 2], fileName: 'voice-$messageId.m4a');

  /// Sozlama va o'chirish — tarmoqsiz "saqlandi".
  @override
  Future<void> setAutoDelete(String roomId, int hours) async {}

  @override
  Future<void> deleteRoom(String roomId) async {}
}

/// Integratsiyadan keyingi chat ekrani (sarlavha, tasma, "Pastga", javob, yozish).
class _ChatDemo extends ConsumerStatefulWidget {
  const _ChatDemo({this.down = false, this.reply = false});

  final bool down;
  final bool reply;

  @override
  ConsumerState<_ChatDemo> createState() => _ChatDemoState();
}

class _ChatDemoState extends ConsumerState<_ChatDemo> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final data = ref.watch(chatRoomProvider(_room)).value;
    final entries = data?.entries.whereType<MessageEntry>().toList() ?? const <MessageEntry>[];
    final byId = {for (final e in entries) e.message.id: e.message};
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const ChatRoomHeader(
          title: 'Aziz Karimov',
          subtitle: 'Mijoz · Himoyalangan',
          avatarName: 'Aziz Karimov',
        ),
        actions: [
          IconButton(
            onPressed: () {},
            style: IconButton.styleFrom(foregroundColor: cs.primary),
            icon: const Icon(AppIcons.call),
          ),
          IconButton(
            onPressed: () {},
            style: IconButton.styleFrom(foregroundColor: cs.primary),
            icon: const Icon(AppIcons.video),
          ),
          const ChatRoomMenuButton(roomId: _room),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final e = entries[entries.length - 1 - index];
                    final m = e.message;
                    final q = m.replyTo ?? (m.replyToId.isNotEmpty ? byId[m.replyToId]?.asReply() : null);
                    return ChatMessageBubble(
                      key: ValueKey(e.key),
                      roomId: _room,
                      entry: e,
                      mine: m.senderId == 'u-seller',
                      quoteName: q == null ? null : 'Aziz Karimov',
                      quoteText: q?.content,
                      onRetry: e.isFailed ? () => ref.read(chatRoomProvider(_room).notifier).retry(e.key) : null,
                      onDiscard: e.isFailed ? () => ref.read(chatRoomProvider(_room).notifier).discard(e.key) : null,
                    );
                  },
                ),
                PositionedDirectional(
                  end: 16,
                  bottom: 12,
                  child: ChatDownButton(roomId: _room, visible: widget.down, onPressed: () {}),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7))),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.reply)
                    ChatReplyStrip(
                      title: 'Aziz Karimov ga javob',
                      text: "Pasport nusxasini qanday yuboray? Skaner yo'q.",
                      onCancel: () {},
                      onTap: () {},
                    ),
                  ChatComposer(
                    controller: _text,
                    hint: 'Xabar yozing…',
                    hasFiles: false,
                    onAttach: () => pickChatAttachments(context, ref, docAsk: (id: 'u-client', name: 'Aziz Karimov')),
                    onSend: () {},
                    // Integratsiyadagidek: ovozli xabar xona orqali yuboriladi.
                    onVoiceNote: (note) => ref.read(chatRoomProvider(_room).notifier).sendVoice(note),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  late _LivelyPlatform platform;
  late Directory root;
  setUp(() {
    platform = _LivelyPlatform()..probeDuration = const Duration(seconds: 42);
    root = Directory.systemTemp.createTempSync('voice_preview');
    Directory('${root.path}/voice_notes').createSync();
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  List<Override> overrides({
    FakeDocPicker? picker,
    ChatSocketFactory? sockets,
    bool failUpload = false,
    List<Override> extra = const [],
  }) => [
    ...sellerBasePreviewOverrides(),
    voiceNotePlatformProvider.overrideWithValue(platform),
    voiceNoteDirProvider.overrideWithValue(() async => Directory('${root.path}/voice_notes')),
    chatRepositoryProvider.overrideWithValue(_Repo(failUpload: failUpload)),
    chatSocketFactoryProvider.overrideWithValue(sockets ?? PreviewChatSocketFactory(me: 'u-seller')),
    chatCameraProvider.overrideWithValue(FakeCamera()),
    docPickerProvider.overrideWithValue(picker ?? FakeDocPicker()),
    ...extra,
  ];

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(_ChatDemo)));

  /// Mijozning ovozli xabari 1,5× da o'ynayapti.
  Future<void> playIncoming(WidgetTester tester) async {
    final c = containerOf(tester);
    final player = c.read(voicePlayerProvider.notifier);
    await player.cycleRate();
    final clip = await c.read(chatVoiceClipProvider((roomId: _room, messageId: 'v-4')).future);
    await player.toggle(chatVoiceKey(_room, 'v-4'), () async => clip);
    platform.position = const Duration(seconds: 17);
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final dark in [false, true]) {
    testWidgets('chat with voice notes${dark ? ' (dark)' : ''}', (tester) async {
      await savePreview(tester, 'voice_note_chat_base', const _ChatDemo(), overrides: overrides(), dark: dark);
      await playIncoming(tester);
      await captureCurrent(tester, 'voice_note_chat${dark ? '_dark' : ''}');
      await close(tester);
    });
  }

  testWidgets('recording → paused → review (10 min) → mic denied', (tester) async {
    await savePreview(tester, 'voice_note_recording_base', const _ChatDemo(reply: true), overrides: overrides());
    await tester.tap(find.byTooltip('Ovozli xabar yozish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3400));
    await captureCurrent(tester, 'voice_note_recording');
    await tester.tap(find.byTooltip('Pauza'));
    await captureCurrent(tester, 'voice_note_paused');
    await close(tester);

    await savePreview(
      tester,
      'voice_note_review',
      const _ChatDemo(),
      overrides: overrides(
        extra: [
          voiceRecorderProvider.overrideWith(
            () => FixedRecorder(
              VoiceRecorderState(
                phase: VoiceRecPhase.review,
                elapsed: VoiceRecorderController.limit,
                limitReached: true,
                note: VoiceNoteFile(
                  path: '${root.path}/voice_notes/voice-1.m4a',
                  name: 'voice-1.m4a',
                  size: 4800000,
                  duration: VoiceRecorderController.limit,
                  levels: [for (var i = 0; i < 36; i++) 0.3 + 0.6 * (0.5 + 0.5 * math.sin(i * 0.7))],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    await close(tester);

    platform
      ..permission = VoiceMicPermission.undetermined
      ..requestAnswer = VoiceMicPermission.denied;
    await savePreview(tester, 'voice_note_mic_base', const _ChatDemo(), overrides: overrides());
    await tester.tap(find.byTooltip('Ovozli xabar yozish'));
    await captureCurrent(tester, 'voice_note_mic_denied');
    await close(tester);
  });

  testWidgets('sent voice note; no internet — "Yuborilmadi · Qayta yuborish"', (tester) async {
    for (final fail in [false, true]) {
      await savePreview(tester, 'voice_note_send_base', const _ChatDemo(), overrides: overrides(failUpload: fail));
      await tester.tap(find.byTooltip('Ovozli xabar yozish'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2400));
      await tester.tap(find.descendant(of: find.byType(VoiceNoteRecorderBar), matching: find.byTooltip('Yuborish')));
      await tester.pump();
      await captureCurrent(tester, fail ? 'voice_note_send_failed' : 'voice_note_sent');
      await close(tester);
    }
  });

  for (final (lang, width, scale) in [('ru', 320.0, 2.0), ('uz_Cyrl', 320.0, 1.3), ('en', 430.0, 1.0)]) {
    testWidgets('recording at $width pt, $lang, ×$scale', (tester) async {
      final name =
          'voice_note_recording_${width.round()}_${lang.toLowerCase()}_x${scale.toString().replaceAll('.', '')}';
      await savePreview(
        tester,
        '${name}_base',
        const _ChatDemo(),
        overrides: overrides(),
        lang: lang,
        size: Size(width, 760),
        textScale: scale,
      );
      await playIncoming(tester);
      await captureCurrent(tester, name.replaceFirst('recording', 'chat'));
      await tester.tap(find.byKey(const ValueKey('chat-mic')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 9200));
      await captureCurrent(tester, name);
      await close(tester);
    });
  }

  testWidgets('"⋮": menu, auto-delete, delete confirm', (tester) async {
    for (final dark in [false, true]) {
      final s = dark ? '_dark' : '';
      await savePreview(tester, 'chat_tools_menu_base', const _ChatDemo(), overrides: overrides(), dark: dark);
      await tester.tap(find.byTooltip('Chat amallari'));
      await captureCurrent(tester, 'chat_tools_menu$s');
      await tester.tap(find.text("Avtomatik o'chirish"));
      await captureCurrent(tester, 'chat_tools_ttl$s');
      await tester.tap(find.text('24 soat'));
      await captureCurrent(tester, 'chat_tools_ttl_saved$s');
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.byTooltip('Chat amallari'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text("Chatni o'chirish"));
      await captureCurrent(tester, 'chat_tools_delete$s');
      await close(tester);
    }
  });

  testWidgets('"+": camera, scanner, media, file, ask the client', (tester) async {
    for (final dark in [false, true]) {
      await savePreview(tester, 'chat_tools_attach_base', const _ChatDemo(), overrides: overrides(), dark: dark);
      await tester.tap(find.byTooltip('Fayl biriktirish'));
      await captureCurrent(tester, 'chat_tools_attach${dark ? '_dark' : ''}');
      await close(tester);
    }
  });

  testWidgets('quote → original lit; "↓ 3 ta yangi"', (tester) async {
    await savePreview(tester, 'chat_tools_jump_base', const _ChatDemo(down: true), overrides: overrides());
    // Iqtibos bosildi: asl xabar (ekranda) yoritiladi.
    await tester.tap(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is ChatMessageBubble && w.entry.message.id == 'v-5'),
        matching: find.text("Pasport nusxasini qanday yuboray? Skaner yo'q."),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await captureCurrent(tester, 'chat_tools_jump', frames: 1);
    await close(tester);

    final push = _PushFactory();
    await savePreview(tester, 'chat_tools_down_base', const _ChatDemo(down: true), overrides: overrides(sockets: push));
    // "Pastga" chiqqandan keyin mijozdan uchta xabar.
    for (final (i, t) in ['Rahmat!', 'Ertaga ofisga kela olaman', 'Soat nechada?'].indexed) {
      push.socket.inject({
        'id': 'new-$i',
        'sender_user_id': 'u-client',
        'content': t,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    await captureCurrent(tester, 'chat_tools_down_new');
    await close(tester);
  });
}

/// Xona socketi bitta: preview kadrlarini qo'lda "keladi" ([PreviewRoomSocket.inject]).
class _PushFactory extends PreviewChatSocketFactory {
  _PushFactory() : super(me: 'u-seller');

  final socket = PreviewRoomSocket(me: 'u-seller');

  @override
  PreviewRoomSocket room(String roomId) => socket;
}
