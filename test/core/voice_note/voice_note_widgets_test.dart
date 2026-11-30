// Ovozli xabar vidjetlari: pleer (o'ynatish, surish, tezlik, yuklanmoqda,
// qayta urinish) va yozish paneli (holatlar, pauza, eshitib ko'rish,
// yuborish, o'chirish, fonga o'tganda pauza). Joylashuv — haqiqiy shriftlar
// bilan 320/375/393/430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2 ×
// yorug' / qorong'i: hech narsa toshmaydi, "…" yo'q, bosish joylari ≥ 48 pt.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_recorder_bar.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'fake_voice_platform.dart';
import 'voice_harness.dart';

const _note = VoiceNoteFile(
  path: '/tmp/voice_notes/voice-1.m4a',
  name: 'voice-1.m4a',
  size: 33000,
  duration: Duration(seconds: 42),
  levels: [0.2, 0.5, 0.8, 0.6, 0.3, 0.9, 0.4, 0.7],
);

const _recording = VoiceRecorderState(
  phase: VoiceRecPhase.recording,
  elapsed: Duration(minutes: 9, seconds: 41),
  levels: [0.3, 0.6, 0.9, 0.5, 0.2, 0.8, 0.6, 0.4, 0.7],
);

const _review = VoiceRecorderState(
  phase: VoiceRecPhase.review,
  elapsed: Duration(minutes: 10),
  note: _note,
  limitReached: true,
);

Widget _bubbleLike(Widget child, {required bool mine}) => Builder(
  builder: (context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
        decoration: BoxDecoration(color: mine ? cs.primary : cs.surface, borderRadius: BorderRadius.circular(18)),
        child: IntrinsicWidth(child: child),
      ),
    );
  },
);

void main() {
  setUpAll(loadPreviewFonts);
  late FakeVoicePlatform platform;
  setUp(() => platform = FakeVoicePlatform());

  Future<VoiceClip> clip() async => VoiceClip(bytes: Uint8List.fromList([1, 2, 3]), hint: 'm4a');

  group('player', () {
    testWidgets('play → pause, the clock runs, speed chip cycles 1× · 1,5× · 2×', (tester) async {
      await pumpVoice(
        tester,
        _bubbleLike(VoiceNotePlayerView(id: 'v1', load: clip, duration: const Duration(seconds: 42)), mine: false),
        overrides: voiceOverrides(platform),
      );
      expect(find.text('0:42'), findsOneWidget);
      expect(find.byTooltip('Tinglash'), findsOneWidget);
      await tester.tap(find.byTooltip('Tinglash'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(platform.count('play'), 1);
      expect(find.byTooltip('Pauza'), findsOneWidget);
      expect(find.text('0:00'), findsOneWidget, reason: 'while playing — elapsed time');
      await tester.tap(find.text('1×'));
      await tester.pump();
      expect(find.text('1,5×'), findsOneWidget);
      expect(platform.rates.last, 1.5);
      await tester.tap(find.text('1,5×'));
      await tester.pump();
      expect(find.text('2×'), findsOneWidget);
      await tester.tap(find.byTooltip('Pauza'));
      await tester.pump();
      expect(platform.count('pause'), 1);
      expect(find.byTooltip('Tinglash'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping the waveform seeks there (an idle note starts from that point)', (tester) async {
      await pumpVoice(
        tester,
        _bubbleLike(VoiceNotePlayerView(id: 'v1', load: clip, duration: const Duration(seconds: 40)), mine: true),
        overrides: voiceOverrides(platform),
      );
      final wave = find.bySemanticsLabel('Ovozli xabar joyi');
      final box = tester.getRect(wave);
      await tester.tapAt(Offset(box.left + box.width * 0.75, box.center.dy));
      await tester.pump();
      expect(platform.seeks.single.inMilliseconds, closeTo(31500, 1500));
      expect(platform.count('play'), 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('not ready: a spinner; failed: "Qayta urinish" calls onRetry', (tester) async {
      var retries = 0;
      await pumpVoice(
        tester,
        Column(
          children: [
            const VoiceNotePlayerView(id: 'wait', load: null),
            VoiceNotePlayerView(id: 'bad', load: null, failed: true, onRetry: () => retries++),
          ],
        ),
        overrides: voiceOverrides(platform),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byTooltip('Qayta urinish'));
      await tester.pump();
      expect(retries, 1);
      expect(platform.calls, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('recorder bar', () {
    late Directory root;
    setUp(() {
      root = Directory.systemTemp.createTempSync('voice_bar_test');
      Directory('${root.path}/voice_notes').createSync();
    });
    tearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    List<Override> overrides() => [
      ...voiceOverrides(platform),
      voiceNoteDirProvider.overrideWithValue(() async => Directory('${root.path}/voice_notes')),
    ];

    Future<ProviderContainer> start(WidgetTester tester, void Function(VoiceNoteFile) onSend) async {
      await pumpVoice(
        tester,
        Align(
          alignment: Alignment.bottomCenter,
          child: VoiceNoteRecorderBar(onSend: onSend),
        ),
        overrides: overrides(),
      );
      final c = ProviderScope.containerOf(tester.element(find.byType(VoiceNoteRecorderBar)));
      await c.read(voiceRecorderProvider.notifier).start();
      await tester.pump();
      return c;
    }

    testWidgets('recording → pause → resume → stop → review → send hands the note over', (tester) async {
      VoiceNoteFile? sent;
      final c = await start(tester, (n) => sent = n);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('0:01'), findsOneWidget);
      expect(find.text('Yozilmoqda · 10 daqiqagacha'), findsOneWidget);
      await tester.tap(find.byTooltip('Pauza'));
      await tester.pump();
      expect(find.text('Pauza · davom ettirish mumkin'), findsOneWidget);
      await tester.tap(find.byTooltip('Davom ettirish'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byTooltip("To'xtatib eshitish"));
      await tester.pump();
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.review);
      expect(find.text("Yuborishdan oldin eshitib ko'ring"), findsOneWidget);
      expect(find.byType(VoiceNotePlayerView), findsOneWidget);
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pump();
      expect(sent?.duration, const Duration(milliseconds: 1500));
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('send straight from recording; discard throws the recording away', (tester) async {
      VoiceNoteFile? sent;
      final c = await start(tester, (n) => sent = n);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pump();
      expect(sent, isNotNull);
      await c.read(voiceRecorderProvider.notifier).start();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip("Yozuvni o'chirish"));
      await tester.pump();
      expect(platform.count('cancelRecording'), 1);
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the last 30 seconds count down', (tester) async {
      platform.step = const Duration(seconds: 1);
      platform.elapsed = Duration.zero;
      await start(tester, (_) {});
      platform.elapsed = const Duration(minutes: 9, seconds: 40);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('19 soniya qoldi'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the app going to the background pauses the microphone', (tester) async {
      final c = await start(tester, (_) {});
      await tester.pump(const Duration(milliseconds: 300));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.paused);
      expect(platform.count('pauseRecording'), 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('layout', () {
    const widths = [320.0, 375.0, 393.0, 430.0];
    const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
    const scales = [1.0, 1.3, 2.0];

    for (final dark in [false, true]) {
      testWidgets('player in both bubbles and the recorder bar fit${dark ? ' (dark)' : ''}', (tester) async {
        for (final width in widths) {
          for (final lang in langs) {
            for (final scale in scales) {
              for (final state in [_recording, _review]) {
                final where = '$width pt · $lang · ×$scale · ${state.phase.name}';
                await pumpVoice(
                  tester,
                  ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      _bubbleLike(
                        VoiceNotePlayerView(id: 'a', load: clip, duration: const Duration(minutes: 9, seconds: 59)),
                        mine: true,
                      ),
                      const SizedBox(height: 8),
                      _bubbleLike(
                        VoiceNotePlayerView(id: 'b', load: clip, duration: const Duration(seconds: 7)),
                        mine: false,
                      ),
                      const SizedBox(height: 24),
                      const VoiceNoteRecorderBar(onSend: _ignore),
                    ],
                  ),
                  overrides: [
                    ...voiceOverrides(platform),
                    voiceRecorderProvider.overrideWith(() => FixedRecorder(state)),
                  ],
                  width: width,
                  height: 900,
                  lang: lang,
                  scale: scale,
                  dark: dark,
                );
                expectWhole(tester, where);
                if (scale == 1.0 && lang == 'uz') await expectTargets(tester, where);
              }
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}

void _ignore(VoiceNoteFile _) {}
