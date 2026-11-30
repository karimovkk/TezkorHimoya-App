import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_rec_chip.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_record_action.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_start_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_stop_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_waiting_notice.dart';

import '../../../../test_preview/fakes/recording_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Qo'ng'iroqdagi yozib olish vidjetlari haqiqiy shriftlar bilan, qorong'i
// qo'ng'iroq temasida: 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2.
// Hech bir matn "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi;
// tugmalar ≥ 48 pt; yolg'iz "·" qator boshida/oxirida qolmaydi.

void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
    _expectNoLoneDot(p, where);
  }
}

void _expectNoLoneDot(RenderParagraph p, String where) {
  final text = p.text.toPlainText();
  if (!text.contains('·')) return;
  final painter = TextPainter(
    text: p.text,
    textAlign: p.textAlign,
    textDirection: p.textDirection,
    textScaler: p.textScaler,
    maxLines: p.maxLines,
  )..layout(maxWidth: p.size.width);
  var offset = 0;
  while (offset < text.length) {
    final line = painter.getLineBoundary(TextPosition(offset: offset));
    final s = text.substring(line.start, line.end).trim();
    expect(s.startsWith('·') || s.endsWith('·'), isFalse, reason: '$where: "$text" leaves a lone "·"');
    if (line.end <= offset) break;
    offset = line.end;
    while (offset < text.length && (text[offset] == '\n' || text[offset] == ' ' || text[offset] == '\u00a0')) {
      offset++;
    }
  }
  painter.dispose();
}

void _expectTargets(WidgetTester tester, String where) {
  for (final e in [
    ...find.byType(WideButton).evaluate(),
    ...find.byType(RecCardButton).evaluate(),
    ...find.byType(CallSheetButton).evaluate(),
  ]) {
    final box = e.renderObject! as RenderBox;
    if (!box.attached || !box.hasSize) continue;
    expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: a button is lower than 48 pt');
  }
  for (final e in find.byType(CallRecordAction).evaluate()) {
    final box = e.renderObject! as RenderBox;
    if (!box.hasSize || box.size == Size.zero) continue;
    expect(box.size.shortestSide, greaterThanOrEqualTo(48), reason: '$where: the record button');
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required double width,
  required String lang,
  required double scale,
}) async {
  final height = 900 * scale + 600;
  tester.view.physicalSize = Size(width, height) * 3;
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [recordingFilesProvider.overrideWithValue(FakeRecordingFiles())],
      child: MaterialApp(
        theme: AppTheme.dark(),
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: Theme(data: AppTheme.dark(), child: child),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

/// Qo'ng'iroq ekranining kerakli qismi: AppBar amali, kapsulalar va karta.
Widget _call(CallRecState rec, {Widget? bottom}) => Scaffold(
  appBar: AppBar(
    automaticallyImplyLeading: false,
    centerTitle: true,
    title: const Text('Aziz Karimov'),
    actions: [CallRecordAction(rec: rec, intents: RecIntents.none, live: true)],
  ),
  body: SingleChildScrollView(
    child: Column(
      children: [
        CallRecChip(rec: rec, intents: RecIntents.none),
        if (RecWaitingNotice.shows(rec)) RecWaitingNotice(rec: rec, onCancel: () {}),
        const SizedBox(height: 40),
        ?bottom,
        if (rec.done != null)
          RecDoneCard(done: rec.done!, onDismiss: () {})
        else
          RecPromptCard(rec: rec, intents: RecIntents.none),
      ],
    ),
  ),
);

Widget _sheet(Widget sheet) => Scaffold(
  body: Align(
    alignment: Alignment.bottomCenter,
    child: SingleChildScrollView(child: sheet),
  ),
);

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => CallRecChip.debugClock = () => recPreviewNow);
  tearDown(() => CallRecChip.debugClock = null);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  final screens = <String, CallRecState>{
    'idle': RecStates.idleSeller,
    'waiting seller': RecStates.consentingSeller,
    'waiting client': RecStates.requestingClient,
    'consent': RecStates.consentForClient,
    'ask': RecStates.askForSeller,
    'recording': RecStates.recording,
    'both': RecStates.both,
    'done': RecStates.done,
  };

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('call recording widgets: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          addTearDown(tester.view.reset);
          for (final e in screens.entries) {
            await _pump(tester, _call(e.value), width: width, lang: lang, scale: scale);
            _expectWhole(tester, e.key);
            _expectTargets(tester, e.key);
          }
          for (final audience in RecAudience.values) {
            await _pump(
              tester,
              _sheet(RecStartSheet(audience: audience, video: true, onConfirm: () {}, onCancel: () {})),
              width: width,
              lang: lang,
              scale: scale,
            );
            _expectWhole(tester, 'start sheet ${audience.name}');
            _expectTargets(tester, 'start sheet ${audience.name}');
          }
          await _pump(
            tester,
            _sheet(RecStopSheet(onConfirm: () {}, onCancel: () {})),
            width: width,
            lang: lang,
            scale: scale,
          );
          _expectWhole(tester, 'stop sheet');
          _expectTargets(tester, 'stop sheet');
        });
      }
    }
  }

  testWidgets('prompt buttons stack under 340 pt or from text ×1.3, side by side otherwise', (tester) async {
    addTearDown(tester.view.reset);
    Future<bool> sideBySide(double width, double scale) async {
      await _pump(tester, _call(RecStates.askForSeller), width: width, lang: 'uz', scale: scale);
      final deny = tester.getTopLeft(find.text('Rad etish'));
      final allow = tester.getTopLeft(find.text('Ruxsat berish'));
      return (deny.dy - allow.dy).abs() < 4;
    }

    expect(await sideBySide(393, 1), isTrue);
    expect(await sideBySide(430, 1), isTrue);
    expect(await sideBySide(320, 1), isFalse);
    expect(await sideBySide(393, 1.3), isFalse);
    // Stacked: the main action is on top.
    await _pump(tester, _call(RecStates.askForSeller), width: 320, lang: 'uz', scale: 1);
    expect(tester.getTopLeft(find.text('Ruxsat berish')).dy, lessThan(tester.getTopLeft(find.text('Rad etish')).dy));
  });
}
