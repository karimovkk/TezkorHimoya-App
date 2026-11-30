import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import '../helpers/app_harness.dart';

// Umumiy sanoq (2026-11-20; Buyurtmalardagi sanoq — endi advokat
// muddatlari ham): soniyada bir yangilanadi, ko'rinmasa (TickerMode) va
// ilova fonda to'xtaydi, qaytganda darhol yangilanadi; muddat o'tsa
// onExpired shu muddat uchun bir marta; warnBelow — 5 daqiqadan kam
// qolganda va muddat o'tganda qizil (mijozda — berilmaydi, rang o'zgarmaydi).

DateTime _in(Duration d) => DateTime.now().toUtc().add(d);

void main() {
  testWidgets('rebuilds every second while visible; stops while hidden and refreshes at once when shown', (
    tester,
  ) async {
    var builds = 0;
    var on = true;
    late StateSetter set;
    // Muddat bir marta olinadi (har qayta qurishda yangisi — boshqa muddat bo'lardi).
    final until = _in(const Duration(hours: 1));
    await tester.pumpWidget(
      appHarness(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return TickerMode(
              enabled: on,
              child: CaseCountdown(
                until: until,
                builder: (context, left) {
                  builds++;
                  return Text('${left.inMinutes}');
                },
              ),
            );
          },
        ),
      ),
    );
    final start = builds;
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(builds - start, 3, reason: 'one frame per second');

    set(() => on = false);
    await tester.pump();
    final hidden = builds;
    await tester.pump(const Duration(seconds: 10));
    expect(builds, hidden, reason: 'no ticks while hidden');

    set(() => on = true);
    await tester.pump();
    final shown = builds;
    await tester.pump(Duration.zero);
    expect(builds, greaterThan(shown), reason: 'an immediate tick when shown again (not after a second)');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('one shared clock: countdowns tick in the same frame; hidden ones leave it; none left — no timer', (
    tester,
  ) async {
    final builds = [0, 0, 0];
    var on = true;
    late StateSetter set;
    final until = _in(const Duration(hours: 1));
    Widget countdown(int i) => CaseCountdown(
      until: until,
      builder: (context, left) {
        builds[i]++;
        return Text('$i ${left.inMinutes}');
      },
    );
    await tester.pumpWidget(
      appHarness(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Column(
              children: [
                countdown(0),
                countdown(1),
                TickerMode(enabled: on, child: countdown(2)),
              ],
            );
          },
        ),
      ),
    );
    expect(CaseCountdown.debugTickingCount, 3);
    expect(CaseCountdown.debugClockRunning, isTrue);
    final start = [...builds];
    await tester.pump(const Duration(seconds: 1));
    expect([for (var i = 0; i < 3; i++) builds[i] - start[i]], [1, 1, 1], reason: 'one tick, one frame for all');

    set(() => on = false);
    await tester.pump();
    expect(CaseCountdown.debugTickingCount, 2, reason: 'the hidden one left the clock');
    final hidden = builds[2];
    await tester.pump(const Duration(seconds: 3));
    expect(builds[2], hidden);

    await tester.pumpWidget(const SizedBox());
    expect(CaseCountdown.debugTickingCount, 0);
    expect(CaseCountdown.debugClockRunning, isFalse, reason: 'no visible countdown — no timer at all');
  });

  testWidgets('the app in background: no ticks; back in front: an immediate tick (expired → onExpired)', (
    tester,
  ) async {
    var builds = 0;
    var fired = 0;
    await tester.pumpWidget(
      appHarness(
        CaseCountdown(
          until: _in(const Duration(milliseconds: 1500)),
          onExpired: () => fired++,
          builder: (context, left) {
            builds++;
            return const SizedBox();
          },
        ),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final paused = builds;
    await tester.pump(const Duration(seconds: 5));
    expect(builds, paused);
    expect(fired, 0);
    // Muddat o'tib bo'lgan bo'lishi uchun haqiqiy vaqt kutiladi.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1600)));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(Duration.zero);
    expect(fired, 1, reason: 'expired while away — reported at once on return');
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('skipPastExpiry: a deadline already past when shown never calls onExpired; a live one does', (
    tester,
  ) async {
    var fired = 0;
    late StateSetter set;
    var until = _in(const Duration(seconds: -30));
    await tester.pumpWidget(
      appHarness(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return CaseCountdown(
              until: until,
              skipPastExpiry: true,
              onExpired: () => fired++,
              builder: (_, left) => Text('${left.inSeconds}'),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(fired, 0, reason: 'shown already past — no refresh storm');
    expect(find.text('0'), findsOneWidget);
    // Yangi, hali oldinda turgan muddat — ko'z oldida tugasa, bir marta chaqiriladi
    // (sanoq haqiqiy soatga qaraydi: haqiqiy vaqt o'tishi kerak).
    set(() => until = _in(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 450)));
    await tester.pump(const Duration(seconds: 2));
    expect(fired, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('skipPastExpiry: a deadline live when first shown calls onExpired once when it ends', (tester) async {
    // Kechiktirilgan `_seenLive` xatosi (w2-orders): yaratilganda jonli muddat
    // tugaganda ham chaqirilishi kerak (DecisionCard, NewOrderPill/Banner/Sheet).
    var fired = 0;
    await tester.pumpWidget(
      appHarness(
        CaseCountdown(
          until: _in(const Duration(milliseconds: 300)),
          skipPastExpiry: true,
          onExpired: () => fired++,
          builder: (_, left) => Text('${left.inSeconds}'),
        ),
      ),
    );
    expect(fired, 0);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 450)));
    await tester.pump(const Duration(seconds: 2));
    expect(fired, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 1, reason: 'once per deadline');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('onExpired once per deadline; the same instant again does not re-arm, a new one does', (tester) async {
    var fired = 0;
    late StateSetter set;
    var until = _in(const Duration(hours: 1));
    await tester.pumpWidget(
      appHarness(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return CaseCountdown(
              until: until,
              onExpired: () => fired++,
              builder: (_, left) => Text('${left.inSeconds}'),
            );
          },
        ),
      ),
    );
    final past = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
    set(() => until = past);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 1);
    expect(find.text('0'), findsOneWidget, reason: 'never negative');
    set(() => until = past.toLocal());
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 1);
    set(() => until = past.subtract(const Duration(seconds: 5)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('warnBelow: blue until 5 minutes are left, red under 5 minutes and when expired; none for clients', (
    tester,
  ) async {
    Future<(bool, StateBarTone, Color)> probe(DateTime until, Duration? warn) async {
      late bool warning;
      late StateBarTone tone;
      late Color color;
      await tester.pumpWidget(
        appHarness(
          CaseCountdown(
            until: until,
            warnBelow: warn,
            builder: (context, left) {
              warning = CaseCountdown.warningOf(context);
              tone = CaseCountdown.toneOf(context);
              color = CaseCountdown.colorOf(context);
              return StateBar(icon: AppIcons.hourglass, title: 'Javob bering', time: '${left.inMinutes}', tone: tone);
            },
          ),
        ),
      );
      await tester.pumpWidget(const SizedBox());
      return (warning, tone, color);
    }

    final theme = ThemeData();
    final scheme = (await _scheme(tester)) ?? theme.colorScheme;
    final (a, aTone, aColor) = await probe(_in(const Duration(minutes: 24)), CaseCountdown.lawyerWarn);
    expect((a, aTone, aColor), (false, StateBarTone.info, scheme.primary));
    final (b, bTone, bColor) = await probe(_in(const Duration(minutes: 4, seconds: 30)), CaseCountdown.lawyerWarn);
    expect((b, bTone, bColor), (true, StateBarTone.danger, scheme.error));
    final (c, cTone, _) = await probe(_in(const Duration(minutes: -2)), CaseCountdown.lawyerWarn);
    expect((c, cTone), (true, StateBarTone.danger), reason: 'expired is red too');
    final (d, dTone, _) = await probe(_in(const Duration(minutes: -2)), null);
    expect((d, dTone), (false, StateBarTone.info), reason: 'client countdowns keep their colour');
    expect(CaseCountdown.warns(const Duration(minutes: 5), CaseCountdown.lawyerWarn), isFalse);
    expect(CaseCountdown.warns(const Duration(minutes: 4, seconds: 59), CaseCountdown.lawyerWarn), isTrue);
    expect(CaseCountdown.warns(Duration.zero, CaseCountdown.lawyerWarn), isTrue);
  });

  testWidgets('crossing 5 minutes turns the bar red on its own', (tester) async {
    late StateBarTone tone;
    await tester.pumpWidget(
      appHarness(
        CaseCountdown(
          until: _in(const Duration(minutes: 5, milliseconds: 1500)),
          warnBelow: CaseCountdown.lawyerWarn,
          builder: (context, left) {
            tone = CaseCountdown.toneOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(tone, StateBarTone.info);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1600)));
    await tester.pump(const Duration(seconds: 1));
    expect(tone, StateBarTone.danger);
    await tester.pumpWidget(const SizedBox());
  });
}

/// Ilova temasining ranglari (appHarness — yorug').
Future<ColorScheme?> _scheme(WidgetTester tester) async {
  ColorScheme? out;
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) {
          out = Theme.of(context).colorScheme;
          return const SizedBox();
        },
      ),
    ),
  );
  return out;
}
