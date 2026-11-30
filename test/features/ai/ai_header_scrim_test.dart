import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_header_scrim.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';

import 'ai_test_app.dart';

/// AI sahifasi surilganda shaffof sarlavha ostiga kirgan kontent sahifa
/// fonining o'zi bilan yopiladi (2026-11-21); surilmagan sahifa — avvalgidek.

/// Uzun tarix — ro'yxat suriladi.
class _ManyChats extends FakeAiRepository {
  @override
  Future<List<AiChat>> chats(String clientId, {required bool guest}) async => [
    for (var i = 0; i < 30; i++) AiChat(id: 'c$i', title: 'Suhbat $i', lastMessage: 'Oxirgi xabar $i'),
  ];
}

ScrollableState _list(WidgetTester tester) => tester.state<ScrollableState>(
  find
      .descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
      )
      .first,
);

LinearGradient? _scrim(WidgetTester tester) {
  final boxes = find.descendant(of: find.byType(AiHeaderScrim), matching: find.byType(DecoratedBox));
  if (boxes.evaluate().isEmpty) return null;
  return (tester.widget<DecoratedBox>(boxes).decoration as BoxDecoration).gradient! as LinearGradient;
}

void main() {
  test('the scrim colour is the page background at that height (no visible band)', () {
    final colors = AppColors.aiNight(AppTheme.aiNight().colorScheme);
    expect(AiHeaderScrim.backgroundAt(colors, 800, 0), colors[0]);
    expect(AiHeaderScrim.backgroundAt(colors, 800, 400), colors[1]);
    expect(AiHeaderScrim.backgroundAt(colors, 800, 800), colors[2]);
    expect(AiHeaderScrim.backgroundAt(colors, 800, 100), Color.lerp(colors[0], colors[1], 0.25));
    expect(AiHeaderScrim.backgroundAt(colors, 800, 600), Color.lerp(colors[1], colors[2], 0.5));
  });

  testWidgets('L2: content scrolled under the transparent app bar is covered; at rest the page looks as before', (
    tester,
  ) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, _ManyChats()));
    await tester.pumpAndSettle();
    // Sahifadagidek: tizim paneli (sahifa tepasidagi, tanadagi emas) + sarlavha.
    final top = tester.view.padding.top / tester.view.devicePixelRatio + kToolbarHeight;

    expect(_scrim(tester), isNull, reason: 'not scrolled — nothing drawn over the halo glow');

    final list = _list(tester);
    list.position.jumpTo(AiHeaderScrim.fade / 2);
    await tester.pump();
    final half = _scrim(tester)!;
    expect(half.colors.first.a, closeTo(0.5, 0.01), reason: 'fades in with the scroll, no timer');
    expect(half.colors.last.a, 0);

    list.position.jumpTo(300);
    await tester.pump();
    final full = _scrim(tester)!;
    expect(full.colors[0].a, 1);
    expect(full.colors[1].a, 1);
    expect(full.colors[2].a, 0, reason: 'soft edge below the app bar');
    expect(full.stops, [0, top / (top + AiHeaderScrim.fade), 1]);
    final box = tester.getRect(find.descendant(of: find.byType(AiHeaderScrim), matching: find.byType(DecoratedBox)));
    expect(box.top, 0);
    expect(box.height, closeTo(top + AiHeaderScrim.fade, 0.01));

    // Qum qatlami ustida, sarlavha esa uning ustida: bosishlar o'tadi.
    final stack = find.ancestor(of: find.byType(AiHeaderScrim), matching: find.byType(Stack)).first;
    final children = tester.widget<Stack>(stack).children;
    final scrimAt = children.indexWhere(
      (w) => find.descendant(of: find.byWidget(w), matching: find.byType(AiHeaderScrim)).evaluate().isNotEmpty,
    );
    final orbAt = children.indexWhere(
      (w) => find.descendant(of: find.byWidget(w), matching: find.byType(AiParticleOrb)).evaluate().isNotEmpty,
    );
    expect(scrimAt, greaterThan(orbAt));
    expect(find.ancestor(of: find.byType(AiHeaderScrim), matching: find.byType(IgnorePointer)), findsWidgets);

    list.position.jumpTo(0);
    await tester.pump();
    expect(_scrim(tester), isNull);
  });
}
