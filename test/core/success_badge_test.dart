import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_beat.dart';
import 'package:tezkor_himoya_app/core/widgets/success_badge.dart';

/// Muvaffaqiyat belgisi holat belgilari oilasida (2026-11-19): och doira foni
/// va ingichka "✓" yo'q — yaxlit yashil doira, "✓" o'yilib chiziladi, so'ng
/// jonli `IconBadge` ga sakrashsiz o'tadi.
Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  theme: AppTheme.light(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

void main() {
  testWidgets('no pale disc behind: draws on, then becomes the live check-circle state glyph', (tester) async {
    await tester.pumpWidget(_app(const SuccessBadge(size: 88)));
    await tester.pump(const Duration(milliseconds: 300));
    final decorated = find.descendant(
      of: find.byType(SuccessBadge),
      matching: find.byWidgetPredicate((w) => w is DecoratedBox || (w is Container && w.decoration != null)),
    );
    expect(decorated, findsNothing);
    expect(find.byType(IconBadge), findsNothing, reason: 'the one-off draw-on comes first');

    await tester.pumpAndSettle();
    final badge = tester.widget<IconBadge>(find.byType(IconBadge));
    final cs = Theme.of(tester.element(find.byType(IconBadge))).colorScheme;
    expect(badge.icon, AppIcons.duoCheckCircle);
    expect(badge.color, cs.tertiary);
    expect(badge.size, 88);
    expect(badge.popIn, isFalse, reason: 'already on screen — no second pop-in');

    // Keyingi harakat umumiy urishda (darhol ikkinchi "portlash" yo'q).
    await tester.pump(IconBadge.firstDelay * 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 1);
    await tester.pumpWidget(const SizedBox());
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('Reduce Motion: the finished glyph at once, still, no timers', (tester) async {
    await tester.pumpWidget(_app(const SuccessBadge(), reduce: true));
    await tester.pump();
    expect(find.byType(IconBadge), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(StateBeat.period * 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(StateBeat.instance.members, 0);
  });

  testWidgets('debugProgress freezes a moment of the draw-on', (tester) async {
    await tester.pumpWidget(_app(const SuccessBadge(debugProgress: 0.5)));
    await tester.pump();
    expect(find.byType(IconBadge), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(_app(const SuccessBadge(debugProgress: 1)));
    expect(tester.widget<IconBadge>(find.byType(IconBadge)).debugPhase, 0);
  });
}
