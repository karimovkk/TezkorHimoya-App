import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';

// Hujjat shrifti — PT Serif (ParaType Free Font License): 4 ta yuz
// ro'yxatdan o'tgan, fayllar to'g'ri TTF, o'zbek kirill va yangi lotin
// harflari bor; amaldagi lotindagi ʻ (U+02BB) yo'q — Inter'dan olinadi.

/// TTF `cmap` (format 4, BMP) dagi kod nuqtalari.
Set<int> _codepoints(ByteData d) {
  final tables = d.getUint16(4);
  var cmap = -1;
  for (var t = 0; t < tables; t++) {
    final tag = String.fromCharCodes([for (var i = 0; i < 4; i++) d.getUint8(12 + 16 * t + i)]);
    if (tag == 'cmap') cmap = d.getUint32(12 + 16 * t + 8);
  }
  expect(cmap, greaterThan(0), reason: 'no cmap table');
  final out = <int>{};
  final count = d.getUint16(cmap + 2);
  for (var i = 0; i < count; i++) {
    final sub = cmap + d.getUint32(cmap + 4 + 8 * i + 4);
    if (d.getUint16(sub) != 4) continue;
    final segs = d.getUint16(sub + 6) ~/ 2;
    for (var s = 0; s < segs; s++) {
      final end = d.getUint16(sub + 14 + 2 * s);
      final start = d.getUint16(sub + 16 + 2 * segs + 2 * s);
      for (var c = start; c <= end && c != 0xFFFF; c++) {
        out.add(c);
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PT Serif: four faces in the font manifest under the family the viewer uses', () async {
    final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    final family = manifest.cast<Map<String, dynamic>>().firstWhere((f) => f['family'] == DocPalette.serif);
    final assets = [for (final f in (family['fonts'] as List).cast<Map<String, dynamic>>()) f['asset']];
    expect(assets, [
      'assets/fonts/PTSerif-Regular.ttf',
      'assets/fonts/PTSerif-Italic.ttf',
      'assets/fonts/PTSerif-Bold.ttf',
      'assets/fonts/PTSerif-BoldItalic.ttf',
    ]);
    expect(DocPalette.fallback, ['Inter']);
  });

  test('every face is a TrueType font with Uzbek cyrillic and new latin letters; ʻ comes from Inter', () async {
    for (final face in ['Regular', 'Italic', 'Bold', 'BoldItalic']) {
      final data = await rootBundle.load('assets/fonts/PTSerif-$face.ttf');
      expect(data.getUint32(0), 0x00010000, reason: '$face: not a TrueType font');
      final cps = _codepoints(data);
      for (final ch in 'ЎўҚқҒғҲҳЁёЪъ ÖöĞğŞşÇç ʼ «»№—'.runes.where((r) => r != 0x20)) {
        expect(cps, contains(ch), reason: '$face: no ${String.fromCharCode(ch)}');
      }
      expect(cps, isNot(contains(0x02BB)), reason: '$face: ʻ is expected from the Inter fallback');
    }
    final inter = _codepoints(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    expect(inter, contains(0x02BB));
  });

  test('the ParaType license ships with the app', () async {
    final text = await rootBundle.loadString('assets/fonts/PT-Serif-License.txt');
    expect(text, contains('Copyright © 2010 ParaType Ltd.'));
    expect(text, contains('ParaType Ltd grants you the right to use, copy, modify this font'));
    expect(text, contains('pt_openlicense_eng.asp'));
  });
}
