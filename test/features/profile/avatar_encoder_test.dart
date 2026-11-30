import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/features/profile/logic/avatar_encoder.dart';

/// `data:<mime>;base64,<...>` → baytlar.
Uint8List _payload(String dataUrl) => base64Decode(dataUrl.substring(dataUrl.indexOf(',') + 1));

/// Siqilmaydigan (shovqinli) rasm: PNG katta chiqadi.
img.Image _noise(int w, int h) {
  final im = img.Image(width: w, height: h);
  var seed = 7;
  for (final p in im) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    p
      ..r = seed & 0xff
      ..g = (seed >> 8) & 0xff
      ..b = (seed >> 16) & 0xff;
  }
  return im;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a large photo is scaled to 512 px on the longest side and sent as JPEG', () async {
    final png = img.encodePng(img.Image(width: 1024, height: 512));
    final url = await avatarDataUrl(png);
    expect(url, startsWith('data:image/jpeg;base64,'));
    final out = img.decodeJpg(_payload(url))!;
    expect(out.width, 512);
    expect(out.height, 256);
  });

  test('a small image with a short data URL is kept as is (web PhotoUpload)', () async {
    final png = img.encodePng(img.Image(width: 64, height: 32));
    expect(await avatarDataUrl(png), 'data:image/png;base64,${base64Encode(png)}');
  });

  test('a small image whose data URL is 200 000 chars or longer is re-encoded as JPEG, same size', () async {
    final png = img.encodePng(_noise(400, 300));
    expect(base64Encode(png).length, greaterThan(200000));
    final url = await avatarDataUrl(png);
    expect(url, startsWith('data:image/jpeg;base64,'));
    final out = img.decodeJpg(_payload(url))!;
    expect((out.width, out.height), (400, 300));
  });

  test('an unknown format (BMP) is re-encoded as JPEG', () async {
    final bmp = img.encodeBmp(img.Image(width: 10, height: 10));
    expect(imageMimeOf(bmp), isNull);
    expect(await avatarDataUrl(bmp), startsWith('data:image/jpeg;base64,'));
  });

  test('bytes that are not an image throw', () async {
    await expectLater(avatarDataUrl(Uint8List.fromList(utf8.encode('not an image'))), throwsA(anything));
  });

  test('JPEG encoder reads an RGBA view at an offset', () {
    final backing = Uint8List(4 + 2 * 2 * 4);
    final view = Uint8List.view(backing.buffer, 4, 2 * 2 * 4);
    for (var i = 0; i < view.length; i += 4) {
      view
        ..[i] = 255
        ..[i + 3] = 255;
    }
    final out = img.decodeJpg(encodeAvatarJpeg(view, 2, 2))!;
    final p = out.getPixel(0, 0);
    expect(p.r, greaterThan(200));
    expect(p.g, lessThan(60));
    expect(p.b, lessThan(60));
  });

  test('image type from magic bytes', () {
    expect(imageMimeOf(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(imageMimeOf(img.encodePng(img.Image(width: 1, height: 1))), 'image/png');
    expect(imageMimeOf(Uint8List.fromList(utf8.encode('GIF89a'))), 'image/gif');
    expect(imageMimeOf(Uint8List.fromList([...utf8.encode('RIFF'), 0, 0, 0, 0, ...utf8.encode('WEBP')])), 'image/webp');
    expect(imageMimeOf(Uint8List(2)), isNull);
  });
}
