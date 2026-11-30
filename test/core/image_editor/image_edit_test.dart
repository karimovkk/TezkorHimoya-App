import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/image_editor/image_edit.dart';
import 'package:tezkor_himoya_app/core/widgets/image_editor/image_editor_screen.dart';

import '../../helpers/app_harness.dart';

Future<ui.Image> _image(int w, int h) async {
  final r = ui.PictureRecorder();
  Canvas(r).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFF3366CC));
  return r.endRecording().toImage(w, h);
}

void main() {
  test('rotation maps the original corners onto the rotated image', () {
    const src = Size(400, 200);
    for (var t = 0; t < 4; t++) {
      final m = rotationMatrix(src, t);
      final rs = rotatedSize(src, t);
      final corners = [
        Offset.zero,
        const Offset(400, 0),
        const Offset(400, 200),
        const Offset(0, 200),
      ].map((p) => MatrixUtils.transformPoint(m, p)).toList();
      for (final c in corners) {
        expect(c.dx, inInclusiveRange(-0.01, rs.width + 0.01), reason: 'turns $t');
        expect(c.dy, inInclusiveRange(-0.01, rs.height + 0.01), reason: 'turns $t');
      }
    }
    expect(rotatedSize(src, 1), const Size(200, 400));
  });

  test('rotating keeps the same visible part (crop turns with the image)', () {
    const s = ImageEditState(crop: Rect.fromLTRB(0.1, 0.2, 0.5, 0.6));
    final r = s.rotated();
    expect(r.turns, 1);
    expect(r.crop.left, closeTo(0.4, 1e-9));
    expect(r.crop.top, closeTo(0.1, 1e-9));
    expect(r.crop.right, closeTo(0.8, 1e-9));
    expect(r.crop.bottom, closeTo(0.5, 1e-9));
    expect(r.rotated().rotated().rotated().crop.left, closeTo(0.1, 1e-9), reason: '4 turns = back');
    expect(const ImageEditState().untouched, isTrue);
  });

  testWidgets('draw → undo → redo; tools switch; closing returns nothing', (tester) async {
    final image = await tester.runAsync(() => _image(800, 600));
    File? result;
    var closed = false;
    await tester.pumpWidget(
      appHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<File>(
                MaterialPageRoute(
                  builder: (_) => ImageEditorScreen(path: 'x.jpg', image: image),
                ),
              );
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('image-edit-draw')));
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byType(CustomPaint).first);
    await tester.dragFrom(center, const Offset(60, 30));
    await tester.pumpAndSettle();
    IconButton undo() => tester.widget<IconButton>(find.byKey(const ValueKey('image-edit-undo')));
    IconButton redo() => tester.widget<IconButton>(find.byKey(const ValueKey('image-edit-redo')));
    expect(undo().onPressed, isNotNull);
    await tester.tap(find.byKey(const ValueKey('image-edit-undo')));
    await tester.pumpAndSettle();
    expect(undo().onPressed, isNull);
    expect(redo().onPressed, isNotNull);
    await tester.tap(find.byKey(const ValueKey('image-edit-crop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('image-edit-rotate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('image-edit-close')));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });
}
