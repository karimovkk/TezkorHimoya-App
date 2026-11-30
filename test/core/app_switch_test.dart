// Yagona on/off (2026-11-28, egasi: "iOS'da faqat yashil iOS switch, ko'k ishlatilmasin"): iOS'da tizimning
// almashtirgichi (CupertinoSwitch, yashil), Android'da — Material Switch; bosilganda qiymat o'zgaradi, null — nofaol.
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors, CupertinoSwitch;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

Future<List<bool>> _pump(WidgetTester tester, TargetPlatform platform, {bool enabled = true}) async {
  final changes = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light().copyWith(platform: platform),
      home: Scaffold(
        body: Center(child: AppSwitch(value: false, onChanged: enabled ? changes.add : null)),
      ),
    ),
  );
  return changes;
}

void main() {
  testWidgets('iOS: green system switch, tap turns it on', (tester) async {
    final changes = await _pump(tester, TargetPlatform.iOS);
    final sw = tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch));
    expect(sw.activeTrackColor, CupertinoColors.systemGreen);
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(changes, [true]);
  });

  testWidgets('Android: Material switch from the theme', (tester) async {
    final changes = await _pump(tester, TargetPlatform.android);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNothing);
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(changes, [true]);
  });

  testWidgets('disabled: no change on tap (both platforms)', (tester) async {
    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) {
      final changes = await _pump(tester, p, enabled: false);
      await tester.tap(find.byType(AppSwitch), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(changes, isEmpty, reason: '$p');
    }
  });
}
