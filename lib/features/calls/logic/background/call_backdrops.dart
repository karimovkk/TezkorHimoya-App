import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';

// Fon rasmlari kamera kadrining o'zi (ilova temasi emas): ranglar shu yerda, yorug' va qorong'i temada bir xil.
const _studioCenter = ui.Color(0xFFF5F7FA);
const _studioMid = ui.Color(0xFFDDE3EB);
const _studioEdge = ui.Color(0xFFB7C1CE);
const _officeTop = ui.Color(0xFF6F86A3);
const _officeBottom = ui.Color(0xFF3E516B);
const _officeWindow = ui.Color(0xFFE4EEF9);
const _officeWarm = ui.Color(0xFFFFDCA8);
const _plant = ui.Color(0xFF2F4A3A);
const _desk = ui.Color(0xFF2C3A4E);
const _brandTop = ui.Color(0xFF2B78FF);
const _brandBottom = ui.Color(0xFF0838A8);
const _brandLight = ui.Color(0xFF7FB2FF);
const _warmTop = ui.Color(0xFFF1E6D7);
const _warmBottom = ui.Color(0xFFD5BEA1);
const _lamp = ui.Color(0xFFFFE4B8);
const _shelfWood = ui.Color(0xFF8E6A47);
const _warmBooks = [
  ui.Color(0xFF6E3B32),
  ui.Color(0xFF3F5872),
  ui.Color(0xFFC59A55),
  ui.Color(0xFF52694A),
  ui.Color(0xFFA9573F),
  ui.Color(0xFFE2D3B8),
];
const _plantWarm = ui.Color(0xFF5C7A4F);
const _warmFloor = ui.Color(0xFFB79E7E);
const _white = ui.Color(0xFFFFFFFF);
const _shade = ui.Color(0xFF000000);

/// Fon rasmini chizadi ([size] — butun maydon). Bitta chizma ikki joyda: oynadagi kichik ko'rinish va kameraga
/// beriladigan rasm ([renderCallBackdrop]) — ko'rgan narsangiz suhbatdoshga ham shunday boradi.
///
/// Rasm kadrga to'liq yoyilib, o'rtadan kesiladi: tik kadrda faqat o'rtadagi ~56 % en ko'rinadi — asosiy
/// shakllar shu oraliqda (x 0,22…0,78) va yuqori yarmida (pastda odam turadi). Hammasi fokusdan tashqaridagidek
/// yumshoq — haqiqiy fonga o'xshaydi va odamdan e'tiborni tortmaydi.
void paintCallBackdrop(ui.Canvas canvas, ui.Size size, CallBackdrop backdrop) {
  final rect = ui.Offset.zero & size;
  final s = math.max(size.width, size.height);
  ui.Offset at(double x, double y) => ui.Offset(size.width * x, size.height * y);
  ui.Rect box(double l, double t, double r, double b) =>
      ui.Rect.fromLTRB(size.width * l, size.height * t, size.width * r, size.height * b);
  ui.Paint soft(ui.Color color, double blur) => ui.Paint()
    ..color = color
    ..isAntiAlias = true
    ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, s * blur);
  void glow(ui.Offset c, double r, ui.Color color, double alpha) {
    canvas.drawCircle(
      c,
      r,
      ui.Paint()
        ..shader = ui.Gradient.radial(c, r, [color.withValues(alpha: alpha), color.withValues(alpha: 0)])
        ..isAntiAlias = true,
    );
  }

  void shadeBottom(double from, double alpha) => canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.linear(at(0.5, from), at(0.5, 1), [
        _shade.withValues(alpha: 0),
        _shade.withValues(alpha: alpha),
      ]),
  );

  switch (backdrop) {
    case CallBackdrop.studio:
      // Fotostudiya foni: o'rtasi yorug', chetlari yumshoq to'q; devor va pol tutashgan joy sezilar-sezilmas.
      canvas.drawRect(
        rect,
        ui.Paint()
          ..shader = ui.Gradient.radial(at(0.5, 0.36), s * 0.8, [_studioCenter, _studioMid, _studioEdge], [0, 0.55, 1]),
      );
      canvas.drawRect(box(0, 0.7, 1, 0.78), soft(_shade.withValues(alpha: 0.035), 0.03));
      shadeBottom(0.74, 0.08);
    case CallBackdrop.office:
      // Kechki ofis, fokusdan tashqarida: baland derazalar, orasida ingichka ustunlar, shahar chiroqlari,
      // chapda xona o'simligi, pastda stol.
      canvas.drawRect(
        rect,
        ui.Paint()..shader = ui.Gradient.linear(at(0.5, 0), at(0.5, 1), [_officeTop, _officeBottom]),
      );
      for (var i = 0; i < 7; i++) {
        final left = 0.015 + i * 0.16;
        final r = box(left, 0.05, left + 0.135, 0.72);
        canvas.drawRect(
          r,
          soft(_officeWindow, 0.012)
            ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
              _officeWindow.withValues(alpha: 0.5),
              _officeWindow.withValues(alpha: 0.14),
            ]),
        );
      }
      canvas.drawRect(box(0, 0.335, 1, 0.35), soft(_officeBottom.withValues(alpha: 0.5), 0.006));
      for (final (x, y, r, warm, a) in const [
        (0.26, 0.2, 0.022, true, 0.7),
        (0.31, 0.46, 0.016, false, 0.6),
        (0.37, 0.28, 0.03, false, 0.45),
        (0.43, 0.13, 0.014, true, 0.65),
        (0.5, 0.4, 0.02, true, 0.5),
        (0.56, 0.22, 0.026, false, 0.55),
        (0.62, 0.52, 0.018, true, 0.6),
        (0.67, 0.12, 0.02, false, 0.5),
        (0.73, 0.33, 0.028, true, 0.55),
        (0.77, 0.6, 0.015, false, 0.45),
        (0.12, 0.3, 0.03, true, 0.5),
        (0.9, 0.24, 0.026, false, 0.5),
      ]) {
        glow(at(x, y), s * r * 1.6, warm ? _officeWarm : _white, a);
      }
      // O'simlik — bir necha qatlamli yumshoq barglar.
      for (final (x, y, rx, ry) in const [
        (0.27, 0.6, 0.06, 0.1),
        (0.22, 0.66, 0.05, 0.08),
        (0.31, 0.68, 0.05, 0.07),
        (0.26, 0.52, 0.04, 0.07),
      ]) {
        canvas.drawOval(
          ui.Rect.fromCenter(center: at(x, y), width: s * rx * 2, height: s * ry * 2),
          soft(_plant, 0.02),
        );
      }
      canvas.drawRect(box(0, 0.76, 1, 1), soft(_desk, 0.012));
      shadeBottom(0.7, 0.25);
    case CallBackdrop.brand:
      // Tezkor Himoya ko'ki: qiyalik, yumshoq nur doiralari va o'ng pastda ingichka yoylar.
      canvas.drawRect(
        rect,
        ui.Paint()..shader = ui.Gradient.linear(at(0.15, 0), at(0.85, 1), [_brandTop, _brandBottom]),
      );
      glow(at(0.32, 0.22), s * 0.36, _white, 0.2);
      glow(at(0.72, 0.16), s * 0.2, _white, 0.16);
      glow(at(0.62, 0.72), s * 0.4, _brandLight, 0.3);
      final arcs = ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = s * 0.006
        ..isAntiAlias = true
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, s * 0.002);
      for (final (r, a) in const [(0.36, 0.14), (0.5, 0.1), (0.64, 0.07), (0.78, 0.05)]) {
        canvas.drawCircle(at(0.86, 0.96), s * r, arcs..color = _white.withValues(alpha: a));
      }
      canvas.drawRect(
        rect,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            at(0.2, 0.1),
            at(0.6, 0.5),
            [_white.withValues(alpha: 0), _white.withValues(alpha: 0.07), _white.withValues(alpha: 0)],
            [0, 0.5, 1],
          ),
      );
    case CallBackdrop.warm:
      // Uydagi ish xonasi: iliq devor, chapda kitob javoni, o'ngda chiroq nuri va o'simlik — hammasi yumshoq.
      canvas.drawRect(rect, ui.Paint()..shader = ui.Gradient.linear(at(0.5, 0), at(0.5, 1), [_warmTop, _warmBottom]));
      glow(at(0.68, 0.2), s * 0.46, _lamp, 0.6);
      final shelf = box(0.2, 0.1, 0.42, 0.7);
      canvas.drawRect(shelf, soft(_shelfWood.withValues(alpha: 0.85), 0.016));
      for (var row = 0; row < 4; row++) {
        final top = shelf.top + shelf.height * (0.05 + row * 0.24);
        var x = shelf.left + shelf.width * 0.06;
        for (var i = 0; i < 7; i++) {
          final w = shelf.width * (0.08 + (i * 3 + row) % 4 * 0.025);
          if (x + w > shelf.right - shelf.width * 0.05) break;
          final tall = shelf.height * (0.16 + (i + row) % 3 * 0.015);
          canvas.drawRect(
            ui.Rect.fromLTWH(x, top + shelf.height * 0.19 - tall, w, tall),
            soft(_warmBooks[(i + row * 2) % _warmBooks.length], 0.008),
          );
          x += w + shelf.width * 0.02;
        }
      }
      for (final (x, y, rx, ry) in const [
        (0.74, 0.56, 0.05, 0.09),
        (0.7, 0.62, 0.04, 0.07),
        (0.78, 0.63, 0.04, 0.06),
      ]) {
        canvas.drawOval(
          ui.Rect.fromCenter(center: at(x, y), width: s * rx * 2, height: s * ry * 2),
          soft(_plantWarm, 0.018),
        );
      }
      canvas.drawRect(box(0, 0.78, 1, 1), soft(_warmFloor, 0.01));
      shadeBottom(0.72, 0.1);
  }
}

// Kichik ko'rinishdagi xona (xiralashtirish kartalari): devor, deraza, javon.
const _roomWallTop = ui.Color(0xFFE8DFD3);
const _roomWallBottom = ui.Color(0xFFCDBFAD);
const _roomSkyTop = ui.Color(0xFFD3E6F7);
const _roomSkyBottom = ui.Color(0xFF9CC0E4);
const _roomFrame = ui.Color(0xFF7A6A58);
const _roomShelf = ui.Color(0xFF8A6A4C);
const _roomFloor = ui.Color(0xFFB09A80);
const _books = [ui.Color(0xFF3F5A8A), ui.Color(0xFFA0453E), ui.Color(0xFFD2A24C), ui.Color(0xFF4E7D5B)];
const _person = ui.Color(0xFF2E3846);

/// Oddiy xona (xiralashtirish kartalaridagi kichik ko'rinish): devor, deraza va kitob javoni.
void paintCallRoom(ui.Canvas canvas, ui.Size size) {
  final w = size.width;
  final h = size.height;
  final rect = ui.Offset.zero & size;
  canvas.drawRect(
    rect,
    ui.Paint()..shader = ui.Gradient.linear(ui.Offset(0, 0), ui.Offset(0, h), [_roomWallTop, _roomWallBottom]),
  );
  final window = ui.Rect.fromLTRB(w * 0.06, h * 0.12, w * 0.4, h * 0.6);
  canvas
    ..drawRect(
      window,
      ui.Paint()..shader = ui.Gradient.linear(window.topCenter, window.bottomCenter, [_roomSkyTop, _roomSkyBottom]),
    )
    ..drawRect(
      window,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.025)
        ..color = _roomFrame,
    )
    ..drawLine(
      window.topCenter,
      window.bottomCenter,
      ui.Paint()
        ..strokeWidth = math.max(1, w * 0.015)
        ..color = _roomFrame,
    );
  final shelf = ui.Rect.fromLTRB(w * 0.64, h * 0.1, w * 0.97, h * 0.66);
  canvas.drawRect(shelf, ui.Paint()..color = _roomShelf);
  for (var row = 0; row < 3; row++) {
    final top = shelf.top + shelf.height * (0.06 + row * 0.32);
    final bottom = top + shelf.height * 0.24;
    var x = shelf.left + shelf.width * 0.08;
    for (var i = 0; i < 5; i++) {
      final bw = shelf.width * (0.1 + (i + row) % 3 * 0.03);
      if (x + bw > shelf.right - shelf.width * 0.06) break;
      canvas.drawRect(
        ui.Rect.fromLTRB(x, top + (i.isEven ? 0 : shelf.height * 0.03), x + bw, bottom),
        ui.Paint()..color = _books[(i + row) % _books.length],
      );
      x += bw + shelf.width * 0.03;
    }
  }
  canvas.drawRect(ui.Rect.fromLTRB(0, h * 0.8, w, h), ui.Paint()..color = _roomFloor);
}

/// Odam siluyeti (bosh va yelkalar) — kichik ko'rinishlarda: fon qayerda, odam qayerda — bir qarashda.
/// Ingichka oq chiziq bilan: yorug' va to'q fonda ham ajralib turadi.
void paintCallSilhouette(ui.Canvas canvas, ui.Size size) {
  final w = size.width;
  final h = size.height;
  final head = ui.Offset(w * 0.5, h * 0.44);
  final r = math.min(w, h) * 0.17;
  final body = ui.Path()
    ..moveTo(w * 0.16, h)
    ..cubicTo(w * 0.16, h * 0.72, w * 0.32, h * 0.64, w * 0.5, h * 0.64)
    ..cubicTo(w * 0.68, h * 0.64, w * 0.84, h * 0.72, w * 0.84, h)
    ..close();
  final fill = ui.Paint()
    ..color = _person
    ..isAntiAlias = true;
  final edge = ui.Paint()
    ..color = _white.withValues(alpha: 0.7)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = math.max(1, math.min(w, h) * 0.02)
    ..isAntiAlias = true;
  canvas
    ..drawPath(body, fill)
    ..drawPath(body, edge)
    ..drawCircle(head, r, fill)
    ..drawCircle(head, r, edge);
}

/// Kameraga beriladigan fon rasmi (PNG, [size] × [size]): native kadr o'lchamiga to'liq yoyib, o'rtadan kesadi.
/// 1280 — 720p kadrda ham piksel-piksel. null — chizib bo'lmadi.
Future<Uint8List?> renderCallBackdrop(CallBackdrop backdrop, {int size = 1280}) async {
  final recorder = ui.PictureRecorder();
  paintCallBackdrop(ui.Canvas(recorder), ui.Size(size.toDouble(), size.toDouble()), backdrop);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(size, size);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } catch (_) {
    return null;
  } finally {
    picture.dispose();
  }
}
