import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute, immutable, listEquals;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Rasm muharririning sof qismi (2026-11-26, egasi: "rasmni yuborishdan oldin tahrirlash — sodda,
/// silliq"): burish, kesish, chizish va yashirish chiziqlari, ularni ekranga va faylga chizish.
///
/// Koordinatalar: chiziqlar ASL rasm pikselida saqlanadi (burish va kesish keyin o'zgarsa ham joyida
/// qoladi); kesish to'rtburchagi — BURILGAN rasmda, 0…1 ulushlarda.

enum ImageEditTool { crop, draw, redact }

@immutable
class EditStroke {
  const EditStroke({required this.points, required this.color, required this.width, required this.redact});

  /// Asl rasm pikselidagi nuqtalar.
  final List<Offset> points;
  final Color color;

  /// Asl rasm pikselida.
  final double width;

  /// Yashirish: to'liq qoplaydigan qalin chiziq (ostidagi piksellar faylga tushmaydi).
  final bool redact;

  EditStroke extend(Offset p) => EditStroke(points: [...points, p], color: color, width: width, redact: redact);
}

@immutable
class ImageEditState {
  const ImageEditState({this.turns = 0, this.crop = const Rect.fromLTRB(0, 0, 1, 1), this.strokes = const []});

  /// Soat yo'nalishida 90° burilishlar (0…3).
  final int turns;

  /// Burilgan rasmdagi kesish (0…1).
  final Rect crop;
  final List<EditStroke> strokes;

  bool get untouched => turns == 0 && crop == const Rect.fromLTRB(0, 0, 1, 1) && strokes.isEmpty;

  ImageEditState copyWith({int? turns, Rect? crop, List<EditStroke>? strokes}) =>
      ImageEditState(turns: turns ?? this.turns, crop: crop ?? this.crop, strokes: strokes ?? this.strokes);

  /// 90° o'ngga: kesish ham buriladi (ko'rinadigan qism o'sha qoladi).
  ImageEditState rotated() {
    final c = crop;
    return copyWith(turns: (turns + 1) % 4, crop: Rect.fromLTRB(1 - c.bottom, c.left, 1 - c.top, c.right));
  }

  @override
  bool operator ==(Object other) =>
      other is ImageEditState && other.turns == turns && other.crop == crop && listEquals(other.strokes, strokes);

  @override
  int get hashCode => Object.hash(turns, crop, strokes.length);
}

/// Burilgan rasm o'lchami.
Size rotatedSize(Size source, int turns) => turns.isOdd ? Size(source.height, source.width) : source;

/// Asl rasm pikselidan burilgan rasm pikseliga o'tkazuvchi matritsa.
Matrix4 rotationMatrix(Size source, int turns) {
  final w = source.width;
  final h = source.height;
  return switch (turns % 4) {
    1 =>
      Matrix4.identity()
        ..translateByDouble(h, 0, 0, 1)
        ..rotateZ(math.pi / 2),
    2 =>
      Matrix4.identity()
        ..translateByDouble(w, h, 0, 1)
        ..rotateZ(math.pi),
    3 =>
      Matrix4.identity()
        ..translateByDouble(0, w, 0, 1)
        ..rotateZ(-math.pi / 2),
    _ => Matrix4.identity(),
  };
}

/// Asl rasm pikselidan [view] o'lchamidagi ekranga (kesilgan qism to'liq sig'adi, o'rtada).
/// [cropped] false — butun burilgan rasm (kesish rejimi).
Matrix4 viewMatrix(Size source, ImageEditState s, Size view, {bool cropped = true}) {
  final rs = rotatedSize(source, s.turns);
  final c = cropped ? s.crop : const Rect.fromLTRB(0, 0, 1, 1);
  final cropPx = Rect.fromLTRB(c.left * rs.width, c.top * rs.height, c.right * rs.width, c.bottom * rs.height);
  final scale = math.min(view.width / cropPx.width, view.height / cropPx.height);
  final dx = (view.width - cropPx.width * scale) / 2;
  final dy = (view.height - cropPx.height * scale) / 2;
  return Matrix4.identity()
    ..translateByDouble(dx, dy, 0, 1)
    ..scaleByDouble(scale, scale, 1, 1)
    ..translateByDouble(-cropPx.left, -cropPx.top, 0, 1)
    ..multiply(rotationMatrix(source, s.turns));
}

/// Rasm va chiziqlarni [canvas] ga (matritsa allaqachon qo'llangan — asl piksellarda) chizadi.
void paintEdit(Canvas canvas, ui.Image image, List<EditStroke> strokes) {
  canvas.drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.medium);
  for (final s in strokes) {
    final paint = Paint()
      ..color = s.color
      ..strokeWidth = s.width
      ..style = PaintingStyle.stroke
      ..strokeCap = s.redact ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = !s.redact;
    if (s.points.length == 1) {
      canvas.drawPoints(ui.PointMode.points, s.points, paint);
      continue;
    }
    final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
    for (var i = 1; i < s.points.length; i++) {
      final a = s.points[i - 1];
      final b = s.points[i];
      // Silliq chiziq: o'rta nuqtalar orqali.
      path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    }
    path.lineTo(s.points.last.dx, s.points.last.dy);
    canvas.drawPath(path, paint);
  }
}

/// Natijani JPEG faylga yozadi (ilovaning vaqtinchalik papkasi, `chat_edits/`). Kesilgan qism
/// to'liq o'lchamda; JPEG kodlash fon isolate'da.
Future<File> exportEdit(ui.Image image, ImageEditState s, {int quality = 88}) async {
  final source = Size(image.width.toDouble(), image.height.toDouble());
  final rs = rotatedSize(source, s.turns);
  final c = s.crop;
  final cropPx = Rect.fromLTRB(c.left * rs.width, c.top * rs.height, c.right * rs.width, c.bottom * rs.height);
  final w = math.max(1, cropPx.width.round());
  final h = math.max(1, cropPx.height.round());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..translate(-cropPx.left, -cropPx.top)
    ..transform(rotationMatrix(source, s.turns).storage);
  paintEdit(canvas, image, s.strokes);
  final out = await recorder.endRecording().toImage(w, h);
  final data = await out.toByteData(format: ui.ImageByteFormat.rawRgba);
  out.dispose();
  final bytes = await compute(_encode, (data!.buffer.asUint8List(), w, h, quality));
  final dir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}chat_edits');
  await dir.create(recursive: true);
  final file = File('${dir.path}${Platform.pathSeparator}edit-${DateTime.now().millisecondsSinceEpoch}.jpg');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

Uint8List _encode((Uint8List, int, int, int) a) {
  final (rgba, w, h, q) = a;
  final image = img.Image.fromBytes(width: w, height: h, bytes: rgba.buffer, numChannels: 4);
  return img.encodeJpg(image, quality: q, chroma: img.JpegChroma.yuv420);
}

/// Rasmni ekran uchun o'qiydi (uzun tomoni ≤ [maxSide], EXIF burilishi qo'llangan).
Future<ui.Image> loadEditImage(String path, {int maxSide = 2560}) async {
  final bytes = await File(path).readAsBytes();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final long = math.max(descriptor.width, descriptor.height);
  final scale = long > maxSide ? maxSide / long : 1.0;
  final codec = await descriptor.instantiateCodec(
    targetWidth: (descriptor.width * scale).round(),
    targetHeight: (descriptor.height * scale).round(),
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return frame.image;
}
