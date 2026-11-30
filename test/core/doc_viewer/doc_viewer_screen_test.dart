import 'dart:async';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_image_page.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_mode_switch.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_page_counter.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_header.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';

import '../../../test_preview/fakes/doc_viewer_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../../helpers/screen_privacy_fake.dart';

// Hujjat ko'ruvchisi sahifasi (haqiqiy shriftlar bilan, tarmoq yo'q):
// rejimlar, sanoq, ikki marta bosish, himoya, yuklash/xato, PDF varaqlari,
// sahifaning o'zini yopishi, ekran o'quvchi va matn kattaligi.

late AppLocalizations l;

/// Ilova temasi va tilida; [home] dan "open" tugmasi ko'ruvchini ochadi.
Future<void> _pump(
  WidgetTester tester,
  DocViewerArgs? args, {
  Size size = const Size(393, 852),
  double textScale = 1,
  bool reduceMotion = false,
  List<Override> overrides = const [],
  bool viaButton = false,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
          child: child!,
        ),
        home: viaButton
            ? Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => DocViewerScreen(args: args))),
                      child: const Text('open'),
                    ),
                  ),
                ),
              )
            : DocViewerScreen(args: args),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

DocViewerArgs _args({
  DocSource source = const DocSource.text(docViewerCyrlText),
  bool protected = false,
  DocViewerMode mode = DocViewerMode.pages,
  List<DocViewerAction>? actions,
  Widget? banner,
}) => DocViewerArgs(
  title: docViewerCyrlTitle,
  subtitle: 'Namuna',
  source: source,
  protected: protected,
  initialMode: mode,
  banner: banner,
  actions:
      actions ??
      [
        DocViewerAction(label: 'Ulashish', icon: AppIcons.share, exports: true, onPressed: (_) {}),
        DocViewerAction(label: "To'ldirishni boshlash", icon: AppIcons.editNote, primary: true, onPressed: (_) {}),
      ],
);

/// Kvadrat tugma ko'rsatmasi (`find.byTooltip` `material_ui` Tooltip'ini ekran
/// o'quvchisiz ko'rmaydi).
Finder _tooltip(String message) => find.byWidgetPredicate((w) => w is Tooltip && w.message == message);

double _scale(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .getMaxScaleOnAxis();

Future<void> _doubleTap(WidgetTester tester) async {
  final at = tester.getCenter(find.byType(DocPagesView));
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 60));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

/// Suzuvchi boshqaruv ko'rinadimi (yashirilganda — shaffof va bosilmaydi).
bool _chromeShown(WidgetTester tester) {
  final opacity = tester.widget<AnimatedOpacity>(
    find.ancestor(of: find.byType(DocModeSwitch), matching: find.byType(AnimatedOpacity)).first,
  );
  return opacity.opacity == 1;
}

/// PDF o'rnida: 3 ta A4 varaq, rasm — bir rangli to'rtburchak.
class _FakeImages implements DocPageImages {
  final rendered = <int>[];
  bool disposed = false;

  @override
  int get pageCount => 3;

  @override
  ui.Size pageSizePt(int index) => const ui.Size(595, 842);

  @override
  Future<ui.Image> render(int index, double widthPx) async {
    rendered.add(index);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 10, 14), ui.Paint()..color = const Color(0xFF808080));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(10, 14);
    picture.dispose();
    return image;
  }

  @override
  void dispose() => disposed = true;
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  testWidgets('opens on the original A4 pages; switches to reading and back', (tester) async {
    await _pump(tester, _args());
    expect(find.byType(DocPagesView), findsOneWidget);
    expect(find.byType(DocSheet), findsNWidgets(2));
    expect(find.text('Namuna · ${l.docViewerPages(2)}'), findsOneWidget);
    expect(find.text(l.docViewerModePagesAt(1, 2)), findsOneWidget);
    expect(find.text(docViewerCyrlTitle), findsOneWidget);

    await tester.tap(find.text(l.docViewerModeReading));
    await tester.pumpAndSettle();
    expect(find.byType(DocReadingView), findsOneWidget);
    expect(find.byType(DocPagesView), findsNothing);
    expect(find.text(l.docViewerModePages), findsOneWidget);

    await tester.tap(find.text(l.docViewerModePages));
    await tester.pumpAndSettle();
    expect(find.byType(DocPagesView), findsOneWidget);
    await _close(tester);
  });

  testWidgets('the page counter follows the scroll; the switch hides on scroll down and returns on scroll up', (
    tester,
  ) async {
    await _pump(tester, _args());
    expect(_chromeShown(tester), isTrue);
    // Oxirigacha emas (oxirida boshqaruv doim ko'rinadi), lekin 2-varaq ekranning yuqori uchdan birida.
    await tester.timedDrag(find.byType(DocPagesView), const Offset(0, -380), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(l.docViewerModePagesAt(2, 2)), findsOneWidget);
    expect(_chromeShown(tester), isFalse);
    // Yashirin boshqaruv bosilmaydi.
    expect(find.text(l.docViewerModeReading).hitTestable(), findsNothing);

    await tester.drag(find.byType(DocPagesView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(_chromeShown(tester), isTrue);
    await _close(tester);
  });

  testWidgets('scrolling down compacts the header (subtitle and banner fold away); scrolling up restores it', (
    tester,
  ) async {
    await _pump(
      tester,
      _args(banner: const SizedBox(key: ValueKey('banner'), height: 40)),
      size: const Size(320, 640),
      textScale: 2,
    );
    DocViewerHeader header() => tester.widget<DocViewerHeader>(find.byType(DocViewerHeader));
    final full = tester.getSize(find.byType(DocViewerHeader)).height;
    expect(header().compact, isFalse);
    expect(find.textContaining('Namuna ·'), findsOneWidget);
    expect(find.byKey(const ValueKey('banner')), findsOneWidget);

    await tester.timedDrag(find.byType(DocPagesView), const Offset(0, -300), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(header().compact, isTrue);
    expect(find.textContaining('Namuna ·'), findsNothing);
    expect(find.byKey(const ValueKey('banner')), findsNothing);
    expect(tester.getSize(find.byType(DocViewerHeader)).height, lessThan(full - 20));
    expect(tester.takeException(), isNull);
    // Nom baribir to'liq (kesilmaydi).
    expect(find.text(docViewerCyrlTitle), findsOneWidget);

    await tester.drag(find.byType(DocPagesView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(header().compact, isFalse);
    expect(find.byKey(const ValueKey('banner')), findsOneWidget);
    await _close(tester);
  });

  testWidgets('a file that cannot be read: "could not open", the reason and a Share hint — no useless retry', (
    tester,
  ) async {
    Future<void> show(DocFileProblem problem, {required bool share}) async {
      // Har safar yangi sahifa (manba bir marta o'qiladi).
      await tester.pumpWidget(const SizedBox());
      await _pump(
        tester,
        DocViewerArgs(
          title: 'Shartnoma',
          source: DocSource.load(() async => throw DocFileException(problem)),
          actions: [
            if (share) DocViewerAction(label: 'Ulashish', icon: AppIcons.share, exports: true, onPressed: (_) {}),
          ],
        ),
      );
    }

    await show(DocFileProblem.encrypted, share: true);
    expect(find.text(l.docViewerFileErrorTitle), findsOneWidget);
    expect(find.text('${l.docViewerFileEncrypted} ${l.docViewerFileShareHint}'), findsOneWidget);
    expect(find.text(l.commonRetry), findsNothing);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Ulashish'), findsOneWidget);

    await show(DocFileProblem.unsupported, share: false);
    expect(find.text(l.docViewerFileUnsupported), findsOneWidget, reason: 'no Share — no hint');

    // Tarmoq xatosi — avvalgidek "Qayta urinish".
    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      DocViewerArgs(
        title: 'Shartnoma',
        source: DocSource.load(() async => throw ApiError(0, message: 'x')),
      ),
    );
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(l.commonRetry), findsOneWidget);
    await _close(tester);
  });

  testWidgets('more than ${DocViewerScreen.maxPages} pages: "too large" instead of a frozen phone', (tester) async {
    final blocks = <DocBlock>[
      for (var i = 0; i <= DocViewerScreen.maxPages + 5; i++) ...[
        DocParagraph([DocRun('Bet $i')]),
        const DocPageBreak(),
      ],
    ];
    await _pump(tester, DocViewerArgs(title: 'Katta', source: DocSource.blocks(blocks)));
    expect(find.text(l.docViewerFileTooLarge), findsOneWidget);
    expect(find.byType(DocPagesView), findsNothing);

    // Chegarada — ko'rsatiladi.
    await tester.pumpWidget(const SizedBox());
    final fits = <DocBlock>[
      for (var i = 0; i < 40; i++) ...[
        DocParagraph([DocRun('Bet $i')]),
        const DocPageBreak(),
      ],
    ];
    await _pump(tester, DocViewerArgs(title: 'Oddiy', source: DocSource.blocks(fits)));
    expect(find.byType(DocPagesView), findsOneWidget);
    // Uzoqdagi varaqlar matni chizilmaydi (bo'sh oq varaq), ekran o'quvchiga matni beriladi.
    final sheets = tester.widgetList<DocSheet>(find.byType(DocSheet, skipOffstage: false)).toList();
    expect(sheets.first.paint, isTrue);
    expect(sheets.last.paint, isFalse);
    expect(sheets.last.semanticsLabel, contains('Bet 39'));
    await _close(tester);
  });

  testWidgets('a long document: skeleton while the page opens, then laid out in slices (same pages)', (tester) async {
    final long = docViewerLongText(220);
    expect(long.length, greaterThan(DocViewerScreen.heavyChars));
    await _pump(tester, _args(source: DocSource.text(long)), viaButton: true);
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(DocViewerSkeleton), findsOneWidget, reason: 'not laid out during the page transition');
    expect(find.byType(DocPagesView), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerSkeleton), findsNothing);
    expect(find.byType(DocPagesView), findsOneWidget);
    final whole = DocLayout.of(parseDocText(long));
    addTearDown(whole.dispose);
    expect(find.text('Namuna · ${l.docViewerPages(whole.pageCount)}'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('double tap fits the text column to the screen; another double tap returns to 1×', (tester) async {
    await _pump(tester, _args());
    expect(_scale(tester), 1);
    await _doubleTap(tester);
    // 393 pt: varaq 361, matn ustuni (30 va 15 mm hoshiyasiz) ~284 → (393 / 304) ≈ 1,29.
    expect(_scale(tester), closeTo(393 / (361 * (1 - 45 / 210) + 20), 0.01));
    // Kattalashtirish surish emas — boshqaruv joyida.
    expect(_chromeShown(tester), isTrue);
    await _doubleTap(tester);
    expect(_scale(tester), closeTo(1, 0.001));
    await _close(tester);
  });

  testWidgets('reduce motion: double tap zooms at once', (tester) async {
    await _pump(tester, _args(), reduceMotion: true);
    final at = tester.getCenter(find.byType(DocPagesView));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pump();
    expect(_scale(tester), greaterThan(1.2));
    await _close(tester);
  });

  testWidgets('protected sample: the document sits in ProtectedContent, export actions are gone', (tester) async {
    await _pump(tester, _args(protected: true));
    expect(find.byType(ScreenPrivacyScope), findsOneWidget);
    expect(find.ancestor(of: find.byType(DocPagesView), matching: find.byType(ProtectedContent)), findsOneWidget);
    expect(_tooltip('Ulashish'), findsNothing);
    expect(find.text("To'ldirishni boshlash"), findsOneWidget);
    // Boshqaruv va tugmalar himoyalangan qatlamdan tashqarida.
    expect(find.ancestor(of: find.byType(DocModeSwitch), matching: find.byType(ProtectedContent)), findsNothing);

    await tester.tap(find.text(l.docViewerModeReading));
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.byType(DocReadingView), matching: find.byType(ProtectedContent)), findsOneWidget);
    await _close(tester);

    // Himoyasiz hujjatda ulashish bor, himoya qatlami yo'q.
    await _pump(tester, _args());
    expect(find.byType(ProtectedContent), findsNothing);
    expect(find.byType(ScreenPrivacyScope), findsNothing);
    expect(_tooltip('Ulashish'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('protected sample: native protection is switched on; screen recording hides the document', (
    tester,
  ) async {
    final fake = FakeScreenPrivacy(tester)..captured = true;
    await _pump(tester, _args(protected: true), overrides: [fake.override], reduceMotion: true);
    await flushPrivacy(tester);
    expect(fake.calls, [true]);
    expect(find.text(l.screenPrivacyCapturedTitle), findsOneWidget);
    expect(find.byType(DocSheet).hitTestable(), findsNothing);
    await _close(tester);
  });

  testWidgets('load: skeleton while loading, error with retry, then the document', (tester) async {
    var calls = 0;
    var gate = Completer<DocSource>();
    Future<DocSource> loader() {
      calls++;
      return gate.future;
    }

    // "Harakatni kamaytirish": skelet to'lqini va xato belgisi harakatsiz (kadrlar tugaydi).
    await _pump(tester, _args(source: DocSource.load(loader)), reduceMotion: true);
    expect(find.byType(DocViewerSkeleton), findsOneWidget);
    expect(find.byType(DocModeSwitch), findsNothing);

    gate.completeError(ApiError(503, message: 'xizmat vaqtincha ishlamayapti'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(calls, 1);

    gate = Completer<DocSource>();
    await tester.tap(find.text(l.commonRetry));
    await tester.pump();
    expect(calls, 2);
    expect(find.byType(DocViewerSkeleton), findsOneWidget);
    gate.complete(const DocSource.text(docViewerLatnText));
    await tester.pumpAndSettle();
    expect(find.byType(DocPagesView), findsOneWidget);
    expect(find.text('Namuna · ${l.docViewerPages(1)}'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('an empty document shows the empty state', (tester) async {
    await _pump(tester, _args(source: const DocSource.text('  \n \n')), reduceMotion: true);
    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text(l.docViewerEmpty), findsOneWidget);
    expect(find.byType(DocModeSwitch), findsNothing);
    await _close(tester);
  });

  testWidgets('without arguments the page closes itself', (tester) async {
    await _pump(tester, null, viaButton: true);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('screen readers get the page text; a cyrillic document stays cyrillic in a latin UI', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _args());
    expect(find.bySemanticsLabel(RegExp('ДАЪВО АРИЗА')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(r'^1-bet, jami 2\n')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Суд номига')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Sud nomiga')), findsNothing);

    await tester.tap(find.text(l.docViewerModeReading));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('ДАЪВО АРИЗА'), findsOneWidget);
    expect(find.bySemanticsLabel('Суд номига'), findsOneWidget);
    semantics.dispose();
    await _close(tester);
  });

  testWidgets('reading follows the system text size; pages do not', (tester) async {
    await _pump(tester, _args(mode: DocViewerMode.reading));
    final small = tester.getSize(find.byType(DocText).first).height;
    await _close(tester);
    await _pump(tester, _args(mode: DocViewerMode.reading), textScale: 2);
    final big = tester.getSize(find.byType(DocText).first).height;
    expect(big, greaterThan(small * 1.6));
    await _close(tester);

    await _pump(tester, _args());
    final sheet = tester.getSize(find.byType(DocSheet).first);
    await _close(tester);
    await _pump(tester, _args(), textScale: 2);
    expect(tester.getSize(find.byType(DocSheet).first), sheet);
    await _close(tester);
  });

  testWidgets('PDF pages: only the counter (no reading), visible pages rendered, source disposed on close', (
    tester,
  ) async {
    final images = _FakeImages();
    await _pump(tester, _args(source: DocSource.pages(images)), viaButton: true);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(DocModeSwitch), findsNothing);
    expect(find.byType(DocPageCounter), findsOneWidget);
    expect(find.text(l.docViewerPageCounter(1, 3)), findsOneWidget);
    expect(find.byType(DocImagePage), findsNWidgets(3));
    expect(images.rendered, containsAll([0, 1]));
    expect(find.byType(RawImage), findsWidgets);
    expect(find.text('Namuna · ${l.docViewerPages(3)}'), findsOneWidget);

    await tester.tap(
      find.byTooltip(MaterialLocalizations.of(tester.element(find.byType(DocPagesView))).backButtonTooltip),
    );
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(images.disposed, isTrue);
    await _close(tester);
  });

  testWidgets('actions get the viewer context; secondary actions sit as squares next to the main button', (
    tester,
  ) async {
    BuildContext? got;
    var saved = 0;
    await _pump(
      tester,
      _args(
        actions: [
          DocViewerAction(label: 'Saqlash', icon: AppIcons.download, onPressed: (_) => saved++),
          DocViewerAction(label: 'Davom etish', icon: AppIcons.editNote, primary: true, onPressed: (c) => got = c),
        ],
      ),
    );
    await tester.tap(_tooltip('Saqlash'));
    await tester.tap(find.text('Davom etish'));
    await tester.pump();
    expect(saved, 1);
    expect(got, isNotNull);
    expect(got!.findAncestorWidgetOfExactType<DocViewerScreen>(), isNotNull);
    expect(tester.getSize(_tooltip('Saqlash')).height, greaterThanOrEqualTo(48));
    await _close(tester);
  });

  testWidgets('the reading view embeds into another list (platform documents page)', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(
            children: [
              const Text('Sarlavha'),
              DocReadingView(
                blocks: parseDocText(docViewerLegalText, placeholders: false),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DocText), findsWidgets);
    final text = tester
        .renderObjectList<RenderDocText>(find.byType(DocText))
        .map((r) => r.span.toPlainText())
        .join('\n');
    expect(text, contains('{beta}'));
    await _close(tester);
  });
}
