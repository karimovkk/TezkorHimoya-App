import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_hooks.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_rec_chip.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_record_action.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_dot.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_notice_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_waiting_notice.dart';

import '../../../../test_preview/fakes/recording_fakes.dart';
import '../../../helpers/app_harness.dart';
import 'rec_fakes.dart';

/// Chaqirilgan amallar.
class _Intents {
  final calls = <String>[];

  late final intents = RecIntents(
    start: () async => calls.add('start'),
    stop: () async => calls.add('stop'),
    cancel: () => calls.add('cancel'),
    answerApprover: (id, ok) async => calls.add('approver $id $ok'),
    answerConsent: (id, ok) async => calls.add('consent $id $ok'),
    dismissDone: () => calls.add('dismiss'),
  );
}

Widget _call(Widget child) => Theme(
  data: AppTheme.dark(),
  child: Scaffold(body: Center(child: child)),
);

Future<void> _pumpAction(
  WidgetTester tester,
  CallRecState rec,
  _Intents i, {
  bool live = true,
  bool reconnecting = false,
  bool video = false,
}) async {
  await tester.pumpWidget(
    appHarness(
      _call(CallRecordAction(rec: rec, intents: i.intents, live: live, reconnecting: reconnecting, video: video)),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(() => CallRecChip.debugClock = () => recPreviewNow);
  tearDown(() => CallRecChip.debugClock = null);

  group('CallRecordAction', () {
    testWidgets('idle seller: the start sheet asks for consent and mentions the web-client rule', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.idleSeller, i, video: true);
      expect(tester.getSize(find.byType(CallRecordAction)), const Size(48, 48));
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuvni yozib olasizmi?'), findsOneWidget);
      expect(find.textContaining('Avval mijozdan rozilik'), findsOneWidget);
      expect(find.textContaining('veb-saytdan kirgan'), findsOneWidget);
      expect(find.text("Video yozilmaydi."), findsOneWidget);
      await tester.tap(find.text("Rozilik so'rash"));
      await tester.pumpAndSettle();
      expect(i.calls, ['start']);
    });

    testWidgets('cancel in the start sheet does nothing', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.idleClient, i);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      expect(find.text("Ruxsat so'rash"), findsOneWidget);
      expect(find.textContaining('veb-saytdan'), findsNothing);
      await tester.tap(find.text('Bekor qilish'));
      await tester.pumpAndSettle();
      expect(i.calls, isEmpty);
    });

    testWidgets('a client with no lawyer in the call: no sheet, start() explains why', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, const CallRecState(audience: RecAudience.clientNoApprover, canStart: true), i);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuvni yozib olasizmi?'), findsNothing);
      expect(i.calls, ['start']);
    });

    testWidgets('recording: red stop → stop sheet → stop and save', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.recording, i);
      expect(find.bySemanticsLabel("Yozib olishni to'xtatish"), findsOneWidget);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      expect(find.text("Yozib olishni to'xtatish"), findsOneWidget);
      await tester.tap(find.text("To'xtatish va saqlash"));
      await tester.pumpAndSettle();
      expect(i.calls, ['stop']);
    });

    testWidgets('the open stop sheet closes itself once the recording stops on its own', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.recording, i);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      expect(find.text("Yozib olishni to'xtatish"), findsOneWidget);
      await _pumpAction(tester, RecStates.done, i);
      await tester.pumpAndSettle();
      expect(find.text("Yozib olishni to'xtatish"), findsNothing);
      expect(i.calls, isEmpty, reason: 'nothing is stopped twice');
    });

    testWidgets('the open start sheet closes when the call drops out of "live"', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.idleSeller, i);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
      await _pumpAction(tester, RecStates.idleSeller, i, live: false);
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuvni yozib olasizmi?'), findsNothing);
      expect(find.byType(CallRecordAction), findsOneWidget);
      expect(tester.getSize(find.byType(CallRecordAction)), Size.zero, reason: 'hidden outside a live call');
      expect(i.calls, isEmpty);
    });

    testWidgets('waiting shows progress and is not tappable; reconnecting disables start', (tester) async {
      final i = _Intents();
      await _pumpAction(tester, RecStates.consentingSeller, i);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(BottomSheet), findsNothing);
      await _pumpAction(tester, RecStates.idleSeller, i, live: false, reconnecting: true);
      await tester.tap(find.byType(CallRecordAction));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(BottomSheet), findsNothing);
      expect(i.calls, isEmpty);
    });
  });

  group('CallRecChip', () {
    testWidgets('mine: tabular timer, tap → stop sheet; others: names, live region', (tester) async {
      final i = _Intents();
      await tester.pumpWidget(appHarness(_call(CallRecChip(rec: RecStates.both, intents: i.intents))));
      await tester.pump();
      expect(find.text('Yozilmoqda · 12:05'), findsOneWidget);
      expect(find.text('Salim Nazarov, Malika Yusupova uchrashuvni yozib olmoqda'), findsOneWidget);
      final live = tester.getSemantics(find.text('Salim Nazarov, Malika Yusupova uchrashuvni yozib olmoqda'));
      expect(live.flagsCollection.isLiveRegion, isTrue);
      await tester.tap(find.text('Yozilmoqda · 12:05'));
      await tester.pumpAndSettle();
      expect(find.text("Yozib olishni to'xtatish"), findsOneWidget);
      await tester.tap(find.text("To'xtatish va saqlash"));
      await tester.pumpAndSettle();
      expect(i.calls, ['stop']);
    });

    testWidgets('nobody records → nothing drawn', (tester) async {
      await tester.pumpWidget(appHarness(_call(CallRecChip(rec: RecStates.idleSeller, intents: RecIntents.none))));
      expect(find.byType(RecDot), findsNothing);
    });
  });

  group('RecPromptCard', () {
    testWidgets('lawyer card: Deny | Allow', (tester) async {
      final i = _Intents();
      await tester.pumpWidget(appHarness(_call(RecPromptCard(rec: RecStates.askForSeller, intents: i.intents))));
      await tester.pumpAndSettle();
      expect(find.text("Aziz Karimov yozib olishga ruxsat so'rayapti"), findsOneWidget);
      expect(find.text('33\u00a0s'), findsOneWidget);
      await tester.tap(find.text('Rad etish'));
      await tester.tap(find.text('Ruxsat berish'));
      expect(i.calls, ['approver c1 false', 'approver c1 true']);
    });

    testWidgets('client card: No | Yes', (tester) async {
      final i = _Intents();
      await tester.pumpWidget(appHarness(_call(RecPromptCard(rec: RecStates.consentForClient, intents: i.intents))));
      await tester.pumpAndSettle();
      expect(find.text('Salim Nazarov suhbatni yozib olmoqchi'), findsOneWidget);
      await tester.tap(find.text('Roziman'));
      await tester.tap(find.text('Rozi emasman'));
      expect(i.calls, ['consent a1b2c3d4 true', 'consent a1b2c3d4 false']);
    });

    testWidgets('my waiting is a notice (not this card): seconds left and cancel', (tester) async {
      final i = _Intents();
      await tester.pumpWidget(
        appHarness(
          _call(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RecPromptCard(rec: RecStates.requestingClient, intents: i.intents),
                RecWaitingNotice(rec: RecStates.requestingClient, onCancel: i.intents.cancel),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RecCard), findsNothing, reason: 'the card is for requests to me only');
      expect(find.text('Advokat ruxsati kutilmoqda'), findsOneWidget);
      expect(find.text('24\u00a0s'), findsOneWidget);
      expect(tester.getSize(find.text('Bekor qilish')).height, lessThan(48));
      final cancel = find.ancestor(of: find.text('Bekor qilish'), matching: find.byType(GestureDetector)).first;
      expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Bekor qilish'));
      expect(i.calls, ['cancel']);
      await tester.pumpWidget(
        appHarness(_call(RecWaitingNotice(rec: RecStates.consentingSeller, onCancel: i.intents.cancel))),
      );
      await tester.pump();
      expect(find.text('Mijoz roziligi kutilmoqda'), findsOneWidget);
      await tester.pumpWidget(appHarness(_call(RecWaitingNotice(rec: RecStates.recording, onCancel: () {}))));
      expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'nothing to wait for');
    });

    testWidgets('nothing to ask → nothing drawn', (tester) async {
      await tester.pumpWidget(appHarness(_call(RecPromptCard(rec: RecStates.recording, intents: RecIntents.none))));
      expect(find.byType(RecPromptCard), findsOneWidget);
      expect(find.text('Rad etish'), findsNothing);
    });
  });

  group('RecDoneCard', () {
    testWidgets('saved: duration, size, where; share with a friendly name; dismiss', (tester) async {
      final files = FakeRecordingFiles();
      var dismissed = false;
      await tester.pumpWidget(
        appHarness(
          _call(RecDoneCard(done: RecStates.done.done!, onDismiss: () => dismissed = true)),
          overrides: [recordingFilesProvider.overrideWithValue(files)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Yozuv saqlandi · 01:23'), findsOneWidget);
      expect(find.textContaining('bo\'limida'), findsOneWidget);
      await tester.tap(find.text('Ulashish'));
      await tester.pumpAndSettle();
      expect(files.shared.single.path, '/fake/recordings/d1.wav');
      expect(files.shared.single.name, startsWith('TezkorHimoya-Aziz-Karimov-2026-11-21-'));
      expect(files.shared.single.name, endsWith('.wav'));
      await tester.tap(find.byTooltip('Yopish'));
      expect(dismissed, isTrue);
    });

    testWidgets('share failure → short message', (tester) async {
      final files = FakeRecordingFiles(ok: false);
      await tester.pumpWidget(
        appHarness(
          _call(RecDoneCard(done: RecStates.done.done!, onDismiss: () {})),
          overrides: [recordingFilesProvider.overrideWithValue(files)],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ulashish'));
      await tester.pump();
      expect(find.text('Ulashib bo\'lmadi'), findsOneWidget);
    });

    testWidgets('after-call snack with "Ochish"', (tester) async {
      final messenger = GlobalKey<ScaffoldMessengerState>();
      var opened = false;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            scaffoldMessengerKey: messenger,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('uz'),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showRecordingSavedSnack(
                    messenger.currentState,
                    AppLocalizations.of(context),
                    RecStates.done.done!,
                    onOpen: () => opened = true,
                  ),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('Uchrashuv yozuvi saqlandi · 01:23'), findsOneWidget);
      await tester.tap(find.text('Ochish'));
      expect(opened, isTrue);
    });
  });

  testWidgets('RecDot blinks only when motion is allowed', (tester) async {
    await tester.pumpWidget(appHarness(const Center(child: RecDot())));
    double opacity() => tester.widget<Opacity>(find.byType(Opacity)).opacity;
    expect(opacity(), 1);
    await tester.pump(RecDot.on);
    expect(opacity(), 0.35);
    await tester.pump(RecDot.off);
    expect(opacity(), 1);
    await tester.pumpWidget(
      appHarness(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Center(child: RecDot()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(opacity(), 1);
  });

  testWidgets('every notice has a text in every language, with the name', (tester) async {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      final parts = lang.split('_');
      final l = await AppLocalizations.delegate.load(
        parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(lang),
      );
      for (final kind in RecNoticeKind.values) {
        final t = callRecordingNoticeText(l, RecNotice(kind, name: 'Zebo', seq: 1));
        expect(t.trim(), isNotEmpty, reason: '$lang ${kind.name}');
        expect(t.contains('…'), isFalse);
        expect(t.toLowerCase().contains('server') || t.toLowerCase().contains('сервер'), isFalse);
      }
      final someone = callRecordingNoticeText(l, const RecNotice(RecNoticeKind.startedBy, seq: 2));
      expect(someone, contains(l.callsSomeone));
    }
  });

  test('RecHooks.wire forwards room events to the current recording; endThenDisconnect keeps the order', () async {
    final emitter = lk.EventsEmitter<lk.RoomEvent>();
    final listener = lk.EventsListener<lk.RoomEvent>(emitter);
    final side = RecSide(FakeAsync());
    CallRecording? current;
    RecHooks.wire(listener, () => current);
    // ignore: invalid_use_of_internal_member
    emitter.emit(const lk.RoomReconnectedEvent());
    await Future<void>.delayed(Duration.zero);
    current = side.rec;
    side.rec.start();
    await Future<void>.delayed(Duration.zero);
    expect(side.state.isRecording, isTrue);
    final before = side.recorder.setSourcesCalls.length;
    // ignore: invalid_use_of_internal_member
    emitter.emit(const lk.RoomReconnectedEvent());
    await Future<void>.delayed(Duration.zero);
    expect(side.recorder.setSourcesCalls.length, before + 1);
    final order = <String>[];
    side.log.events.clear();
    await RecHooks.endThenDisconnect(side.rec, () async => side.log.events.add('disconnect'));
    order.addAll(side.log.events);
    expect(order.indexOf('recorder.stop'), lessThan(order.indexOf('disconnect')));
    expect(RecHooks.isRecordingEvent('call.recording_started'), isTrue);
    expect(RecHooks.isRecordingEvent('call.ended'), isFalse);
    side.rec.dispose();
    await listener.dispose();
    await emitter.dispose();
  });
}
