import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import '../helpers/app_harness.dart';

/// "Yuborilmoqda…" → "Muvaffaqiyatli!" oynasi (15-band, 2026-11-28).
void main() {
  late AppLocalizations l;

  Future<void> open(
    WidgetTester tester, {
    required Future<String> Function() task,
    required void Function(Future<String>) onResult,
    bool reduceMotion = true,
    double width = 390,
    double scale = 1,
  }) async {
    tester.view.physicalSize = Size(width * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appHarness(
        MediaQuery(
          data: MediaQueryData(
            size: Size(width, 844),
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(scale),
          ),
          child: Builder(
            builder: (context) {
              l = AppLocalizations.of(context);
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => onResult(
                      runProcessSheet<String>(
                        context,
                        task: task,
                        text: 'Murojaatingiz operatorga yetkazilmoqda.',
                        doneTitle: l.commonDoneTitle,
                        doneText: (v) => v == 'ok' ? 'Operator tez orada javob beradi.' : '',
                        failed: (v) => v.isEmpty,
                      ),
                    ),
                    child: const Text('go'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('busy → success → "Ajoyib!" returns the value', (tester) async {
    final gate = Completer<String>();
    late Future<String> result;
    await open(tester, task: () => gate.future, onResult: (f) => result = f);

    expect(find.byType(ProcessPlane), findsOneWidget);
    expect(find.text(l.commonProcessing), findsOneWidget);
    expect(find.text('Murojaatingiz operatorga yetkazilmoqda.'), findsOneWidget);
    // Kutishda tugma bosilmaydi va "orqaga" oynani yopmaydi.
    final button = find.byKey(const ValueKey('process-done-button'));
    expect(
      tester.widget<AnimatedOpacity>(find.ancestor(of: button, matching: find.byType(AnimatedOpacity))).opacity,
      0,
    );
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProcessSheet<String>), findsOneWidget);

    gate.complete('ok');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(ProcessBadge), findsOneWidget);
    expect(find.byType(ProcessPlane), findsNothing);
    expect(find.text(l.commonDoneTitle), findsOneWidget);
    expect(find.text('Operator tez orada javob beradi.'), findsOneWidget);
    expect(find.text(l.commonDoneNice), findsOneWidget);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));

    var value = '';
    unawaited(result.then((v) => value = v));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(ProcessSheet<String>), findsNothing);
    expect(value, 'ok');
  });

  testWidgets('the plane stays at least minProcessing on a fast answer', (tester) async {
    await open(tester, task: () async => 'ok', onResult: (_) {}, reduceMotion: false);
    // Javob darhol keldi, lekin samolyot hali turibdi (miltillamasin).
    expect(find.byType(ProcessPlane), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProcessPlane), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(ProcessBadge), findsOneWidget);
  });

  testWidgets('an error closes the sheet at once and reaches the caller', (tester) async {
    final gate = Completer<String>();
    late Future<String> result;
    await open(tester, task: () => gate.future, onResult: (f) => result = f);
    Object? caught;
    unawaited(result.then((_) {}, onError: (Object e) => caught = e));

    gate.completeError(StateError('fail'));
    await tester.pumpAndSettle();
    expect(find.byType(ProcessSheet<String>), findsNothing);
    expect(caught, isA<StateError>());
    expect(tester.takeException(), isNull, reason: 'no uncaught error while the sheet was open');
  });

  testWidgets('failed(value) closes the sheet at once without the success state', (tester) async {
    late Future<String> result;
    await open(tester, task: () async => '', onResult: (f) => result = f);
    await tester.pumpAndSettle();
    expect(find.byType(ProcessSheet<String>), findsNothing);
    expect(find.byType(ProcessBadge), findsNothing);
    var value = 'x';
    unawaited(result.then((v) => value = v));
    await tester.pump();
    expect(value, '');
  });

  testWidgets('real motion: the plane flies while busy, the badge settles', (tester) async {
    final gate = Completer<String>();
    await open(tester, task: () => gate.future, onResult: (_) {}, reduceMotion: false);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the plane animates');
    gate.complete('ok');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(ProcessBadge), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no frames once the badge settled');
  });

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits at $width pt × text $scale', (tester) async {
        await open(tester, task: () async => 'ok', onResult: (_) {}, width: width, scale: scale);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(l.commonDoneNice), findsOneWidget);
      });
    }
  }
}
