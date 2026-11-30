// Ovozli xabar → matn: simulyatorda dizayn sayohati (soxta dvigatel — Apple
// modellari simulyatorda yo'q; haqiqiy o'girish faqat iPhone'da:
// voice_text_device_test.dart).
//
//   tool/design_tour.sh integration_test/voice_text_tour_test.dart img-live
//   → img-live/41_ovoz_matn/
//
// Haqiqiy ilova (soxta sessiya va chat, tarmoq yo'q — `127.0.0.1:9`): advokat
// bilan suhbatda web'dan (Chrome) kelgan ovozli xabar → "Matnga o'girish" →
// til oynasi (o'zbekcha — "Tez orada") → ruscha → o'girilmoqda → matn.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';

import '../test/core/voice_text/fake_voice_engine.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import 'fixtures/voice_fixtures.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _shot(String name) async {
  await _wait(1100);
  // ignore: avoid_print
  print('SHOT:41_ovoz_matn/$name');
  await _wait(2400);
}

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Asosiy suhbat + oxirida advokatdan ovozli xabar (Chrome WebM).
class _VoiceRepo extends PreviewChatRepository {
  _VoiceRepo({required super.me});

  @override
  Future<List<SecureMessage>> messages(String roomId) async => [
    ...await super.messages(roomId),
    SecureMessage.fromJson({
      'id': '$roomId-voice-1',
      'sender_user_id': 'preview-lawyer-dilnoza',
      'message_type': 'voice',
      'content': '',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'meta': {
        'file_name': 'voice-1732101112000.webm',
        'download_url': '/preview/voice-1732101112000.webm',
        'mime_type': 'audio/webm',
        'size': 68544,
      },
    }),
  ];

  @override
  Future<DownloadedFile> download(String roomId, String messageId) async {
    if (!messageId.endsWith('voice-1')) return super.download(roomId, messageId);
    await _wait(900); // "yuklanmoqda" ko'rinsin
    return DownloadedFile(bytes: VoiceFixtures.ruWebm, fileName: 'voice-1732101112000.webm');
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('ovozli xabar → matn', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    final store = MemoryVoiceTempStore();
    final engine = FakeVoiceEngine(
      readFile: store.read,
      script: (_) => const FakeVoiceScript(
        hold: true,
        events: [
          VoiceTextProgress(VoiceTextPhase.audio, 0.35),
          VoiceTextPartial('Здравствуйте мне нужна помощь с договором аренды'),
        ],
        text:
            'Здравствуйте мне нужна помощь с договором аренды арендодатель уже два месяца не возвращает залог '
            'а в договоре написано что он должен вернуть его через 10 дней',
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...basePreviewOverrides(),
          chatRepositoryProvider.overrideWith(
            (ref) => _VoiceRepo(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
          ),
          chatSocketFactoryProvider.overrideWith(
            (ref) => PreviewChatSocketFactory(me: ref.watch(sessionProvider.select((s) => s.user?.id ?? ''))),
          ),
          voiceTextEngineProvider.overrideWithValue(engine),
          voiceTextTempStoreProvider.overrideWithValue(store),
          voiceTextRemuxProvider.overrideWithValue((b) async => remuxOpusToCaf(b)),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    await _wait(2500);
    container.read(routerProvider).go(Routes.clientChat(chatPreviewRoomId));
    await _wait(1500);
    await _shot('01_ovozli_xabar');

    await tester.tap(find.text("Matnga o'girish").last);
    await _wait(900);
    await _shot('02_til_oynasi');

    await tester.tap(find.text('Ruscha'));
    await _wait(300);
    await _shot('03_yuklanmoqda');
    await _wait(1500);
    await _shot('04_girilmoqda');

    engine.release(engine.calls.single.id);
    await _wait(900);
    await _shot('05_matn');
    // ignore: avoid_print
    print('VT_TOUR temp_left=${store.files.length}');
  });
}
