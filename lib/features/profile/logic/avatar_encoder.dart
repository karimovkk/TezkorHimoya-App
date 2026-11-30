import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

/// Profil rasmi `avatar_url` ga data URL sifatida yuboriladi (yuklash
/// endpointi yo'q). Web (`components/register/PhotoUpload.tsx`):
/// - rasm 512 px dan katta bo'lmasa va data URL 200 000 belgidan qisqa
///   bo'lsa, o'zgarishsiz yuboriladi;
/// - aks holda eng uzun tomoni 512 px gacha kichraytirilib, JPEG (sifat
///   0.85) qilinadi.
const avatarMaxSide = 512;
const avatarJpegQuality = 85;
const _keepAsIsMaxChars = 200000;

/// Galereyadan rasm tanlaydi va data URL qaytaradi. null — foydalanuvchi bekor qildi.
/// Rasmni o'qib bo'lmasa xato tashlanadi.
Future<String?> pickAvatarDataUrl() async {
  // Ilova qulfi turganda galereya ochilmaydi (qulf ustida chiqardi).
  if (AppLockTrip.blocking) return null;
  AppLockTrip.expectReturn();
  final file = await FilePicker.pickFile(
    type: FileType.image,
    // iOS: HEIC kabi formatlar mos (JPEG) ko'rinishga o'giriladi.
    darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
  );
  if (file == null) return null;
  return avatarDataUrl(await file.readAsBytes());
}

/// Rasm baytlari → `data:image/...;base64,...`. Kichik rasm o'zgarishsiz
/// qoladi, kattasi eng uzun tomoni 512 px bo'lguncha kichraytirilib JPEG
/// (sifat 0.85) qilinadi. O'qib bo'lmaydigan rasmda xato tashlanadi.
Future<String> avatarDataUrl(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final ui.ImageDescriptor descriptor;
  try {
    // Rasm emas bo'lsa shu yerda xato tashlanadi.
    descriptor = await ui.ImageDescriptor.encoded(buffer);
  } finally {
    // Deskriptor xotiraga o'z havolasini saqlab qoladi.
    buffer.dispose();
  }
  try {
    final w = descriptor.width;
    final h = descriptor.height;
    final k = math.min(1.0, avatarMaxSide / math.max(1, math.max(w, h)));
    final mime = imageMimeOf(bytes);
    if (k == 1.0 && mime != null) {
      final url = 'data:$mime;base64,${base64Encode(bytes)}';
      if (url.length < _keepAsIsMaxChars) return url;
    }
    // Rasm darhol kerakli o'lchamda ochiladi (katta foto xotirani to'ldirmasin).
    final codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (w * k).round()),
      targetHeight: math.max(1, (h * k).round()),
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final rgba = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (rgba == null) throw StateError('avatar decode');
        final pixels = rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes);
        final jpeg = await _jpegInBackground(pixels, frame.image.width, frame.image.height);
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

/// JPEG kodlash alohida isolate'da (interfeys qotmasin).
Future<Uint8List> _jpegInBackground(Uint8List rgba, int width, int height) =>
    Isolate.run(() => encodeAvatarJpeg(rgba, width, height));

/// RGBA piksellar → JPEG (sifat 0.85, web `canvas.toDataURL("image/jpeg", 0.85)`
/// kabi 4:2:0). JPEG'da shaffoflik yo'q — web kanvasi kabi qora fonga tushadi.
Uint8List encodeAvatarJpeg(Uint8List rgba, int width, int height) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return img.encodeJpg(image, quality: avatarJpegQuality, chroma: img.JpegChroma.yuv420);
}

/// Rasm turi birinchi baytlardan (JPEG, PNG, GIF, WebP), noma'lum bo'lsa null.
String? imageMimeOf(Uint8List b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
  if (b.length >= 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return 'image/gif';
  if (b.length >= 12 &&
      b[0] == 0x52 &&
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x46 &&
      b[8] == 0x57 &&
      b[9] == 0x45 &&
      b[10] == 0x42 &&
      b[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}
