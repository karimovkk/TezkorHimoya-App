import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyph.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/state_shape.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// `app_icons.dart` dagi `static const nom = IconData(0x…, fontFamily: '…')` lar:
/// nom → `shrift:kod` kaliti (IconData'ni o'zgaruvchidan yasab bo'lmaydi —
/// belgilar shrifti kichraytirilishi uchun doimiy bo'lishi shart).
Map<String, String> _declaredKeys() {
  final source = File('lib/core/theme/app_icons.dart').readAsStringSync();
  final re = RegExp(r"static const (\w+) = IconData\((0x[0-9a-fA-F]+), fontFamily: '(\w+)'\)");
  return {for (final m in re.allMatches(source)) m[1]!: '${m[3]}:${int.parse(m[2]!)}'};
}

/// Jadvaldagi belgilar kalitlari.
Set<String> _tableKeys() => {for (final (icon, _) in StateGlyphs.entries) '${icon.fontFamily}:${icon.codePoint}'};

Iterable<File> _libFiles() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.contains('/l10n/gen/'));

/// `src[open] == '('` dan boshlangan chaqiruv argumentlari (qavslar
/// muvozanati bo'yicha; satr ichidagi qavslar hisobga olinmaydi).
String? _argsOf(String src, int open) {
  var depth = 0;
  String? quote;
  for (var i = open; i < src.length; i++) {
    final c = src[i];
    if (quote != null) {
      if (c == '\\') {
        i++;
      } else if (c == quote) {
        quote = null;
      }
      continue;
    }
    if (c == '/' && src.startsWith('//', i)) {
      final end = src.indexOf('\n', i);
      if (end < 0) return null;
      i = end;
    } else if (c == "'" || c == '"') {
      quote = c;
    } else if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c)) {
      depth--;
      if (depth == 0) return src.substring(open + 1, i);
    }
  }
  return null;
}

/// Argumentlar ichidagi eng yuqori darajadagi `name:` ifodasi (ichma-ich
/// vidjetlarning o'z `icon:` lari emas).
String? _topLevelArg(String args, String name) {
  var depth = 0;
  String? quote;
  for (var i = 0; i < args.length; i++) {
    final c = args[i];
    if (quote != null) {
      if (c == '\\') {
        i++;
      } else if (c == quote) {
        quote = null;
      }
      continue;
    }
    if (c == '/' && args.startsWith('//', i)) {
      final end = args.indexOf('\n', i);
      if (end < 0) return null;
      i = end;
    } else if (c == "'" || c == '"') {
      quote = c;
    } else if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c)) {
      depth--;
    } else if (depth == 0 && args.startsWith('$name:', i) && (i == 0 || !RegExp(r'\w').hasMatch(args[i - 1]))) {
      final start = i + name.length + 1;
      var d = 0;
      for (var j = start; j < args.length; j++) {
        final e = args[j];
        if ('([{'.contains(e)) d++;
        if (')]}'.contains(e)) d--;
        if (d == 0 && e == ',') return args.substring(start, j);
      }
      return args.substring(start);
    }
  }
  return null;
}

void main() {
  final declared = _declaredKeys();
  final table = _tableKeys();

  test('every duo icon used anywhere in lib/ has its own state glyph', () {
    expect(declared.length, greaterThan(200), reason: 'the AppIcons parser must see the declarations');
    final used = <String>{};
    for (final f in _libFiles()) {
      for (final m in RegExp(r'AppIcons\.(duo[A-Z]\w*)').allMatches(f.readAsStringSync())) {
        if (m[1] != 'duoLayers') used.add(m[1]!);
      }
    }
    expect(used.length, greaterThan(40));
    final missing = [
      for (final name in used)
        if (!table.contains(declared[name])) name,
    ];
    expect(missing, isEmpty, reason: 'add these to StateGlyphs._pairs');
  });

  test('every icon passed to IconBadge / EmptyView (and their wrappers) in lib/ is in the table', () {
    final names = <String>{};
    // Belgini IconBadge ga uzatadigan vidjetlar ham (`icon:` argumenti badge'ga boradi).
    final call = RegExp(r'\b(IconBadge|EmptyView|WorkEmptyRefresh|DocWaitCard|AiOfferCard|OrderReasonDialog)\(');
    for (final f in _libFiles()) {
      final src = f.readAsStringSync();
      for (final m in call.allMatches(src)) {
        final args = _argsOf(src, m.end - 1);
        final icon = args == null ? null : _topLevelArg(args, 'icon');
        if (icon == null) continue;
        // Ko'p qatorli `icon: switch {...}` / shart ifodalari ham to'liq o'qiladi.
        for (final a in RegExp(r'AppIcons\.(\w+)').allMatches(icon)) {
          names.add(a[1]!);
        }
      }
    }
    expect(names, containsAll(['duoSearch', 'duoStar', 'duoLock', 'duoBell', 'cancel', 'duoDocument']));
    // `my_urgent_requests_screen` dagi ko'p qatorli `switch` ifodasi.
    expect(names, containsAll(['duoBolt', 'duoCheckCircle', 'duoEmpty']));
    final missing = [
      for (final name in names)
        if (!table.contains(declared[name])) name,
    ];
    expect(missing, isEmpty, reason: 'add these to StateGlyphs._pairs');
  });

  test('the call scanner reads multi-line icon expressions and skips nested action icons', () {
    const src = '''
      EmptyView(
        // Bo'sh holat: "✓" chaqnamaydi (apostrof izohda — satr emas).
        icon: switch (s) {
          A => AppIcons.duoBolt,
          _ => AppIcons.duoEmpty,
        },
        message: 'x (y)',
        action: AppButton(label: 'go', icon: AppIcons.add, onPressed: f),
      )''';
    final args = _argsOf(src, src.indexOf('('))!;
    final icon = _topLevelArg(args, 'icon')!;
    expect(icon, contains('AppIcons.duoBolt'));
    expect(icon, contains('AppIcons.duoEmpty'));
    expect(icon, isNot(contains('AppIcons.add')), reason: 'the action button icon is not the badge icon');
    expect(_topLevelArg(_argsOf('EmptyView(message: m, action: B(icon: AppIcons.add))', 9)!, 'icon'), isNull);
  });

  test('icons that share a code point map to one glyph (no conflicting rows)', () {
    final byKey = <String, Object>{};
    for (final (icon, glyph) in StateGlyphs.entries) {
      final key = '${icon.fontFamily}:${icon.codePoint}';
      final prev = byKey.putIfAbsent(key, () => glyph);
      expect(prev, glyph, reason: '$key has two different glyphs');
    }
  });

  test('motions follow the meaning of the icon', () {
    StateMotion motion(IconData i) => StateGlyphs.of(i).motion;
    expect(StateGlyphs.of(AppIcons.duoSearch).shape, StateShape.magnifier);
    expect(motion(AppIcons.duoSearch), StateMotion.search);
    expect(motion(AppIcons.duoStar), StateMotion.twinkle, reason: 'the user screenshot: reviews empty');
    expect(motion(AppIcons.duoLock), StateMotion.lock);
    expect(motion(AppIcons.duoLockKey), StateMotion.lock);
    expect(motion(AppIcons.duoBell), StateMotion.ring);
    expect(motion(AppIcons.duoChats), StateMotion.typing);
    expect(motion(AppIcons.duoSms), StateMotion.typing);
    expect(motion(AppIcons.duoHourglass), StateMotion.flip);
    expect(motion(AppIcons.duoBolt), StateMotion.zap);
    expect(motion(AppIcons.duoSupport), StateMotion.listen);
    expect(motion(AppIcons.duoShieldCheck), StateMotion.pop);
    expect(motion(AppIcons.duoWarning), StateMotion.shake);
    expect(motion(AppIcons.cancel), StateMotion.shake);
    expect(StateGlyphs.of(AppIcons.cancel).shape, StateShape.xCircle);
    expect(motion(AppIcons.duoOffline), StateMotion.offline);
    expect(motion(AppIcons.duoEmpty), StateMotion.float);
    // Jadvalda yo'q belgi — rasmi bo'lsa o'sha, bo'lmasa o'zi; standart harakat.
    expect(StateGlyphs.has(AppIcons.sort), isFalse);
    expect(StateGlyphs.of(AppIcons.sort).icon, AppIcons.sort);
    expect(motion(AppIcons.sort), StateMotion.float);
    // Harakatni almashtirish.
    expect(StateGlyphs.of(AppIcons.duoStar, motion: StateMotion.hop).motion, StateMotion.hop);
    expect(StateGlyphs.of(AppIcons.duoStar, motion: StateMotion.hop).asset, StateGlyphs.of(AppIcons.duoStar).asset);
  });

  testWidgets('declared ink boxes match the pictures; hopping glyphs with space under the feet declare one', (
    tester,
  ) async {
    for (final (icon, glyph) in StateGlyphs.entries) {
      final path = glyph.asset;
      if (path == null) continue;
      final declaresInk = glyph.ink != StateGlyph.full;
      if (!declaresInk && glyph.motion != StateMotion.hop) continue;
      final image = (await tester.runAsync(() async {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      }))!;
      final rgba = (await tester.runAsync(() => image.toByteData()))!;
      final w = image.width, h = image.height;
      var l = w, t = h, r = -1, b = -1;
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (rgba.getUint8((y * w + x) * 4 + 3) > 40) {
            if (x < l) l = x;
            if (x > r) r = x;
            if (y < t) t = y;
            if (y > b) b = y;
          }
        }
      }
      image.dispose();
      // Belgi qutisida (BoxFit.contain, o'rtada).
      final side = w > h ? w : h;
      final ox = (side - w) / 2, oy = (side - h) / 2;
      final ink = Rect.fromLTRB((l + ox) / side, (t + oy) / side, (r + 1 + ox) / side, (b + 1 + oy) / side);
      if (declaresInk) {
        for (final (got, want) in [
          (glyph.ink.left, ink.left),
          (glyph.ink.top, ink.top),
          (glyph.ink.right, ink.right),
          (glyph.ink.bottom, ink.bottom),
        ]) {
          expect(got, closeTo(want, 0.02), reason: '$path ink $ink');
        }
      } else {
        expect(ink.bottom, greaterThan(0.93), reason: '$path ($icon) hops with space under its feet — declare ink');
      }
    }
  });

  test('code-drawn glyphs: magnifier, ×/✓ discs, the clock (hands tick, the clock stays) and the key', () {
    expect(StateGlyphs.of(AppIcons.duoClock).shape, StateShape.clock);
    expect(StateGlyphs.of(AppIcons.duoClock).spin, 0, reason: 'a round clock is not rocked — its hands tick');
    expect(StateGlyphs.of(AppIcons.duoCheckCircle).shape, StateShape.checkCircle);
    expect(StateGlyphs.of(AppIcons.success).shape, StateShape.checkCircle);
    expect(StateGlyphs.of(AppIcons.duoKey).shape, StateShape.key);
    // Tarozi asosida turib yengil tebranadi (tepasidan osilgan mayatnik emas).
    final scales = StateGlyphs.of(AppIcons.duoScales);
    expect(scales.origin.dy, greaterThan(0.9));
    expect(scales.spin, lessThan(0.5));
  });

  test('every motion is used by at least one icon', () {
    final used = {for (final (_, g) in StateGlyphs.entries) g.motion};
    expect(used, containsAll(StateMotion.values));
  });

  testWidgets('every picture exists and has a transparent background (one flat colour)', (tester) async {
    expect(StateGlyphs.assets.length, greaterThan(40));
    for (final path in StateGlyphs.assets) {
      final image = (await tester.runAsync(() async {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      }))!;
      final rgba = (await tester.runAsync(() => image.toByteData()))!;
      final w = image.width, h = image.height;
      for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
        expect(rgba.getUint8((y * w + x) * 4 + 3), 0, reason: '$path ($x, $y) must be transparent');
      }
      image.dispose();
    }
  });
}
