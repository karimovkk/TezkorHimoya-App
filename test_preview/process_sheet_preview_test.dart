// "Yuborilmoqda…" → "Muvaffaqiyatli!" oynasi (15-band, 2026-11-28, egasi namunasi): uchayotgan samolyot va yashil
// to'lqinli nishon ✓ bilan.
//
//   flutter test test_preview/process_sheet_preview_test.dart
//   → build/previews/process_sheet_{busy,done}_<en>_<til>[_x2][_dark].png
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'preview_harness.dart';

class _Host extends StatelessWidget {
  const _Host({required this.gate});

  final Completer<String> gate;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tezkor Himoya')),
    body: Center(
      child: Builder(
        builder: (context) {
          final l = AppLocalizations.of(context);
          return TextButton(
            onPressed: () => runProcessSheet<String>(
              context,
              task: () => gate.future,
              text: l.supportProcessText,
              doneTitle: l.supportDoneTitle,
              doneText: (_) => l.supportDoneText('S-1042'),
            ),
            child: const Text('open'),
          );
        },
      ),
    ),
  );
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final dark in [false, true]) {
    for (final (width, lang, scale) in [
      (375.0, 'uz', 1.0),
      (430.0, 'ru', 1.0),
      (320.0, 'en', 2.0),
      (393.0, 'uz_Cyrl', 1.0),
    ]) {
      final tag = '${width.toInt()}_$lang${scale > 1 ? '_x2' : ''}${dark ? '_dark' : ''}';
      testWidgets('process sheet $tag', (tester) async {
        tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
        tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
        final gate = Completer<String>();
        final host = await savePreview(
          tester,
          'process_sheet_host_$tag',
          _Host(gate: gate),
          lang: lang,
          dark: dark,
          size: Size(width, 852),
          textScale: scale,
          settle: const Duration(milliseconds: 600),
        );
        host.deleteSync();
        await tester.tap(find.text('open'));
        await captureCurrent(tester, 'process_sheet_busy_$tag', frames: 3);
        expect(tester.takeException(), isNull);
        gate.complete('ok');
        await captureCurrent(tester, 'process_sheet_done_$tag', frames: 6);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
