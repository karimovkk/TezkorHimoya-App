import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/state_shape.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

import '../helpers/app_harness.dart';

/// Internet yo'q holati (2026-11-20, foydalanuvchi: "ayb serverda emas, mijozning
/// interneti o'chiq — shuni tushuntir; belgisi jonli bo'lsin; «server» so'zi
/// umuman ishlatilmasin").
void main() {
  group('Wi-Fi "no connection" glyph', () {
    test('offline icons draw the code Wi-Fi shape with the offline motion', () {
      for (final icon in [AppIcons.duoOffline, AppIcons.offline]) {
        final g = StateGlyphs.of(icon);
        expect(g.shape, StateShape.wifiOff);
        expect(g.motion, StateMotion.offline);
      }
      expect(StateMotion.offline.active, lessThanOrEqualTo(const Duration(milliseconds: 2600)));
    });

    test('rest at both ends: every arc lit and the slash drawn', () {
      for (final p in [0.0, 1.0]) {
        final w = StateShape.wifiAt(p);
        expect(w.levels, everyElement(1.0), reason: 'phase $p');
        expect(w.cross, 1.0, reason: 'phase $p');
      }
    });

    test('while searching: the slash is gone and the arcs light up one after another, bottom to top', () {
      expect(StateShape.wifiAt(0.4).cross, 0);
      // First sweep (0.12–0.42): the dot peaks before the inner arc, which peaks before the outer ones.
      int peakOf(int i) {
        var best = 0.0;
        var at = 0;
        for (var k = 0; k <= 300; k++) {
          final p = 0.12 + 0.3 * k / 300;
          final v = StateShape.wifiAt(p).levels[i];
          if (v > best) {
            best = v;
            at = k;
          }
        }
        return at;
      }

      final peaks = [for (var i = 0; i < 4; i++) peakOf(i)];
      expect(peaks, orderedEquals([...peaks]..sort()), reason: 'bottom to top: $peaks');
      expect(peaks.toSet(), hasLength(4));
      // Between the lights the arcs stay dim (no signal).
      expect(StateShape.wifiAt(0.13).levels.last, lessThan(0.4));
    });

    test('smooth: no jumps between 1 ms frames over the whole motion', () {
      const steps = 2200;
      var prev = StateShape.wifiAt(0);
      for (var k = 1; k <= steps; k++) {
        final cur = StateShape.wifiAt(k / steps);
        for (var i = 0; i < 4; i++) {
          expect((cur.levels[i] - prev.levels[i]).abs(), lessThan(0.03), reason: 'arc $i at ${k / steps}');
        }
        expect((cur.cross - prev.cross).abs(), lessThan(0.03), reason: 'slash at ${k / steps}');
        prev = cur;
      }
    });
  });

  group('ErrorView without internet', () {
    for (final lang in ['uz', 'ru', 'en']) {
      testWidgets('explains the phone has no internet, never mentions the server ($lang)', (tester) async {
        final l = await AppLocalizations.delegate.load(Locale(lang));
        await tester.pumpWidget(
          appHarness(
            ErrorView(error: ApiError.network(), onRetry: () {}),
            locale: Locale(lang),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text(l.commonOfflineTitle), findsOneWidget);
        expect(find.text(l.commonOffline), findsOneWidget);
        expect(find.text(l.commonRetry), findsOneWidget);
        for (final t in [l.commonOfflineTitle, l.commonOffline]) {
          expect(t.toLowerCase(), isNot(contains('server')), reason: t);
          expect(t.toLowerCase(), isNot(contains('сервер')), reason: t);
        }
        final badge = tester.widget<IconBadge>(find.byType(IconBadge));
        expect(StateGlyphs.of(badge.icon).shape, StateShape.wifiOff);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('other errors keep their own text and no offline title', (tester) async {
      final l = await AppLocalizations.delegate.load(const Locale('uz'));
      await tester.pumpWidget(appHarness(ErrorView(error: ApiError(500), onRetry: () {})));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(l.commonOfflineTitle), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
