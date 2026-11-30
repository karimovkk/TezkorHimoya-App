// Ilova belgisidagi tezkor menyu (quick actions) belgilarini yasash:
//
//   dart run tool/launch_assets.dart
//
// Manba — ilovaning bir rangli belgilari (`assets/images/glyphs/`,
// `assets/images/services/`, shaffof fon). Har biri shaffof chetlaridan
// kesiladi, kvadratga joylanadi va bir rangli (faqat alfa) qilinadi:
//
// - iOS: `ios/Runner/Assets.xcassets/qa_<kalit>.imageset/` — @2x 70 px, @3x
//   105 px (35 pt), belgi maydonning ~84 % i, "template" (rangini tizim
//   beradi);
// - Android: `res/drawable-nodpi/glyph_<kalit>.png` (kesilgan glif) va
//   `res/drawable-anydpi-v26/qa_<kalit>.xml` (Android 8+: oq fon, markazda brend
//   ko'k glif), `res/drawable/qa_<kalit>.xml` (Android 7.1: oq doira).
//
// Bosh ekran vidjetlari (shu skript, 2026-11-20):
//
// - iOS: `ios/TezkorLiveActivity/Assets.xcassets/Widget<Nom>.imageset/` —
//   kesilgan glif (nisbati saqlanadi), "template" (vidjetda oq, "tusli"
//   rejimda tizim rangi);
// - Android: `res/drawable-nodpi/glyph_<kalit>.png` (tezkor menyudagi bilan bir
//   xil; vidjet tartibida `android:tint` bilan bo'yaladi) va
//   `res/drawable-nodpi/widget_logo.png` (logo qalqoni, oq qilib bo'yaladi).
//
// Kalit nomi — `LaunchKey` (`lib/core/launch/launch_key.dart`), belgi nomi
// `qa_<kalit>` — `QuickLaunchItem.icon`. `sips` ishlatilmaydi (to'ldirishi
// shaffof emas).
//
// Android matnlari, kirill (2026-11-20): `res/values-b+uz+Cyrl/launch_strings.xml`
// — `values-uz/launch_strings.xml` dan `UzTranslit.latToCyr` bilan. Qurilma tili
// o'zbek (kirill) bo'lsa `values-uz` mos kelmaydi (Android uni lotin deb
// hisoblaydi) va vidjetlar inglizcha chiqardi. `values-uz` o'zgarsa — shu
// skriptni qayta ishga tushiring.
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Kalit → manba rasm.
const _sources = {
  'ai': 'assets/images/glyphs/ai.png',
  'sos': 'assets/images/services/sos.png',
  'orders': 'assets/images/services/orders.png',
  'chats': 'assets/images/glyphs/chat.png',
  'requests': 'assets/images/glyphs/inbox.png',
  'cases': 'assets/images/glyphs/briefcase.png',
  'profile': 'assets/images/glyphs/person.png',
  'onboarding': 'assets/images/glyphs/certificate.png',
  // Sotuvchining "Xizmatlarim" (2026-11-21, v3): do'kon belgisi.
  'services': 'assets/images/glyphs/store.png',
};

/// Vidjet tugmalari: kalit → (iOS rasm nomi, manba rasm).
const _widgetSources = {
  'sos': ('WidgetSos', 'assets/images/services/sos.png'),
  'urgent': ('WidgetUrgent', 'assets/images/services/urgent.png'),
  'ai': ('WidgetAi', 'assets/images/glyphs/ai.png'),
};

/// Vidjet sarlavhasidagi logo (Android; iOS kengaytmada `LogoMark` bor).
const _widgetLogo = 'assets/images/logo/mark_dark.png';

/// Android logo balandligi (px): 16 dp × xxxhdpi va zaxira.
const _widgetLogoHeight = 128;

const _iosAssets = 'ios/Runner/Assets.xcassets';
const _iosWidgetAssets = 'ios/TezkorLiveActivity/Assets.xcassets';
const _androidRes = 'android/app/src/main/res';

/// iOS tezkor menyu belgisi: 35 pt kvadrat, glif maydonning shuncha qismi.
const _iosPoints = 35;
const _iosFill = 0.84;

void main() {
  for (final e in _sources.entries) {
    final glyph = _glyph(e.value);
    _writeIos(e.key, glyph);
    _writeAndroid(e.key, glyph);
    stdout.writeln('qa_${e.key}: ${glyph.width}×${glyph.height} ← ${e.value}');
  }
  for (final e in _widgetSources.entries) {
    final (name, path) = e.value;
    final glyph = _glyph(path);
    _writeWidgetIos(name, glyph);
    _writeAndroidGlyph(e.key, glyph);
    stdout.writeln('$name, glyph_${e.key}: ${glyph.width}×${glyph.height} ← $path');
  }
  final logo = _glyph(_widgetLogo);
  final logoWidth = (logo.width * _widgetLogoHeight / logo.height).round();
  final small = img.copyResize(
    logo,
    width: logoWidth,
    height: _widgetLogoHeight,
    interpolation: img.Interpolation.cubic,
  );
  File('$_androidRes/drawable-nodpi/widget_logo.png').writeAsBytesSync(img.encodePng(small));
  stdout.writeln('widget_logo: ${small.width}×${small.height} ← $_widgetLogo');
  _writeAndroidCyrillicStrings();
}

/// `values-uz/launch_strings.xml` → `values-b+uz+Cyrl/launch_strings.xml`:
/// faqat `<string>` va `<item>` matnlari o'giriladi (lotincha qisqartma va
/// brendlar — AI, SOS — `UzTranslit` qoidasi bo'yicha o'zgarmaydi); `\n` va
/// `\'` (Android qochirish belgilari) saqlanadi.
void _writeAndroidCyrillicStrings() {
  final source = File('$_androidRes/values-uz/launch_strings.xml').readAsStringSync();
  final text = RegExp(r'(<(string|item)\b[^>]*>)([^<]*)(</\2>)');
  final body = source.replaceAllMapped(text, (m) => '${m[1]}${_cyrillicResource(m[3]!)}${m[4]}');
  final out = body.replaceFirst(
    '<resources>',
    '<!-- O\'zbekcha (kirill): tool/launch_assets.dart values-uz dan yasaydi — qo\'lda tahrirlamang. -->\n<resources>',
  );
  final dir = Directory('$_androidRes/values-b+uz+Cyrl')..createSync(recursive: true);
  File('${dir.path}/launch_strings.xml').writeAsStringSync(out);
  stdout.writeln('values-b+uz+Cyrl/launch_strings.xml ← values-uz');
}

/// Android resurs matni (`AI\'ga savol`, `Shoshilinch\nyordam`) → kirill.
String _cyrillicResource(String raw) =>
    raw.split(r'\n').map((line) => UzTranslit.latToCyr(line.replaceAll(r"\'", "'")).replaceAll("'", r"\'")).join(r'\n');

/// Shaffof chetlarsiz, bir rangli (qora, faqat alfa) glif.
img.Image _glyph(String path) {
  final src = img.decodePng(File(path).readAsBytesSync());
  if (src == null) throw StateError('PNG emas: $path');
  final rgba = src.convert(numChannels: 4);
  final t = img.findTrim(rgba, mode: img.TrimMode.transparent);
  final cut = img.copyCrop(rgba, x: t[0], y: t[1], width: t[2], height: t[3]);
  for (final p in cut) {
    p
      ..r = 0
      ..g = 0
      ..b = 0;
  }
  return cut;
}

/// [glyph] ni [size] kvadratning o'rtasiga, eng uzun tomoni [fill] ulushda.
img.Image _square(img.Image glyph, int size, double fill) {
  final scale = size * fill / (glyph.width > glyph.height ? glyph.width : glyph.height);
  final w = (glyph.width * scale).round().clamp(1, size);
  final h = (glyph.height * scale).round().clamp(1, size);
  final resized = img.copyResize(glyph, width: w, height: h, interpolation: img.Interpolation.cubic);
  final canvas = img.Image(width: size, height: size, numChannels: 4);
  img.compositeImage(canvas, resized, dstX: (size - w) ~/ 2, dstY: (size - h) ~/ 2);
  return canvas;
}

void _writeIos(String key, img.Image glyph) {
  final name = 'qa_$key';
  final dir = Directory('$_iosAssets/$name.imageset')..createSync(recursive: true);
  for (final scale in const [2, 3]) {
    final png = img.encodePng(_square(glyph, _iosPoints * scale, _iosFill));
    File('${dir.path}/$name@${scale}x.png').writeAsBytesSync(png);
  }
  File('${dir.path}/Contents.json').writeAsStringSync('''
{
  "images" : [
    {
      "idiom" : "universal",
      "scale" : "1x"
    },
    {
      "filename" : "$name@2x.png",
      "idiom" : "universal",
      "scale" : "2x"
    },
    {
      "filename" : "$name@3x.png",
      "idiom" : "universal",
      "scale" : "3x"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "template-rendering-intent" : "template"
  }
}
''');
}

/// Vidjet belgisi (iOS kengaytmasi): kesilgan glif, nisbati o'zgarmaydi —
/// vidjetda aniq ramkaga `scaledToFit` bilan joylanadi.
void _writeWidgetIos(String name, img.Image glyph) {
  final dir = Directory('$_iosWidgetAssets/$name.imageset')..createSync(recursive: true);
  File('${dir.path}/$name.png').writeAsBytesSync(img.encodePng(glyph));
  File('${dir.path}/Contents.json').writeAsStringSync('''
{
  "images" : [
    {
      "filename" : "$name.png",
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "template-rendering-intent" : "template"
  }
}
''');
}

/// Android glif: kvadratga joylangan (tezkor menyu va vidjetlar uchun bitta).
void _writeAndroidGlyph(String key, img.Image glyph) {
  final side = glyph.width > glyph.height ? glyph.width : glyph.height;
  final square = _square(glyph, side, 1);
  Directory('$_androidRes/drawable-nodpi').createSync(recursive: true);
  File('$_androidRes/drawable-nodpi/glyph_$key.png').writeAsBytesSync(img.encodePng(square));
}

void _writeAndroid(String key, img.Image glyph) {
  final side = glyph.width > glyph.height ? glyph.width : glyph.height;
  _writeAndroidGlyph(key, glyph);

  Directory('$_androidRes/drawable-anydpi-v26').createSync(recursive: true);
  File('$_androidRes/drawable-anydpi-v26/qa_$key.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<!-- Tezkor menyu belgisi (Android 8+): oq fon, markazda brend ko'k glif.
     tool/launch_assets.dart yasaydi — qo'lda tahrirlamang. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/launch_qa_background" />
    <foreground>
        <inset android:inset="30%">
            <bitmap
                android:gravity="fill"
                android:src="@drawable/glyph_$key"
                android:tint="@color/launch_brand" />
        </inset>
    </foreground>
</adaptive-icon>
''');

  // Android 7.1 (API 25): oq doira, glif diametrning yarmi.
  final pad = side ~/ 2;
  Directory('$_androidRes/drawable').createSync(recursive: true);
  File('$_androidRes/drawable/qa_$key.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<!-- Tezkor menyu belgisi (Android 7.1): oq doira, markazda brend ko'k glif.
     tool/launch_assets.dart yasaydi — qo'lda tahrirlamang. -->
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item>
        <shape android:shape="oval">
            <solid android:color="@color/launch_qa_background" />
        </shape>
    </item>
    <item
        android:bottom="${pad}px"
        android:left="${pad}px"
        android:right="${pad}px"
        android:top="${pad}px">
        <bitmap
            android:gravity="fill"
            android:src="@drawable/glyph_$key"
            android:tint="@color/launch_brand" />
    </item>
</layer-list>
''');
}
