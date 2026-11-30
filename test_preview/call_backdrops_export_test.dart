import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_backdrops.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';

/// Uchrashuv fonlarini PNG qilib `build/call_backdrops/<fon>.png` ga yozadi — native tekshiruv
/// (`tool/call_background/run.sh`) shu rasmlarni kadrga qo'yadi.
void main() {
  testWidgets('export call backdrops', (tester) async {
    final dir = Directory('build/call_backdrops')..createSync(recursive: true);
    for (final b in CallBackdrop.values) {
      final png = await tester.runAsync(() => renderCallBackdrop(b));
      expect(png, isNotNull, reason: b.name);
      File('${dir.path}/${b.name}.png').writeAsBytesSync(png!);
    }
  });
}
