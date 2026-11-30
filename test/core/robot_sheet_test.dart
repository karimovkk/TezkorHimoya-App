import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_robot.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

// Robot oynasi (2026-11-20 qo'shimchalari): izoh va tugma orasidagi qatorlar
// ([RobotSheet.children] — 402 oynasidagi muqobil yo'llar), tanlov natijasi
// ([showRobotSheetChoice]), testlarda tinch (belgili oyna `pumpAndSettle`
// bilan tugaydi) va "Harakatni kamaytirish" (iOS ham). Avvalgi xatti-harakat
// o'zgarmagan: robot oynasi — tanishtiruv testlari, qulf — SOS testlari.

enum _Way { single, video, chat, document, services }

const _title = 'Bu variant hali ochilmagan';
const _text = "Guruh ikkinchi fikri oldin Tezkor Himoya orqali xizmat olgan mijozlarga ochiq.";
const _action = 'Yakka advokat fikrini olish';
const _rowsTitle = 'Bulardan biri guruhni ham ochadi:';

RobotSheet _gate({bool animate = true}) => RobotSheet(
  icon: AppIcons.duoLock,
  title: _title,
  text: _text,
  action: _action,
  childrenTitle: _rowsTitle,
  animate: animate,
  children: const [
    RobotSheetOption(
      image: 'assets/images/glyphs/video.png',
      label: 'Advokat bilan videokonsultatsiya',
      value: _Way.video,
    ),
    RobotSheetOption(image: 'assets/images/glyphs/chat.png', label: 'Chat orqali konsultatsiya', value: _Way.chat),
    RobotSheetOption(image: 'assets/images/glyphs/document.png', label: 'Hujjat tayyorlash', value: _Way.document),
    RobotSheetOption(icon: AppIcons.arrowForward, label: "Xizmatlarni ko'rish", value: _Way.services),
  ],
);

/// Sahifa va undagi "ochish" tugmasi: bosilsa [open] chaqiriladi, natija [results] ga.
Future<List<Object?>> _host(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) open, {
  Size size = const Size(393, 852),
  double scale = 1,
  bool reduceMotion = false,
  bool disableAnimations = false,
  bool dark = false,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final results = <Object?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          reduceMotion: reduceMotion,
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(onPressed: () async => results.add(await open(context)), child: const Text('open')),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  return results;
}

Finder get _sheet => find.byType(RobotSheet);
Finder get _actionButton => find.descendant(of: _sheet, matching: find.widgetWithText(FilledButton, _action));

/// [finder] shaffofligi (kirish harakati — `Opacity`).
double _opacity(WidgetTester tester, Finder finder) =>
    tester.widget<Opacity>(find.ancestor(of: finder, matching: find.byType(Opacity)).first).opacity;

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('a lock sheet settles in tests (pumpAndSettle ends — nothing ticks forever); no robot', (tester) async {
    await _host(tester, (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(), action: _Way.single));
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    expect(find.descendant(of: _sheet, matching: find.byType(TourRobot)), findsNothing);
    expect(
      tester.widget<IconBadge>(find.descendant(of: _sheet, matching: find.byType(IconBadge))).icon,
      AppIcons.duoLock,
    );
    expect(_opacity(tester, find.text(_title)), 1);
  });

  testWidgets('the rows sit between the text and the button, under their caption', (tester) async {
    final handle = tester.ensureSemantics();
    await _host(tester, (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(), action: _Way.single));
    await tester.pumpAndSettle();
    final text = tester.getRect(find.text(_text));
    final caption = tester.getRect(find.text(_rowsTitle));
    final rows = find.byType(RobotSheetOption);
    expect(rows, findsNWidgets(4));
    final first = tester.getRect(rows.first);
    final last = tester.getRect(rows.last);
    final button = tester.getRect(_actionButton);
    expect(caption.top, greaterThan(text.bottom));
    expect(first.top, greaterThan(caption.bottom));
    expect(last.bottom, lessThan(button.top));
    for (var i = 0; i < 4; i++) {
      expect(tester.getSize(rows.at(i)).height, greaterThanOrEqualTo(48), reason: 'row ${i + 1} tap target');
      expect(tester.getSize(rows.at(i)).width, closeTo(button.width, 0.5), reason: 'row ${i + 1} full width');
    }
    // Ikki qator orasi — 8 pt.
    expect(tester.getRect(rows.at(1)).top - tester.getRect(rows.at(0)).bottom, closeTo(8, 0.5));
    // Ekran o'quvchi: bitta tugma, nomi bilan.
    expect(
      tester.getSemantics(rows.first),
      isSemantics(label: 'Advokat bilan videokonsultatsiya', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('a row closes the sheet with its value; the button gives [action]; ×, outside and back give null', (
    tester,
  ) async {
    final results = await _host(tester, (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(), action: _Way.single));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat orqali konsultatsiya'));
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(results, [_Way.chat]);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(_actionButton);
    await tester.pumpAndSettle();
    expect(results, [_Way.chat, _Way.single]);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: _sheet, matching: find.byIcon(AppIcons.close)));
    await tester.pumpAndSettle();
    expect(results.last, isNull, reason: '×');

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(results.last, isNull, reason: 'outside');

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(results, hasLength(5));
    expect(results.last, isNull, reason: 'back');
  });

  testWidgets('a wide result type (Object) still reads "closed" as null, not false', (tester) async {
    final results = await _host(tester, (c) => showRobotSheetChoice<Object>(c, sheet: _gate(), action: _Way.single));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: _sheet, matching: find.byIcon(AppIcons.close)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hujjat tayyorlash'));
    await tester.pumpAndSettle();
    expect(results, [null, _Way.document]);
  });

  testWidgets('a row with its own onTap does not close the sheet by itself', (tester) async {
    var taps = 0;
    await _host(
      tester,
      (c) => showRobotSheetChoice<_Way>(
        c,
        action: _Way.single,
        sheet: RobotSheet(
          icon: AppIcons.duoLock,
          title: _title,
          text: _text,
          action: _action,
          children: [RobotSheetOption(label: 'Hujjat tayyorlash', onTap: () => taps++)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hujjat tayyorlash'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(_sheet, findsOneWidget);
  });

  testWidgets('showRobotSheet (true / false) is unchanged; without rows the gap above the button stays 26 pt', (
    tester,
  ) async {
    final results = await _host(
      tester,
      (c) => showRobotSheet(
        c,
        sheet: const RobotSheet(icon: AppIcons.duoLock, title: _title, text: _text, action: _action),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RobotSheetOption), findsNothing);
    expect(tester.getRect(_actionButton).top - tester.getRect(find.text(_text)).bottom, closeTo(26, 0.5));
    await tester.tap(_actionButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: _sheet, matching: find.byIcon(AppIcons.close)));
    await tester.pumpAndSettle();
    expect(results, [true, false]);
  });

  testWidgets('animate: false — everything at once and still', (tester) async {
    await _host(tester, (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(animate: false), action: _Way.single));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_opacity(tester, find.text(_title)), 1);
    expect(_opacity(tester, find.text(_rowsTitle)), 1);
    expect(tester.widget<IconBadge>(find.descendant(of: _sheet, matching: find.byType(IconBadge))).animate, isFalse);
  });

  for (final (name, animate, reduce) in [('animate: false', false, false), ('iOS reduce motion', true, true)]) {
    testWidgets('the robot sheet ($name): the robot stays still too — pumpAndSettle ends', (tester) async {
      await _host(
        tester,
        (c) => showRobotSheet(
          c,
          sheet: RobotSheet(title: _title, text: _text, action: _action, animate: animate),
        ),
        reduceMotion: reduce,
      );
      await tester.pumpAndSettle();
      expect(find.descendant(of: _sheet, matching: find.byType(TourRobot)), findsOneWidget);
      expect(_opacity(tester, find.text(_title)), 1);
    });
  }

  for (final (name, reduce, disable) in [
    ('iOS reduce motion', true, false),
    ('Android remove animations', false, true),
  ]) {
    testWidgets('$name: shown at once (no slide), nothing moves', (tester) async {
      await _host(
        tester,
        (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(), action: _Way.single),
        reduceMotion: reduce,
        disableAnimations: disable,
      );
      await tester.pump();
      await tester.pump();
      expect(_opacity(tester, find.text(_title)), 1);
      expect(_opacity(tester, find.text(_rowsTitle)), 1);
      expect(tester.getRect(_actionButton).bottom, lessThanOrEqualTo(852));
    });
  }

  for (final (scale, height, dark) in [(1.3, 640.0, false), (2.0, 568.0, false), (2.0, 568.0, true)]) {
    testWidgets('fits 320×${height.round()} at text ×$scale${dark ? ' (dark)' : ''}: button on screen, rows scroll', (
      tester,
    ) async {
      await _host(
        tester,
        (c) => showRobotSheetChoice<_Way>(c, sheet: _gate(), action: _Way.single),
        size: Size(320, height),
        scale: scale,
        dark: dark,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final button = tester.getRect(_actionButton);
      expect(button.top, greaterThanOrEqualTo(0));
      expect(button.bottom, lessThanOrEqualTo(height));
      // Oxirgi qator surib ko'rinadi.
      await tester.dragUntilVisible(
        find.text("Xizmatlarni ko'rish"),
        find.descendant(of: _sheet, matching: find.byType(SingleChildScrollView)),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Xizmatlarni ko'rish"));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });
  }

  /// Robot bo'laklarining ekrandagi o'rni (burilish va o'lchov bilan).
  List<Rect> robotParts(WidgetTester tester) => [
    for (final e in find.descendant(of: find.byType(TourRobot), matching: find.byType(Image)).evaluate())
      MatrixUtils.transformRect((e.renderObject! as RenderBox).getTransformTo(null), Offset.zero & e.size!),
  ];

  testWidgets('the robot sheet comes to rest after TourRobot.liveFor: the robot stands as with reduce motion and '
      'nothing asks for frames any more', (tester) async {
    Future<Object?> open(BuildContext c) => showRobotSheet(
      c,
      sheet: const RobotSheet(title: _title, text: _text, action: _action),
    );
    // "Harakatni kamaytirish"dagi tinch robot — tinchlangan robot aynan shunday turadi.
    await _host(tester, open, reduceMotion: true);
    await tester.pumpAndSettle();
    final still = robotParts(tester);
    expect(still, isNotEmpty);
    await tester.pumpWidget(const SizedBox());

    await _host(tester, open);
    const frame = Duration(milliseconds: 50);
    Future<void> run(Duration d) async {
      for (var t = Duration.zero; t < d; t += frame) {
        await tester.pump(frame);
      }
    }

    await run(const Duration(milliseconds: 3000));
    final moving = robotParts(tester);
    await tester.pump(frame);
    expect(robotParts(tester), isNot(moving), reason: 'still alive at 3 s');
    expect(tester.binding.hasScheduledFrame, isTrue);

    await run(TourRobot.liveFor - const Duration(milliseconds: 3000) + const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'robot, ring and particles have stopped');
    final rested = robotParts(tester);
    expect(rested, hasLength(still.length));
    for (var i = 0; i < still.length; i++) {
      expect(rested[i], rectMoreOrLessEquals(still[i], epsilon: 0.05), reason: 'part $i: the reduce-motion pose');
    }
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(_sheet, findsOneWidget, reason: 'the sheet itself stays open');
  });
}
