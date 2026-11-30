import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_recording_tag.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_call_events.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_line.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_transcript_row.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

// Chatdagi tugagan qo'ng'iroq kartasi: Tezkor Himoya'dagi to'xtagan yozuv
// bo'lsa — advokatga "Qo'ng'iroq matni" qatori (mijozga — yo'q; telefondagi
// `local_audio` yozuvga — yo'q). Yozuv ma'lumoti `GET .../calls` va
// `call.*` hodisalaridan yig'iladi. Tarmoq yo'q.

CallLineEntry _line({CallRecordingTag recording = CallRecordingTag.none, CallLineKind kind = CallLineKind.ended}) =>
    CallLineEntry(
      key: 'call-ended-c1',
      at: DateTime.utc(2026, 11, 23, 9, 5),
      order: 0,
      kind: kind,
      video: false,
      callId: 'c1',
      duration: const Duration(minutes: 12),
      recording: recording,
    );

const _server = CallRecordingTag(mode: 'server', status: 'stopped');

void main() {
  test('the call track keeps the recording tag from GET …/calls and call.* events', () {
    final t = ChatCallTrack('c1')
      ..absorb(
        ChatCall.fromJson(const {
          'id': 'c1',
          'status': 'ended',
          'recording_mode': 'server',
          'recording_status': 'processing',
        }),
        'me',
      );
    expect(t.recording, const CallRecordingTag(mode: 'server', status: 'processing'));
    t.apply(
      'call.recording_stopped',
      const {
        'event': 'call.recording_stopped',
        'room_id': 'r1',
        'call_id': 'c1',
        'recording_status': 'ready',
        'call': {'id': 'c1', 'status': 'ended'},
      },
      'me',
      DateTime.utc(2026, 11, 23),
    );
    expect(t.recording.status, 'ready');
    expect(t.recording.mode, 'server', reason: 'avvalgi tur saqlanadi');
  });

  Future<WidgetRef> refFor(WidgetTester tester, {required String role}) async {
    late WidgetRef ref;
    await tester.pumpWidget(
      appHarness(
        Consumer(
          builder: (context, r, _) {
            ref = r;
            return const SizedBox();
          },
        ),
        overrides: [sessionProvider.overrideWith(() => FakeSession(signedIn(role: role)))],
      ),
    );
    return ref;
  }

  testWidgets('only lawyers, only ended calls with a stopped server copy', (tester) async {
    final lawyer = await refFor(tester, role: 'advokat');
    expect(
      ChatCallTranscriptRow.forLine(
        lawyer,
        roomId: 'r1',
        entry: _line(recording: _server),
      ),
      isNotNull,
    );
    expect(
      ChatCallTranscriptRow.forLine(lawyer, roomId: 'r1', entry: _line()),
      isNull,
      reason: 'yozuv yo\'q',
    );
    expect(
      ChatCallTranscriptRow.forLine(
        lawyer,
        roomId: 'r1',
        entry: _line(
          recording: const CallRecordingTag(mode: 'local_audio', status: 'stopped'),
        ),
      ),
      isNull,
      reason: 'telefondagi yozuv',
    );
    expect(
      ChatCallTranscriptRow.forLine(
        lawyer,
        roomId: 'r1',
        entry: _line(recording: _server, kind: CallLineKind.started),
      ),
      isNull,
    );
  });

  testWidgets('a client never gets the row', (tester) async {
    final client = await refFor(tester, role: 'client');
    expect(
      ChatCallTranscriptRow.forLine(
        client,
        roomId: 'r1',
        entry: _line(recording: _server),
      ),
      isNull,
    );
  });

  testWidgets('the row: "Qo\'ng\'iroq matni ›" (48 pt), a saved running job shows a spinner', (tester) async {
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: ChatCallLine(
            entry: _line(recording: _server),
            footer: const ChatCallTranscriptRow(roomId: 'r1', callId: 'c1'),
          ),
        ),
        overrides: [transcriptOwnerProvider.overrideWithValue('me')],
      ),
    );
    expect(find.text("Qo'ng'iroq matni"), findsOneWidget);
    expect(tester.getSize(find.byType(ChatCallTranscriptRow)).height, greaterThanOrEqualTo(48));
    final container = ProviderScope.containerOf(tester.element(find.byType(ChatCallTranscriptRow)));
    container
        .read(transcriptJobsProvider.notifier)
        .put(
          TranscriptJobRecord(
            source: TranscriptSource.callRecording,
            roomId: 'r1',
            itemId: 'c1',
            requestedAt: DateTime(2026, 11, 23),
          ),
        );
    await tester.pump();
    expect(find.text("Matnga o'girilmoqda"), findsOneWidget);
    expect(find.byIcon(AppIcons.hourglass), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'uzoq kutishda to\'xtovsiz kadr yo\'q');
  });

  group('layout with real fonts', () {
    setUpAll(loadPreviewFonts);

    testWidgets('the card with the row at 320–430 pt × 4 languages × text ×1 / ×1.3 / ×2; running too', (tester) async {
      for (final running in [false, true]) {
        for (final width in [320.0, 430.0]) {
          for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
            for (final scale in [1.0, 1.3, 2.0]) {
              tester.view.physicalSize = Size(width * 3, 700 * 3);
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
                  overrides: [transcriptOwnerProvider.overrideWithValue(null)],
                  child: MaterialApp(
                    theme: AppTheme.light(),
                    locale: locale,
                    supportedLocales: AppLocalizations.supportedLocales,
                    localizationsDelegates: const [
                      AppLocalizations.delegate,
                      GlobalMaterialLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                    ],
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: Scaffold(
                      body: Padding(
                        padding: const EdgeInsets.all(12),
                        child: ChatCallLine(
                          entry: _line(recording: _server),
                          onCallBack: () {},
                          footer: const ChatCallTranscriptRow(roomId: 'r1', callId: 'c1'),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              if (running) {
                ProviderScope.containerOf(tester.element(find.byType(ChatCallTranscriptRow)))
                    .read(transcriptJobsProvider.notifier)
                    .put(
                      TranscriptJobRecord(
                        source: TranscriptSource.callRecording,
                        roomId: 'r1',
                        itemId: 'c1',
                        requestedAt: DateTime(2026, 11, 23),
                      ),
                    );
              }
              await tester.pump();
              final where = '$lang $width ×$scale ${running ? 'running' : 'idle'}';
              expect(tester.takeException(), isNull, reason: where);
              for (final e in find.byType(RichText).evaluate()) {
                final p = e.renderObject! as RenderParagraph;
                if (!p.attached || !p.hasSize) continue;
                expect(p.didExceedMaxLines, isFalse, reason: '$where: cut');
                expect(
                  p.getMinIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(p.size.width + 0.5),
                  reason: '$where: "${p.text.toPlainText()}" splits a word',
                );
              }
            }
          }
        }
      }
    });
  });
}
