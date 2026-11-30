import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

import 'feedback_form.dart';

/// Skrinshot eng uzun tomoni (web `shrink`: 1600 px) va JPEG sifati (0.8).
const feedbackShotMaxSide = 1600;
const feedbackShotQuality = 80;

/// Asl rasm chegarasi. Web 5 MB qo'yadi (brauzer rasmni siqmasdan oldin
/// tekshiradi); ilova baribir 1600 px JPEG'ga siqadi, shuning uchun telefon
/// suratlari (5–12 MB) ham qabul qilinadi — xotira uchun 20 MB chegara.
const feedbackShotMaxBytes = 20 * 1024 * 1024;

/// Skrinshotni qabul qilib bo'lmadi.
enum FeedbackShotProblem {
  /// Rasm emas (yoki ochib bo'lmaydi).
  type,

  /// Juda katta.
  tooBig,
}

class FeedbackShotError implements Exception {
  const FeedbackShotError(this.problem);

  final FeedbackShotProblem problem;
}

/// Galereyadan rasm tanlaydi va siqilgan JPEG data URL qaytaradi. null —
/// foydalanuvchi bekor qildi (yoki ilova qulfi turibdi). Yaroqsiz rasm —
/// [FeedbackShotError].
Future<FeedbackShot?> pickFeedbackShot() async {
  // Ilova qulfi turganda galereya ochilmaydi (qulf ustida chiqardi).
  if (AppLockTrip.blocking) return null;
  AppLockTrip.expectReturn();
  final file = await FilePicker.pickFile(
    type: FileType.image,
    // iOS: HEIC kabi formatlar mos (JPEG) ko'rinishga o'giriladi.
    darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  return FeedbackShot(name: _jpegName(file.name), dataUrl: await feedbackShotDataUrl(bytes));
}

/// Fayl nomi `.jpg` bilan (siqilgandan keyin JPEG).
String _jpegName(String name) {
  final base = name.trim().isEmpty ? 'screenshot' : name.trim().replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,5}$'), '');
  return '$base.jpg';
}

/// Rasm baytlari → `data:image/jpeg;base64,...`: eng uzun tomoni
/// [feedbackShotMaxSide] gacha kichraytiriladi, JPEG (sifat 0.8) — web
/// `canvas.toDataURL("image/jpeg", 0.8)` kabi. Rasm emas — [FeedbackShotError].
Future<String> feedbackShotDataUrl(Uint8List bytes) async {
  if (bytes.length > feedbackShotMaxBytes) throw const FeedbackShotError(FeedbackShotProblem.tooBig);
  final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final ui.ImageDescriptor descriptor;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
  } catch (_) {
    throw const FeedbackShotError(FeedbackShotProblem.type);
  } finally {
    buffer.dispose();
  }
  try {
    final w = descriptor.width;
    final h = descriptor.height;
    final k = math.min(1.0, feedbackShotMaxSide / math.max(1, math.max(w, h)));
    // Rasm darhol kerakli o'lchamda ochiladi (katta surat xotirani to'ldirmasin).
    final codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (w * k).round()),
      targetHeight: math.max(1, (h * k).round()),
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final rgba = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (rgba == null) throw const FeedbackShotError(FeedbackShotProblem.type);
        final pixels = rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes);
        final width = frame.image.width;
        final height = frame.image.height;
        // JPEG kodlash alohida isolate'da (interfeys qotmasin).
        final jpeg = await Isolate.run(() => encodeFeedbackJpeg(pixels, width, height));
        return 'data:image/jpeg;base64,${base64Encode(jpeg)}';
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } finally {
    descriptor.dispose();
  }
}

/// RGBA piksellar → JPEG (sifat 0.8). Shaffof joylar oq fonga tushadi
/// (skrinshot o'qilishi uchun; web kanvasi qora qiladi).
Uint8List encodeFeedbackJpeg(Uint8List rgba, int width, int height) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final flat = img.Image(width: width, height: height)..clear(img.ColorRgb8(255, 255, 255));
  img.compositeImage(flat, image);
  return img.encodeJpg(flat, quality: feedbackShotQuality, chroma: img.JpegChroma.yuv420);
}
