import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/image_editor/image_editor_screen.dart';

import 'preview_harness.dart';

/// Rasm muharriri → `build/previews/image_editor_*.png` (chizish, yashirish, kesish).
void main() {
  setUpAll(loadPreviewFonts);
  testWidgets('image editor', (tester) async {
    final bytes = (await rootBundle.load('assets/images/banners/lawyers.jpg')).buffer.asUint8List();
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    });
    await savePreview(tester, 'image_editor_open', ImageEditorScreen(path: 'x.jpg', image: image));
    const c = Offset(196, 420);
    await tester.tap(find.byKey(const ValueKey('image-edit-draw')));
    await tester.pumpAndSettle();
    await tester.dragFrom(c + const Offset(-120, -10), const Offset(140, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('image-edit-redact')));
    await tester.pumpAndSettle();
    await tester.dragFrom(c + const Offset(-60, 30), const Offset(150, 0));
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'image_editor_drawn');
    await tester.tap(find.byKey(const ValueKey('image-edit-crop')));
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'image_editor_crop');
  });
}
