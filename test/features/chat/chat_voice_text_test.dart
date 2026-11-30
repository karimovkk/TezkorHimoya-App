import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/voice_text/voice_text_panel.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_transcript.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../../core/voice_text/fake_voice_engine.dart';
import '../../core/voice_text/voice_media.dart';
import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

// Chat pufakchasidagi "Matnga o'girish" (9-band): faqat ovozli xabar va audio
// faylda, dvigatel bo'lsa; ovoz shu xabarning Bearer yuklab olishi orqali
// keladi (ChatRepository.download). 2026-11-23 dan ovozli xabar pufakchada
// pleer ([VoiceNotePlayerView]) — ovoz pufakcha ko'ringanda bir marta
// yuklanadi (web kabi), matnga o'girish o'sha baytlardan (qayta yuklanmaydi).

class _VoiceRepo extends FakeChatRepository {
  final downloads = <(String, String)>[];

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async {
    downloads.add((roomId, messageId));
    return DownloadedFile(bytes: fixture('ru.webm'), fileName: 'voice-1732101112000.webm');
  }
}

MessageEntry _entry(
  String id, {
  String type = 'voice',
  String name = 'voice-1732101112000.webm',
  String mime = 'audio/webm',
  ChatSendState state = ChatSendState.sent,
  String sender = 'u2',
}) => MessageEntry(
  key: id,
  state: state,
  order: 0,
  message: SecureMessage.fromJson({
    'id': id,
    'sender_user_id': sender,
    'message_type': type,
    'content': '',
    'created_at': '2026-11-21T09:41:00Z',
    'meta': {'file_name': name, 'download_url': '/secure-chats/r1/messages/$id/file', 'mime_type': mime, 'size': 68544},
  }),
);

void main() {
  late _VoiceRepo repo;
  late FakeVoiceEngine engine;
  late MemoryVoiceTempStore store;

  setUp(() {
    repo = _VoiceRepo();
    store = MemoryVoiceTempStore();
    engine = FakeVoiceEngine(readFile: store.read);
  });

  Future<void> pump(
    WidgetTester tester,
    List<(MessageEntry, bool)> rows, {
    bool supported = true,
    bool? transcript,
    _Transcriber? transcriber,
  }) async {
    engine.supported = supported;
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [for (final (e, mine) in rows) ChatMessageBubble(roomId: 'r1', entry: e, mine: mine)],
          ),
        ),
        overrides: [
          sessionProvider.overrideWith(() => FakeSession(signedIn())),
          badgesProvider.overrideWith(FakeBadges.new),
          userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
          chatRepositoryProvider.overrideWithValue(repo),
          chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
          voiceTextEngineProvider.overrideWithValue(engine),
          voiceTextTempStoreProvider.overrideWithValue(store),
          voiceTextRemuxProvider.overrideWithValue((b) async => remuxOpusToCaf(b)),
          if (transcript != null) chatTranscriptEnabledProvider.overrideWithValue(transcript),
          // Tarmoqsiz: Tezkor Himoya'ga so'rov hech qachon ketmaydi.
          chatTranscriberProvider.overrideWithValue(transcriber ?? _Transcriber()),
        ],
      ),
    );
    await frames(tester);
  }

  testWidgets('a voice note is a player in the bubble with "Matnga o\'girish" under it', (tester) async {
    await pump(tester, [(_entry('v1'), false)]);
    expect(find.byType(VoiceNotePlayerView), findsOneWidget);
    expect(find.byType(VoiceTextPanel), findsOneWidget);
    expect(find.text("Matnga o'girish"), findsOneWidget);
    expect(find.text('Fayl · WEBM'), findsNothing);
  });

  testWidgets('only voice notes and audio files; not pending, failed, other files or without an engine', (
    tester,
  ) async {
    await pump(tester, [
      (_entry('pdf', type: 'file', name: 'ariza.pdf', mime: 'application/pdf'), false),
      (_entry('audio', type: 'file', name: 'qayd.m4a', mime: 'audio/mp4'), false),
      (_entry('tmp-1', state: ChatSendState.pending, sender: 'me'), true),
      (_entry('v-failed', state: ChatSendState.failed, sender: 'me'), true),
    ]);
    expect(find.byType(VoiceTextPanel), findsOneWidget, reason: 'only the sent audio file');
    expect(find.text('qayd.m4a'), findsOneWidget);
  });

  testWidgets('switched off and no engine (Android, iOS below 26): the card is unchanged', (tester) async {
    await pump(tester, [(_entry('v1'), false)], supported: false, transcript: false);
    expect(find.byType(VoiceTextPanel), findsNothing);
    expect(engine.capsReads, 0);
  });

  testWidgets('Tezkor Himoya is on by default (backend STT 2026-11-23): no engine — voice notes still get the panel', (
    tester,
  ) async {
    expect(ChatTranscript.enabled, isTrue);
    await pump(tester, [(_entry('v1'), false)], supported: false);
    expect(find.byType(VoiceTextPanel), findsOneWidget);
  });

  testWidgets('switched off: on an iPhone with an engine Uzbek stays "coming soon"', (tester) async {
    await pump(tester, [(_entry('v1'), false)], transcript: false);
    await tester.tap(find.text("Matnga o'girish"));
    await frames(tester);
    expect(find.text('Tez orada'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await frames(tester);
  });

  testWidgets('switched on: voice notes get the panel even without an engine; audio files and pending do not', (
    tester,
  ) async {
    final t = _Transcriber();
    await pump(
      tester,
      [
        (_entry('v1'), false),
        (_entry('audio', type: 'file', name: 'qayd.m4a', mime: 'audio/mp4'), false),
        (_entry('tmp-1', state: ChatSendState.pending, sender: 'me'), true),
      ],
      supported: false,
      transcript: true,
      transcriber: t,
    );
    expect(find.byType(VoiceTextPanel), findsOneWidget, reason: 'faqat yuborilgan ovozli xabar');
    await tester.tap(find.text("Matnga o'girish"));
    await frames(tester);
    expect(find.text('Tez orada'), findsNothing);
    expect(find.text("O'zbekcha (kirill)"), findsOneWidget, reason: 'lotin va kirill — alohida qatorlar');
    await tester.tap(find.text("O'zbekcha (lotin)"));
    await frames(tester, 20);
    expect(t.calls, [('r1', 'v1', VoiceLang.uz)]);
    expect(engine.calls, isEmpty);
    expect(find.text('Assalomu alaykum, menga yordam kerak'), findsOneWidget);
    expect(find.textContaining("Tezkor Himoya o'girdi"), findsOneWidget);
  });

  testWidgets('switched on: Russian also goes to Tezkor Himoya (works on any phone)', (tester) async {
    final t = _Transcriber();
    await pump(tester, [(_entry('v1'), false)], supported: false, transcriber: t);
    await tester.tap(find.text("Matnga o'girish"));
    await frames(tester);
    await tester.tap(find.text('Ruscha'));
    await frames(tester, 20);
    expect(t.calls, [('r1', 'v1', VoiceLang.ru)]);
    expect(engine.calls, isEmpty);
  });

  testWidgets(
    'switched off: tap → Russian → the note is downloaded once through the chat and transcribed on the phone',
    (tester) async {
      await pump(tester, [(_entry('v1'), false), (_entry('v2', sender: 'me'), true)], transcript: false);
      // Ikkala pleer ham ovozini bir martadan oldi.
      expect(repo.downloads, unorderedEquals([('r1', 'v1'), ('r1', 'v2')]));
      await tester.tap(find.text("Matnga o'girish").first);
      await frames(tester);
      await tester.tap(find.text('Ruscha'));
      await frames(tester, 30);
      expect(repo.downloads, hasLength(2), reason: 'transcription reuses the player bytes');
      expect(engine.calls.single.lang, VoiceLang.ru);
      expect(engine.calls.single.bytes, fixture('ru_from_webm.caf'), reason: 'Chrome WebM → CAF before the engine');
      expect(find.text('Здравствуйте мне нужна помощь с договором аренды'), findsOneWidget);
      expect(store.files, isEmpty);
      // O'z (ko'k) pufakdagi tugma — oq.
      final cs = Theme.of(tester.element(find.byType(VoiceTextPanel).last)).colorScheme;
      final own = find.descendant(of: find.byType(VoiceTextPanel).last, matching: find.text("Matnga o'girish"));
      expect(tester.widget<Text>(own).style?.color, cs.onPrimary);
    },
  );
}

/// Tezkor Himoya matni — tarmoqsiz (production'ga so'rov yo'q).
class _Transcriber extends ChatTranscriber {
  _Transcriber() : super(TranscriptApi(offlineApi()));

  final calls = <(String, String, VoiceLang)>[];

  @override
  VoiceTextServer? serverFor(String roomId, MessageEntry entry) {
    if (!ChatTranscriber.eligible(entry)) return null;
    final id = entry.message.id;
    return VoiceTextServer(
      roomId: roomId,
      messageId: id,
      request: (lang) async {
        calls.add((roomId, id, lang));
        return const Transcript(
          status: TranscriptStatus.ready,
          text: 'Assalomu alaykum, menga yordam kerak',
          lang: 'uz_latn',
        );
      },
      fetch: () async => Transcript.none,
    );
  }
}

/// Soxta dvigatel va kontrollerlar (0 ms taymerlar) ishlasin.
Future<void> frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}
