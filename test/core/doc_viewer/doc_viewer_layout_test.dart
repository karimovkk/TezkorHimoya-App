import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_mode_switch.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_action_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_header.dart';

import '../../../test_preview/fakes/doc_viewer_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Hujjat ko'ruvchisi haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en
// × tizim matni ×1 / ×1,3 / ×2 — "Varaq" va "O'qish" rejimlarida hech narsa
// toshmaydi, "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi; boshqaruv va
// tugmalar ekranda, bosiladigan joylar ≥ 48 pt.

const _widths = [320.0, 360.0, 393.0, 430.0];
const _langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const _scales = [1.0, 1.3, 2.0];

/// Chaqiruvchi beradigan matnlar (har tilda — documents bo'limidagidek uzunlikda).
const _labels = {
  'uz': (
    title: docViewerLatnTitle,
    subtitle: 'Namuna',
    download: 'Toza shablonni yuklab olish',
    start: "To'ldirishni boshlash",
  ),
  'uz_Cyrl': (
    title: docViewerCyrlTitle,
    subtitle: 'Намуна',
    download: 'Тоза шаблонни юклаб олиш',
    start: 'Тўлдиришни бошлаш',
  ),
  'ru': (title: docViewerCyrlTitle, subtitle: 'Образец', download: 'Скачать чистый шаблон', start: 'Начать заполнение'),
  'en': (
    title: docViewerCyrlTitle,
    subtitle: 'Sample',
    download: 'Download the blank template',
    start: 'Start filling in',
  ),
};

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required String lang,
  required double scale,
  required DocViewerMode mode,
  double height = 760,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final t = _labels[lang]!;
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: previewLocale(lang),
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
        home: DocViewerScreen(
          args: DocViewerArgs(
            title: t.title,
            subtitle: t.subtitle,
            source: const DocSource.text(docViewerCyrlText),
            protected: true,
            initialMode: mode,
            actions: [
              DocViewerAction(label: t.download, icon: AppIcons.download, onPressed: (_) {}),
              DocViewerAction(label: t.start, icon: AppIcons.editNote, primary: true, onPressed: (_) {}),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Matnlar butun, ekran ichida; hujjat matni so'z o'rtasidan bo'linmaydi.
void _expectWhole(WidgetTester tester, String where, double width) {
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
  for (final e in find.byType(DocText).evaluate()) {
    final r = e.renderObject! as RenderDocText;
    if (!r.attached || !r.hasSize) continue;
    final label = r.span.toPlainText(includePlaceholders: false);
    expect(r.debugLongestWord, lessThanOrEqualTo(r.size.width + 0.5), reason: '$where: "$label" splits a word');
    final rect = MatrixUtils.transformRect(r.getTransformTo(null), Offset.zero & r.size);
    expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$where: "$label" leaves the screen');
    expect(rect.right, lessThanOrEqualTo(width + 0.5), reason: '$where: "$label" leaves the screen');
  }
}

/// Sarlavha, boshqaruv va pastki panel ekranda; tugmalar ≥ 48 pt.
void _expectChrome(WidgetTester tester, String where, double width) {
  for (final type in [DocViewerHeader, DocModeSwitch, DocViewerActionBar]) {
    final rect = tester.getRect(find.byType(type));
    expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$where: $type');
    expect(rect.right, lessThanOrEqualTo(width + 0.5), reason: '$where: $type');
  }
  expect(tester.getSize(find.byType(DocModeSwitch)).height, greaterThanOrEqualTo(48), reason: where);
  for (final e
      in find.descendant(of: find.byType(DocViewerActionBar), matching: find.byType(ButtonStyleButton)).evaluate()) {
    expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: button height');
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final lang in _langs) {
    testWidgets('pages: header, switch and actions fit — $lang', (tester) async {
      for (final width in _widths) {
        for (final scale in _scales) {
          final where = 'pages $lang ${width.toInt()} ×$scale';
          await _pump(tester, width: width, lang: lang, scale: scale, mode: DocViewerMode.pages);
          _expectWhole(tester, where, width);
          _expectChrome(tester, where, width);
          await _close(tester);
        }
      }
    });

    testWidgets('reading: the whole document reflows without overflow or split words — $lang', (tester) async {
      for (final width in _widths) {
        for (final scale in _scales) {
          final where = 'reading $lang ${width.toInt()} ×$scale';
          await _pump(tester, width: width, lang: lang, scale: scale, mode: DocViewerMode.reading);
          _expectChrome(tester, where, width);
          // Hujjat oxirigacha suriladi — har bo'lak tekshiriladi.
          final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
          for (var step = 0; step < 60; step++) {
            _expectWhole(tester, '$where @${position.pixels.round()}', width);
            if (position.pixels >= position.maxScrollExtent - 0.5) break;
            position.jumpTo(math.min(position.maxScrollExtent, position.pixels + position.viewportDimension * 0.8));
            await tester.pump();
          }
          await _close(tester);
        }
      }
    });
  }
}
