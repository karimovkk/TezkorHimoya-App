// Qo'ng'iroq yozuvi matni (backend STT 2026-11-23): flutter test
// test_preview/transcript_preview_test.dart → build/previews/transcript_*.png
//
// "Qo'ng'iroq matni" sahifasi har holatda (so'ralmagan, navbatda, tayyor —
// vaqtli bo'laklar, nutq topilmadi, yiqilgan, 429 sanog'i, faqat telefonda),
// til oynasi (Avtomatik · O'zbekcha · Русский) va chatdagi tugagan
// qo'ng'iroq kartasining "Qo'ng'iroq matni" qatori. Tarmoq yo'q.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_recording_tag.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/widgets/transcript/call_transcript_screen.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_line.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_transcript_row.dart';

import 'preview_harness.dart';

class _Fixed extends CallTranscriptController {
  _Fixed(super.target, this.fixed);

  final CallTranscriptState fixed;

  @override
  CallTranscriptState build() => fixed;
}

final _now = DateTime(2026, 11, 23, 12);

const _segments = [
  TranscriptSegment(start: 0, end: 5, text: "Assalomu alaykum. Ijara shartnomasi bo'yicha gaplashamiz."),
  TranscriptSegment(
    start: 5,
    end: 19,
    text: "Uy egasi ikki oydan beri garov pulini qaytarmayapti. Shartnomada o'n kun ichida qaytarishi yozilgan.",
  ),
  TranscriptSegment(
    start: 19,
    end: 31,
    text: "Tushunarli. Shartnoma nusxasini va uy egasi bilan yozishmalarni yuboring.",
  ),
  TranscriptSegment(start: 31, end: 44, text: "Ertaga talabnoma tayyorlaymiz va uy egasiga yuboramiz."),
  TranscriptSegment(start: 44, end: 52, text: "Rahmat, hujjatlarni bugun kechqurun yuboraman."),
];

final _states = <String, CallTranscriptState>{
  'intro': const CallTranscriptState(loaded: true),
  'queued': const CallTranscriptState(loaded: true, transcript: Transcript(status: TranscriptStatus.queued)),
  'ready': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(
      status: TranscriptStatus.ready,
      text: 'x',
      lang: 'uz_latn',
      durationSeconds: 52,
      segments: _segments,
    ),
  ),
  'no_speech': const CallTranscriptState(loaded: true, transcript: Transcript(status: TranscriptStatus.ready)),
  'failed': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(status: TranscriptStatus.failed, errorCode: 'stt_busy'),
  ),
  'limited': CallTranscriptState(
    loaded: true,
    error: ApiError.fromResponse(429, const {
      'detail': {'code': 'transcription_rate_limit', 'retry_after': 300},
    }),
    retryAt: _now.add(const Duration(seconds: 300)),
  ),
  'not_stored': const CallTranscriptState(loaded: true, block: CallTranscriptBlock.notStored),
};

Widget _page() =>
    const CallTranscriptScreen(roomId: 'r1', callId: 'c1', subtitle: "Audio qo'ng'iroq · 23.11.2026, 14:05");

void main() {
  setUpAll(loadPreviewFonts);

  for (final MapEntry(key: name, value: state) in _states.entries) {
    for (final lang in ['uz', 'ru']) {
      testWidgets('page $name $lang', (tester) async {
        await savePreview(
          tester,
          'transcript_call_${name}_$lang',
          _page(),
          lang: lang,
          overrides: [
            callTranscriptProvider.overrideWith2((r) => _Fixed(r, state)),
            transcriptClockProvider.overrideWithValue(() => _now),
          ],
        );
      });
    }
  }

  testWidgets('page ready dark', (tester) async {
    await savePreview(
      tester,
      'transcript_call_ready_dark',
      _page(),
      dark: true,
      overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, _states['ready']!))],
    );
  });

  for (final (name, state) in [('intro', _states['intro']!), ('ready', _states['ready']!)]) {
    testWidgets('page $name 320 ×2 uz_Cyrl', (tester) async {
      await savePreview(
        tester,
        'transcript_call_${name}_320_x2',
        _page(),
        lang: 'uz_Cyrl',
        size: const Size(320, 700),
        textScale: 2,
        overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, state))],
      );
    });
  }

  for (final lang in ['uz', 'ru']) {
    testWidgets('language sheet $lang', (tester) async {
      await savePreview(
        tester,
        'transcript_lang_sheet_$lang',
        _page(),
        lang: lang,
        overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, _states['intro']!))],
      );
      final l = lookupAppLocalizations(previewLocale(lang));
      await tester.tap(find.text(l.transcriptCallAction));
      await captureCurrent(tester, 'transcript_lang_sheet_$lang');
    });
  }

  for (final dark in [false, true]) {
    testWidgets('chat card row ${dark ? 'dark' : 'light'}', (tester) async {
      CallLineEntry line(String id, {bool video = false}) => CallLineEntry(
        key: 'call-ended-$id',
        at: DateTime(2026, 11, 23, 14, 5),
        order: 0,
        kind: CallLineKind.ended,
        video: video,
        callId: id,
        duration: const Duration(minutes: 12),
        recording: const CallRecordingTag(mode: 'server', status: 'stopped'),
      );
      await savePreview(
        tester,
        'transcript_chat_card_${dark ? 'dark' : 'light'}',
        Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Dilnoza Rahimova')),
            backgroundColor: dark ? Theme.of(context).colorScheme.surfaceContainerLow : null,
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                ChatCallLine(
                  entry: line('c1'),
                  onCallBack: () {},
                  footer: const ChatCallTranscriptRow(roomId: 'r1', callId: 'c1'),
                ),
                ChatCallLine(
                  entry: line('c2', video: true),
                  onCallBack: () {},
                  footer: const ChatCallTranscriptRow(roomId: 'r1', callId: 'c2'),
                ),
              ],
            ),
          ),
        ),
        dark: dark,
        overrides: [
          transcriptOwnerProvider.overrideWithValue('me'),
          transcriptJobsProvider.overrideWith(_RunningSecond.new),
        ],
      );
    });
  }
}

/// Ikkinchi qo'ng'iroq matni o'girilmoqda (saqlangan ish).
class _RunningSecond extends TranscriptJobs {
  @override
  Map<String, TranscriptJobRecord> build() => {
    'call_recording:r1/c2': TranscriptJobRecord(
      source: TranscriptSource.callRecording,
      roomId: 'r1',
      itemId: 'c2',
      requestedAt: DateTime(2026, 11, 23),
    ),
  };
}
