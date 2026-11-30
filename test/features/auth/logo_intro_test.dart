import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/logo_intro.dart';

import '../../helpers/app_harness.dart';

void main() {
  late List<MethodCall> platformCalls;

  setUp(() {
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  bool vibrated() => platformCalls.any(
        (c) => c.method == 'HapticFeedback.vibrate' && c.arguments == 'HapticFeedbackType.mediumImpact',
      );

  testWidgets('vibrates once at the start and finishes after the animation', (tester) async {
    var finished = 0;
    await tester.pumpWidget(appHarness(Scaffold(body: Center(child: LogoIntro(onFinished: () => finished++)))));
    await tester.pump(const Duration(milliseconds: 350));
    expect(vibrated(), isTrue, reason: 'animatsiya boshlanganda tebranish');
    expect(finished, 0);

    // Animatsiya vaqtni birinchi kadrdan sanaydi — kichik qadamlar bilan suramiz.
    for (var i = 0; i < 22; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finished, 1);
    expect(platformCalls.where((c) => c.method == 'HapticFeedback.vibrate').length, 1, reason: 'faqat bir marta');

    // Barcha 4 bo'lak va yozuv chizilgan.
    expect(find.byType(Image), findsNWidgets(5));
  });

  testWidgets('reduce motion: no animation, finishes quickly', (tester) async {
    var finished = 0;
    await tester.pumpWidget(appHarness(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: Center(child: LogoIntro(onFinished: () => finished++))),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 450));
    expect(finished, 1);
  });
}
