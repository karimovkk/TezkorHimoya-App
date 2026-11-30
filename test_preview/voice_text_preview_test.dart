// Ovozli xabar → matn ko'rinishi: flutter test test_preview/voice_text_preview_test.dart
// → build/previews/voice_text_*.png
//
// Haqiqiy chat pufakchalari (ChatMessageBubble → ChatAttachmentView →
// VoiceTextPanel), soxta dvigatel (iOS 26 telefoni kabi: o'zbekcha yo'q,
// ruscha tayyor, inglizcha bir marta yuklanadi). Tarmoq yo'q.
// `voice_text_server_*` — o'zbekcha (lotin va kirill) va ruscha matnni
// Tezkor Himoya tayyorlaydi (backend STT 2026-11-23, §4.6; yoqilgan):
// o'girilmoqda, navbatda (202), tayyor matn va vaqtli bo'laklar, xatolar
// (ishtirokchi emas, 429 sanog'i, 503, xizmat band, 5 daqiqadan uzun) va
// dvigatelsiz telefonda (Android) til oynasi — lotin va kirill alohida.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart' show TranscriptSegment;
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart' show transcriptOwnerProvider;
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_state.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_transcript.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_message_bubble.dart';

import '../test/core/voice_text/fake_voice_engine.dart';
import 'preview_harness.dart';

const _room = 'preview-room';

/// Ko'rinish uchun: holat oldindan berilgan ish (dvigatel chaqirilmaydi).
class _FixedJob extends VoiceTextJob {
  _FixedJob(super.key, this.fixed);

  final VoiceTextState fixed;

  @override
  VoiceTextState build() => fixed;
}

MessageEntry _voice(String id, {required bool mine, String name = 'voice-1732101112000.webm', int size = 68544}) {
  final m = SecureMessage.fromJson({
    'id': id,
    'sender_user_id': mine ? 'me' : 'lawyer',
    'message_type': 'voice',
    'content': '',
    'created_at': DateTime.utc(2026, 11, 21, 9, 41).toIso8601String(),
    'meta': {'file_name': name, 'download_url': '/x/$id', 'mime_type': 'audio/webm', 'size': size},
  });
  return MessageEntry(key: id, message: m, order: 0);
}

const _ru =
    'Здравствуйте мне нужна помощь с договором аренды арендодатель уже два месяца не возвращает залог '
    'а в договоре написано что он должен вернуть его через 10 дней';
const _en =
    'Hello, I need help with the rental agreement. My landlord has not returned the deposit for two months '
    'although the contract says he must return it within 10 days.';

String _long() => List.filled(9, _en).join(' ');

/// [states] — xabar id → holat; [mine] — o'z pufakchalaridagi id'lar.
Widget _scene(List<(String, bool)> rows, {String? title}) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title ?? 'Dilnoza Rahimova')),
      backgroundColor: theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerLow : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          for (final (id, mine) in rows)
            Align(
              alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
              child: ChatMessageBubble(
                roomId: _room,
                entry: _voice(id, mine: mine),
                mine: mine,
              ),
            ),
        ],
      ),
    );
  },
);

final _now = DateTime(2026, 11, 23, 12);

List<Override> _overrides(Map<String, VoiceTextState> states, {FakeVoiceEngine? engine}) => [
  voiceTextEngineProvider.overrideWithValue(engine ?? FakeVoiceEngine()),
  voiceTextOwnerProvider.overrideWithValue('me'),
  voiceTextJobProvider.overrideWith2((key) => _FixedJob(key, states[key] ?? const VoiceTextIdle())),
  voiceTextClockProvider.overrideWithValue(() => _now),
  transcriptOwnerProvider.overrideWithValue(null),
];

String _k(String id) => '$_room/$id';

void main() {
  setUpAll(loadPreviewFonts);

  final progress = {
    _k('a'): const VoiceTextIdle(),
    _k('b'): const VoiceTextFetching(VoiceLang.ru),
    _k('c'): const VoiceTextModel(VoiceLang.en, 0.42),
    _k('d'): const VoiceTextRunning(
      VoiceLang.ru,
      partial: 'Здравствуйте мне нужна помощь с договором аренды',
      fraction: 0.35,
    ),
    _k('e'): const VoiceTextQueued(VoiceLang.ru),
    _k('f'): const VoiceTextIdle(),
  };
  final progressRows = [('a', false), ('b', false), ('c', false), ('d', false), ('e', false), ('f', true)];

  final done = {
    _k('a'): const VoiceTextDone(VoiceTextResult(text: _ru, lang: VoiceLang.ru, confidence: 0.86)),
    _k('b'): const VoiceTextDone(VoiceTextResult(text: _en, lang: VoiceLang.en, confidence: 0.98)),
    _k('c'): const VoiceTextDone(
      VoiceTextResult(
        text: 'Ассалам алейкум Минга я рахат нама его гор и гаси берега',
        lang: VoiceLang.ru,
        confidence: 0.24,
      ),
    ),
    _k('d'): const VoiceTextDone(VoiceTextResult(text: _en, lang: VoiceLang.en, confidence: 0.98, hidden: true)),
  };
  final doneRows = [('a', false), ('b', true), ('c', false), ('d', true)];

  final errors = {
    _k('a'): VoiceTextFailed(VoiceTextFailure.download, VoiceLang.ru, error: ApiError.network()),
    _k('b'): const VoiceTextFailed(VoiceTextFailure.modelDownload, VoiceLang.en),
    _k('c'): const VoiceTextFailed(VoiceTextFailure.format, VoiceLang.ru),
    _k('d'): const VoiceTextFailed(VoiceTextFailure.unsupportedLanguage, VoiceLang.uz),
    _k('e'): const VoiceTextFailed(VoiceTextFailure.needsSetup, VoiceLang.ru),
    _k('f'): const VoiceTextFailed(VoiceTextFailure.busy, VoiceLang.ru),
  };
  final errorRows = [('a', false), ('b', true), ('c', false), ('d', false), ('e', false), ('f', true)];

  for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
    testWidgets('progress $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_progress_$lang',
        _scene(progressRows),
        lang: lang,
        overrides: _overrides(progress),
      );
    });
    testWidgets('done $lang', (tester) async {
      await savePreview(tester, 'voice_text_done_$lang', _scene(doneRows), lang: lang, overrides: _overrides(done));
    });
    testWidgets('errors $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_errors_$lang',
        _scene(errorRows),
        lang: lang,
        overrides: _overrides(errors),
      );
    });
    testWidgets('language sheet $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_sheet_$lang',
        _scene([('a', false)]),
        lang: lang,
        overrides: [
          voiceTextEngineProvider.overrideWithValue(FakeVoiceEngine()),
          voiceTextOwnerProvider.overrideWithValue('me'),
          transcriptOwnerProvider.overrideWithValue(null),
        ],
      );
      await tester.tap(find.byIcon(AppIcons.chatText).first);
      await captureCurrent(tester, 'voice_text_sheet_$lang');
    });
  }

  testWidgets('long text collapsed', (tester) async {
    await savePreview(
      tester,
      'voice_text_long_uz',
      _scene([('a', false)]),
      overrides: _overrides({
        _k('a'): VoiceTextDone(VoiceTextResult(text: _long(), lang: VoiceLang.en, confidence: 0.97)),
      }),
    );
  });

  const uzText =
      "Assalomu alaykum, menga ijara shartnomasi bo'yicha yordam kerak. Uy egasi ikki oydan beri "
      "garov pulini qaytarmayapti.";
  final server = {
    _k('a'): const VoiceTextRunning(VoiceLang.uz),
    _k('b'): const VoiceTextDone(VoiceTextResult(text: uzText, lang: VoiceLang.uz, source: VoiceTextSource.server)),
    _k('c'): const VoiceTextFailed(VoiceTextFailure.notParticipant, VoiceLang.uz),
    _k('d'): VoiceTextFailed(
      VoiceTextFailure.rateLimited,
      VoiceLang.uz,
      retryAt: _now.add(const Duration(seconds: 42)),
    ),
    _k('e'): const VoiceTextFailed(VoiceTextFailure.sttUnavailable, VoiceLang.uz),
    _k('f'): const VoiceTextDone(VoiceTextResult(text: uzText, lang: VoiceLang.uz, source: VoiceTextSource.server)),
  };
  final serverRows = [('a', false), ('b', false), ('c', false), ('d', false), ('e', true), ('f', true)];

  // Backend STT 2026-11-23: navbat (202), vaqtli bo'laklar (kirill), xizmat band, 5 daqiqadan uzun.
  final queue = {
    _k('a'): const VoiceTextServerWait(VoiceLang.uz, queued: true),
    _k('b'): const VoiceTextServerWait(VoiceLang.ru),
    _k('c'): const VoiceTextDone(
      VoiceTextResult(
        text: 'Ассалому алайкум. Шартнома тайёр, эртага юбораман.',
        lang: VoiceLang.uzCyrl,
        source: VoiceTextSource.server,
        segments: [
          TranscriptSegment(start: 0, end: 3.4, text: 'Ассалому алайкум.'),
          TranscriptSegment(start: 3.4, end: 9.1, text: 'Шартнома тайёр, эртага юбораман.'),
        ],
      ),
    ),
    _k('d'): const VoiceTextFailed(VoiceTextFailure.sttBusy, VoiceLang.uz),
    _k('e'): const VoiceTextFailed(VoiceTextFailure.voiceTooLong, VoiceLang.uz),
    _k('f'): const VoiceTextFailed(VoiceTextFailure.empty, VoiceLang.uz),
  };
  final queueRows = [('a', false), ('b', true), ('c', false), ('d', false), ('e', true), ('f', false)];

  for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
    testWidgets('server $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_server_$lang',
        _scene(serverRows),
        lang: lang,
        overrides: _overrides(server),
      );
    });
    testWidgets('server sheet (no engine — Android) $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_server_sheet_$lang',
        _scene([('a', false)]),
        lang: lang,
        overrides: [
          voiceTextEngineProvider.overrideWithValue(FakeVoiceEngine(supported: false)),
          voiceTextOwnerProvider.overrideWithValue('me'),
          chatTranscriptEnabledProvider.overrideWithValue(true),
          transcriptOwnerProvider.overrideWithValue(null),
        ],
      );
      await tester.tap(find.byIcon(AppIcons.chatText).first);
      await captureCurrent(tester, 'voice_text_server_sheet_$lang');
    });
    testWidgets('server queue $lang', (tester) async {
      await savePreview(
        tester,
        'voice_text_server_queue_$lang',
        _scene(queueRows),
        lang: lang,
        overrides: _overrides(queue),
      );
    });
  }

  final scenes = {
    'progress': (progressRows, progress, 'uz'),
    'done': (doneRows, done, 'uz'),
    'errors': (errorRows, errors, 'ru'),
    'errors_uz': (errorRows, errors, 'uz'),
    'server': (serverRows, server, 'uz'),
    'server_queue': (queueRows, queue, 'ru'),
  };
  // Har ko'rinish alohida testda: bitta ProviderScope'da soxta holatlar almashmaydi.
  for (final MapEntry(key: name, value: (rows, states, lang)) in scenes.entries) {
    for (final dark in [false, true]) {
      testWidgets('$name ${dark ? 'dark' : 'light'}', (tester) async {
        await savePreview(
          tester,
          'voice_text_${name}_${dark ? 'dark' : 'light'}',
          _scene(rows),
          dark: dark,
          overrides: _overrides(states),
        );
      });
    }
    for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (320.0, 2.0), (430.0, 1.0)]) {
      testWidgets('$name $width ×$scale', (tester) async {
        final tag = '${width.toInt()}_x${scale.toString().replaceAll('.', '_')}';
        await savePreview(
          tester,
          'voice_text_${name}_$tag',
          _scene(rows),
          size: Size(width, 852),
          textScale: scale,
          lang: lang,
          overrides: _overrides(states),
        );
      });
    }
  }
}
