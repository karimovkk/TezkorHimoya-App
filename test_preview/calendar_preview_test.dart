// Kalendar (advokat/yurist) — 2026-11-24 qayta dizayn (egasi: "template
// dizaynlari umuman bo'lmasin" — `design/references/image copy 55–57.png`):
// daftar-kalendar va varaqlanish (oraliq kadrlar bilan), kun kartalari,
// "Yaqinlashayotgan", vosita kartasi, voqea oynasi, forma to'plamidagi
// "Yangi voqea" / "Voqeani tahrirlash" va muddat kalkulyatori; bosh
// sahifadagi kalendar kartasi. iPhone 11 Pro o'lchamida (375 × 812 pt,
// xavfsiz hudud 44 / 34), haqiqiy shriftlar bilan:
//
//   flutter test test_preview/calendar_preview_test.dart
//   → build/previews/calendar_*.png
//
// OLDIN / KEYIN taxtalari: calendar_before_after_{page,form,home}.png.
// Tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_event_form_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_calendar.dart';

import 'fakes/base_fakes.dart';
import 'fakes/calendar_fakes.dart';
import 'preview_harness.dart';

/// Telefon: o'lcham va xavfsiz hudud (tepada / pastda).
typedef _Phone = ({Size size, double top, double bottom});

const _Phone _iphone11Pro = (size: Size(375, 812), top: 44, bottom: 34);
const _Phone _se = (size: Size(320, 568), top: 20, bottom: 0);

/// Dushanba, 24-noyabr 2026, 08:00 (egasi skrinshotidagi kun).
final _now = DateTime(2026, 11, 24, 8);

void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Joriy kadr (vaqtni surmasdan) — `build/previews/<name>.png`. [images] —
/// avval yangi ochilgan oynadagi rasmlar (gliflar) yuklansin.
Future<void> _grab(WidgetTester tester, String name, {bool images = false}) async {
  if (images) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Tasdiqlanmagan advokat (kalendar yopiq).
class _PendingSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-p', 'role': 'advokat', 'name': 'Dilnoza Rahimova', 'account_status': 'pending'}),
  );
}

/// Sahifa boshqa sahifa ustida ochiladi ("orqaga" ko'rinadi), ilovadagidek.
class _Pushed extends StatefulWidget {
  const _Pushed(this.child);

  final Widget child;

  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.child));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

List<Override> _overrides({
  PreviewCalendarRepository? repo,
  SessionController Function()? session,
  bool tasks = false,
}) => [
  if (session != null) sessionProvider.overrideWith(session),
  ...sellerBasePreviewOverrides().skip(session == null ? 0 : 1),
  ...calendarPreviewOverrides(
    repo: repo ?? PreviewCalendarRepository(now: _now),
    now: _now,
    tasks: tasks ? previewDayTasks(_now) : const {},
  ),
];

Future<void> _page(
  WidgetTester tester,
  String name,
  Widget screen, {
  List<Override>? overrides,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  _Phone phone = _iphone11Pro,
  double? height,
  Duration settle = const Duration(seconds: 2),
}) async {
  // Har rasm toza ilovadan (oldingi holat qolmasin).
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  _insets(tester, phone);
  await savePreview(
    tester,
    name,
    _Pushed(screen),
    overrides: overrides ?? _overrides(),
    lang: lang,
    textScale: scale,
    dark: dark,
    size: height == null ? phone.size : Size(phone.size.width, height),
    settle: settle,
  );
}

/// Bosh sahifadagi kalendar bloki (sarlavha va karta).
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [SellerHomeCalendar(today: DateTime(2026, 11, 24))],
      ),
    ),
  );
}

final _marks = calendarMonthMarksProvider.overrideWith(
  (ref, month) async => {
    DateTime(2026, 11, 24): 2,
    DateTime(2026, 11, 25): 1,
    DateTime(2026, 11, 27): 3,
    DateTime(2026, 12, 3): 1,
    DateTime(2026, 12, 15): 2,
    DateTime(2026, 10, 30): 1,
  },
);

/// OLDIN (egasi skrinshoti) va KEYIN (shu kodning rasmi) — yonma-yon.
Widget _board(String before, String after) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(child: Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain)),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane('Oldin', before), const SizedBox(width: 16), pane('Keyin', after)]),
      ),
    );
  },
);

Future<void> _saveBoard(WidgetTester tester, String name, String before, String after) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await savePreview(tester, name, _board(before, after), size: const Size(800, 900));
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  group('page', () {
    testWidgets('notebook, day cards, upcoming, tool card (uz, dark, ru ×1.3 320, cyrl ×2)', (tester) async {
      await _page(tester, 'calendar_page', const CalendarScreen());
      await _page(tester, 'calendar_page_full', const CalendarScreen(), height: 1700);
      await _page(
        tester,
        'calendar_tasks_full',
        const CalendarScreen(),
        height: 2000,
        overrides: _overrides(tasks: true),
      );
      await _page(tester, 'calendar_page_dark', const CalendarScreen(), dark: true, height: 1700);
      await _page(
        tester,
        'calendar_page_320_ru_x13',
        const CalendarScreen(),
        phone: _se,
        lang: 'ru',
        scale: 1.3,
        height: 2100,
      );
      await _page(tester, 'calendar_page_375_cyrl_x2', const CalendarScreen(), lang: 'uz_Cyrl', scale: 2, height: 2900);
      await _page(
        tester,
        'calendar_page_430_en',
        const CalendarScreen(),
        phone: (size: const Size(430, 932), top: 59, bottom: 34),
        lang: 'en',
        height: 1800,
      );
    });

    testWidgets('another day, empty day, empty calendar, loading, closed', (tester) async {
      await _page(tester, 'calendar_page_day', const CalendarScreen(day: '2026-11-27'), height: 1300);
      await _page(tester, 'calendar_page_empty_day', const CalendarScreen(day: '2026-11-26'), height: 1300);
      await _page(
        tester,
        'calendar_page_empty',
        const CalendarScreen(),
        overrides: _overrides(repo: PreviewCalendarRepository(now: _now, empty: true)),
      );
      await _page(
        tester,
        'calendar_page_loading',
        const CalendarScreen(),
        overrides: _overrides(repo: PreviewCalendarRepository(now: _now, loading: true)),
        settle: const Duration(milliseconds: 500),
      );
      await _page(
        tester,
        'calendar_page_closed',
        const CalendarScreen(),
        overrides: _overrides(session: _PendingSession.new),
      );
    });

    testWidgets('page flip: next (mid-flip frames) and previous', (tester) async {
      await _page(tester, 'calendar_flip_0', const CalendarScreen());
      await tester.tap(find.byKey(const ValueKey('notebook-next')));
      await tester.pump();
      for (final (i, ms) in const [110, 120, 110, 120].indexed) {
        await tester.pump(Duration(milliseconds: ms));
        await _grab(tester, 'calendar_flip_next_${i + 1}');
      }
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_flip_next_5');
      await tester.tap(find.byKey(const ValueKey('notebook-prev')));
      await tester.pump();
      for (final (i, ms) in const [110, 120, 120].indexed) {
        await tester.pump(Duration(milliseconds: ms));
        await _grab(tester, 'calendar_flip_prev_${i + 1}');
      }
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_flip_prev_4');
    });

    testWidgets('event sheet and delete confirmation', (tester) async {
      final l = lookupAppLocalizations(const Locale('uz'));
      await _page(tester, 'calendar_sheet_page', const CalendarScreen());
      final card = find.byKey(const ValueKey('calendar-event-day-ev-hearing'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_event_sheet', images: true);
      await tester.tap(find.text(l.calendarActionDelete));
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_delete_confirm', images: true);
    });
  });

  group('form', () {
    testWidgets('new event, errors, edit, dark, 320 ru ×2', (tester) async {
      await _page(tester, 'calendar_form_new', const CalendarEventFormScreen(caseId: 'case-court'));
      await _page(tester, 'calendar_form_new_full', const CalendarEventFormScreen(caseId: 'case-court'), height: 1500);
      await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_form_errors');
      final repo = PreviewCalendarRepository(now: _now);
      final event = repo.events.firstWhere((e) => e.id == 'ev-hearing');
      await _page(
        tester,
        'calendar_form_edit',
        CalendarEventFormScreen(event: event),
        overrides: _overrides(repo: repo),
        height: 1500,
      );
      await _page(tester, 'calendar_form_dark', const CalendarEventFormScreen(), dark: true, height: 1500);
      await _page(
        tester,
        'calendar_form_320_ru_x2',
        const CalendarEventFormScreen(caseId: 'case-court'),
        phone: _se,
        lang: 'ru',
        scale: 2,
        height: 2600,
      );
      await _page(tester, 'calendar_form_cyrl', const CalendarEventFormScreen(), lang: 'uz_Cyrl', height: 1500);
    });

    testWidgets('home notebook card and its flip', (tester) async {
      await _page(tester, 'calendar_home', const _Home(), overrides: [_marks]);
      await _page(tester, 'calendar_home_dark', const _Home(), overrides: [_marks], dark: true);
      await _page(
        tester,
        'calendar_home_320_ru_x13',
        const _Home(),
        overrides: [_marks],
        phone: _se,
        lang: 'ru',
        scale: 1.3,
        height: 700,
      );
      await _page(tester, 'calendar_home_flip_0', const _Home(), overrides: [_marks]);
      await tester.tap(find.byKey(const ValueKey('notebook-next')));
      await tester.pump();
      for (final (i, ms) in const [110, 120, 110, 120].indexed) {
        await tester.pump(Duration(milliseconds: ms));
        await _grab(tester, 'calendar_home_flip_${i + 1}');
      }
      await tester.pumpAndSettle();
      await _grab(tester, 'calendar_home_flip_5');
    });
  });

  group('before / after', () {
    testWidgets('boards (image copy 55, 56, 57)', (tester) async {
      await _page(tester, 'calendar_after_page', const CalendarScreen());
      await _page(tester, 'calendar_after_form', const CalendarEventFormScreen());
      await _page(tester, 'calendar_after_home', const _Home(), overrides: [_marks]);
      await tester.tap(find.byKey(const ValueKey('notebook-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 230));
      await _grab(tester, 'calendar_after_home_flip');
      await tester.pumpAndSettle();
      await _saveBoard(
        tester,
        'calendar_before_after_page',
        'design/references/image copy 55.png',
        'build/previews/calendar_after_page.png',
      );
      await _saveBoard(
        tester,
        'calendar_before_after_form',
        'design/references/image copy 56.png',
        'build/previews/calendar_after_form.png',
      );
      await _saveBoard(
        tester,
        'calendar_before_after_home',
        'design/references/image copy 57.png',
        'build/previews/calendar_after_home_flip.png',
      );
    });
  });
}
