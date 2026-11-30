// "Qo'ng'iroq matni" sahifasi (backend STT 2026-11-23, §4.5, §6): haqiqiy
// shriftlar bilan 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 /
// ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi,
// toshib ketmaydi; har holat (so'ralmagan, navbatda, o'girilmoqda, tayyor —
// bo'laklar va "nutq topilmadi", yiqilgan, 429 sanog'i, 409/403); oqim:
// "Matnga o'girish" → til oynasi → `POST {"language": "ru"}` → navbatda;
// tayyor matnda nusxa va ulashish. Tarmoq yo'q.
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_poller.dart';
import 'package:tezkor_himoya_app/core/widgets/transcript/call_transcript_screen.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Holat oldindan berilgan (tarmoqsiz).
class _Fixed extends CallTranscriptController {
  _Fixed(super.target, this.fixed);

  final CallTranscriptState fixed;

  @override
  CallTranscriptState build() => fixed;
}

class _Api extends TranscriptApi {
  _Api() : super(ApiClient(tokens: SecureStore()));

  final posts = <String>[];

  @override
  Future<Transcript> fetchCall(String roomId, String callId) async => Transcript.none;

  @override
  Future<Transcript> requestCall(String roomId, String callId, {String language = 'auto'}) async {
    posts.add(language);
    return const Transcript(status: TranscriptStatus.queued, jobId: 'j1', retryAfter: 5);
  }
}

final _t0 = DateTime(2026, 11, 23, 12);

const _segments = [
  TranscriptSegment(start: 0, end: 6, text: "Assalomu alaykum, men ijara shartnomasi bo'yicha maslahat olmoqchi edim."),
  TranscriptSegment(
    start: 6,
    end: 21,
    text: "Uy egasi ikki oydan beri garov pulini qaytarmayapti. Shartnomada o'n kun ichida qaytarishi yozilgan.",
  ),
  TranscriptSegment(start: 3725, end: 3740, text: 'Тушунарли, ҳужжатларни юборинг.'),
];

final _states = <String, CallTranscriptState>{
  'intro': const CallTranscriptState(loaded: true),
  'queued': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(status: TranscriptStatus.queued, jobId: 'j1'),
  ),
  'processing': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(status: TranscriptStatus.processing, jobId: 'j1'),
  ),
  'ready': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(
      status: TranscriptStatus.ready,
      text: 'Assalomu alaykum',
      lang: 'uz_latn',
      durationSeconds: 3740,
      segments: _segments,
    ),
  ),
  'ready_plain': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(
      status: TranscriptStatus.ready,
      text: "Assalomu alaykum, men ijara shartnomasi bo'yicha maslahat olmoqchi edim. Uy egasi garovni qaytarmayapti.",
      lang: 'ru',
    ),
  ),
  'no_speech': const CallTranscriptState(loaded: true, transcript: Transcript(status: TranscriptStatus.ready)),
  'failed': const CallTranscriptState(
    loaded: true,
    transcript: Transcript(status: TranscriptStatus.failed, errorCode: 'stt_audio_unreadable'),
  ),
  'offline': CallTranscriptState(loaded: true, error: ApiError.network()),
  'limited': CallTranscriptState(
    loaded: true,
    error: ApiError.fromResponse(429, const {
      'detail': {'code': 'transcription_rate_limit', 'retry_after': 300},
    }),
    retryAt: _t0.add(const Duration(seconds: 300)),
  ),
  'not_stored': const CallTranscriptState(loaded: true, block: CallTranscriptBlock.notStored),
  'in_progress': const CallTranscriptState(loaded: true, block: CallTranscriptBlock.recordingInProgress),
  'forbidden': const CallTranscriptState(loaded: true, block: CallTranscriptBlock.forbidden),
};

Future<void> _pump(
  WidgetTester tester, {
  required List<Override> overrides,
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [transcriptClockProvider.overrideWithValue(() => _t0), ...overrides],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: child!,
        ),
        home: const CallTranscriptScreen(roomId: 'r1', callId: 'c1', subtitle: "Audio qo'ng'iroq · 23.11.2026, 14:05"),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

AppLocalizations _l(String lang) => lookupAppLocalizations(previewLocale(lang));

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('every state at 320 and 430 pt × 4 languages × text ×1 / ×1.3 / ×2: nothing is cut', (tester) async {
    for (final MapEntry(key: name, value: state) in _states.entries) {
      for (final width in [320.0, 430.0]) {
        for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
          for (final scale in [1.0, 1.3, 2.0]) {
            await _pump(
              tester,
              width: width,
              lang: lang,
              scale: scale,
              overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, state))],
            );
            _expectWhole(tester, '$name $lang $width ×$scale');
          }
        }
      }
    }
    await _close(tester);
  });

  testWidgets('the language sheet at 320 pt × 4 languages × text ×2: nothing is cut', (tester) async {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      await _pump(
        tester,
        width: 320,
        lang: lang,
        scale: 2,
        overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, _states['intro']!))],
      );
      await tester.ensureVisible(find.text(_l(lang).transcriptCallAction));
      await tester.pump();
      await tester.tap(find.text(_l(lang).transcriptCallAction));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(_l(lang).transcriptLangTitle), findsOneWidget);
      _expectWhole(tester, 'sheet $lang');
    }
    await _close(tester);
  });

  testWidgets('labels per state: machine note, segments with times, no speech, reasons, countdown', (tester) async {
    final l = _l('uz');
    Future<void> show(String name, {bool dark = false}) =>
        _pump(tester, dark: dark, overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, _states[name]!))]);

    await show('intro');
    expect(find.text(l.transcriptCallIntroTitle), findsOneWidget);
    expect(find.text(l.transcriptCallIntroText), findsOneWidget);
    expect(find.text(l.transcriptLongNote), findsOneWidget);
    expect(find.text(l.transcriptCallAction), findsOneWidget);
    expect(find.text(l.transcriptCopy), findsNothing);

    await show('queued');
    expect(find.text(l.transcriptQueued), findsOneWidget);
    expect(find.text(l.transcriptLongNote), findsOneWidget);
    await show('processing');
    expect(find.text(l.transcriptProcessing), findsOneWidget);

    await show('ready');
    expect(find.text(l.transcriptMachineNote), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('0:06'), findsOneWidget);
    expect(find.text('1:02:05'), findsOneWidget, reason: 'soatdan oshgan vaqt');
    expect(find.textContaining('O\'zbekcha'), findsOneWidget, reason: 'til');
    expect(find.textContaining('1:02:20'), findsOneWidget, reason: 'davomiylik');
    expect(find.text(l.transcriptCopy), findsOneWidget);
    expect(find.text(l.transcriptShare), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget, reason: 'belgilab nusxa olinadi');

    await show('ready_plain', dark: true);
    expect(find.textContaining('garovni qaytarmayapti'), findsOneWidget);
    expect(find.textContaining('Ruscha'), findsOneWidget);

    await show('no_speech');
    expect(find.text(l.transcriptNoSpeech), findsOneWidget);
    expect(find.text(l.transcriptMachineNote), findsOneWidget);
    expect(find.text(l.transcriptCopy), findsNothing);

    await show('failed');
    expect(find.text(l.transcriptFailedTitle), findsOneWidget);
    expect(find.text(l.transcriptErrUnreadable), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget);

    await show('offline');
    expect(find.text(l.commonOffline), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget);

    await show('limited');
    expect(find.text(l.voiceTextRetryIn('5:00')), findsOneWidget);

    await show('not_stored');
    expect(find.text(l.transcriptBlockNotStoredTitle), findsOneWidget);
    expect(find.text(l.transcriptErrNotStored), findsOneWidget);
    expect(find.text(l.transcriptRecheck), findsOneWidget);
    await show('forbidden');
    expect(find.text(l.transcriptBlockDeniedTitle), findsOneWidget);
    expect(find.text(l.transcriptErrForbidden), findsOneWidget);
    expect(find.text(l.transcriptRecheck), findsNothing);
    await _close(tester);
  });

  testWidgets('flow: "Matnga o\'girish" → language sheet → «Русский» → POST language=ru → in queue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = _Api();
    final poller = TranscriptPoller(every: const Duration(hours: 1));
    addTearDown(poller.dispose);
    await _pump(
      tester,
      overrides: [
        transcriptApiProvider.overrideWithValue(api),
        transcriptFramesProvider.overrideWithValue(const Stream<Map<String, dynamic>>.empty()),
        transcriptReconnectsProvider.overrideWithValue(const Stream<void>.empty()),
        transcriptPollerProvider.overrideWithValue(poller),
        transcriptOwnerProvider.overrideWithValue('u1'),
        prefsProvider.overrideWithValue(Prefs(prefs)),
      ],
    );
    final l = _l('uz');
    await tester.tap(find.text(l.transcriptCallAction));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.transcriptLangTitle), findsOneWidget);
    expect(find.text(l.transcriptLangHint), findsOneWidget);
    expect(find.text(l.transcriptLangAuto), findsOneWidget);
    expect(find.text(l.transcriptLangAutoNote), findsOneWidget);
    expect(find.text(l.transcriptLangUz), findsOneWidget);
    _expectWhole(tester, 'sheet');
    await tester.tap(find.text('Русский'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.posts, ['ru']);
    expect(find.text(l.transcriptQueued), findsOneWidget);
    expect(prefs.getString('stt_jobs'), contains('"call_id":"c1"'));
    await _close(tester);
  });

  testWidgets('ready: copy puts the whole text on the clipboard', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, overrides: [callTranscriptProvider.overrideWith2((r) => _Fixed(r, _states['ready_plain']!))]);
    await tester.tap(find.text(_l('uz').transcriptCopy));
    await tester.pump(const Duration(milliseconds: 200));
    expect(copied.single, startsWith('Assalomu alaykum, men ijara'));
    expect(transcriptPlainText(_states['ready']!.transcript, title: 'T', note: 'N'), contains('[1:02:05] Тушунарли'));
    await _close(tester);
  });
}
