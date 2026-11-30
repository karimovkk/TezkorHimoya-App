import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/privacy_cover.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../../helpers/app_harness.dart';

late AppLocalizations l;

/// Qulf paneli joylashuvi: suv belgisi tugmalar ostida emas, qo'ng'iroq
/// yozuvi tugmalarni siljitmaydi, sarlavha status bar ostiga yopishmaydi.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Size size,
  EdgeInsets padding = EdgeInsets.zero,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = FakeViewPadding(top: padding.top * 3, bottom: padding.bottom * 3);
  tester.view.viewPadding = FakeViewPadding(top: padding.top * 3, bottom: padding.bottom * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    appHarness(
      Material(type: MaterialType.transparency, child: child),
      overrides: [
        sessionProvider.overrideWith(RecordingSession.new),
        ...appLockTestOverrides(config: fakeLockConfig()),
        ...overrides,
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Finder get _watermark => find.byWidgetPredicate(
  (w) => w is Image && w.width != null && w.color != null && w.color!.a < 0.1,
  description: 'watermark',
);

Rect _key(WidgetTester tester, String digit) => tester.getRect(find.bySemanticsLabel(digit));

/// Tugmalar joyi (kasr qoldiqlarisiz, 0,01 pt aniqlikda).
List<String> _keys(WidgetTester tester) => [
  for (final d in ['1', '5', '0'])
    _key(
      tester,
      d,
    ).let((r) => '${r.left.toStringAsFixed(2)},${r.top.toStringAsFixed(2)},${r.width.toStringAsFixed(2)}'),
];

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  for (final (size, pad) in const [
    (Size(320, 568), EdgeInsets.only(top: 20)),
    (Size(360, 640), EdgeInsets.only(top: 24)),
    (Size(375, 667), EdgeInsets.only(top: 20)),
    (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
  ]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}: the watermark ends ≥ 16 pt above the keys', (
      tester,
    ) async {
      await _pump(tester, const LockScreen(), size: size, padding: pad);
      final key1 = _key(tester, '1');
      final mark = tester.getRect(_watermark);
      expect(mark.bottom, lessThanOrEqualTo(key1.top - 16 + 0.5), reason: 'key "1" is not on the watermark');
      if (size.height >= 800) expect(mark.width, closeTo(300, 0.01), reason: 'full size on tall phones');
      // Parda xuddi shu qoida bilan — qaytganda suv belgisi o'zgarmaydi.
      await _pump(tester, const PrivacyCover(), size: size, padding: pad);
      expect(tester.getRect(_watermark), mark);
    });
  }

  testWidgets('320×568: the title keeps ≥ 16 pt under the status bar', (tester) async {
    await _pump(tester, const LockScreen(), size: const Size(320, 568), padding: const EdgeInsets.only(top: 20));
    final title = tester.getRect(find.text(keepHyphenated(l.securityLockTitle)));
    expect(title.top, greaterThanOrEqualTo(20 + 16 - 0.5));
  });

  testWidgets('an incoming call: the pill slides in, the keys stay exactly where they were', (tester) async {
    final call = ValueNotifier(false);
    addTearDown(call.dispose);
    for (final (size, pad) in const [
      (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
      (Size(375, 667), EdgeInsets.only(top: 20)),
      (Size(360, 640), EdgeInsets.only(top: 24)),
    ]) {
      call.value = false;
      await _pump(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: call,
          builder: (_, on, _) => LockScreen(incomingCall: on),
        ),
        size: size,
        padding: pad,
      );
      final c = ProviderScope.containerOf(tester.element(find.byType(LockScreen)));
      expect(c.read(appLockProvider).phase, AppLockPhase.locked);
      final before = _keys(tester);
      call.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(_keys(tester), before, reason: 'mid-animation ${size.width}');
      await tester.pump(const Duration(milliseconds: 500));
      expect(_keys(tester), before, reason: 'after ${size.width}');
      expect(find.text(l.securityLockIncomingCall), findsOneWidget);
    }
  });

  test('watermark width rule', () {
    // 393×852 (34 pt pastki chet) — to'liq; qisqa ekranlar — kichikroq; yotqizilgan — to'liq.
    expect(lockWatermarkWidth(const Size(393, 852), const EdgeInsets.only(bottom: 34)), 300);
    final se = lockWatermarkWidth(const Size(375, 667), EdgeInsets.zero);
    expect(se, lessThan(300));
    expect(-36 + se / LockMark.aspect, lessThanOrEqualTo(667 - 60 - 4.6 * 80 - 16 + 1e-6));
    expect(lockWatermarkWidth(const Size(852, 393), EdgeInsets.zero), 300);
  });
}
