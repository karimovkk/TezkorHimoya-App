// Tarjimalarni yig'ish va generatsiya.
//
// Har bo'lim o'z matnlarini alohida faylda saqlaydi:
//   lib/core/l10n/parts/<bo'lim>/{uz,ru,en}.arb
// Bu skript ularni lib/core/l10n/app_{uz,ru,en}.arb ga birlashtiradi, o'zbek
// yozuvi variantlarini yasaydi va `flutter gen-l10n` ni ishga tushiradi.
//
//   dart run tool/l10n.dart            # birlashtirish + generatsiya
//   dart run tool/l10n.dart --no-gen   # faqat birlashtirish
//
// O'zbek yozuvlari (2026-11-18, foydalanuvchi qarori): `uz` — amaldagi lotin
// (standart, shablon); `app_uz_Cyrl.arb` (kirill) va `app_uz_Latn.arb` (yangi
// lotin alifbosi) uz matnlaridan `UzTranslit` bilan avtomatik yasaladi — ularni
// qo'lda tahrirlamang. Avtomatik natija yoqmasa, bo'limda ixtiyoriy
// `parts/<bo'lim>/uz_Cyrl.arb` yoki `uz_Latn.arb` yozing — undagi kalit
// avtomatik natijadan ustun turadi (masalan, til nomlari o'z yozuvida qoladi).
//
// Qoidalar:
// - Kalit bo'lim nomi bilan boshlanadi (camelCase): `lawyers` bo'limida
//   `lawyersTitle`, `seller_work` bo'limida `sellerWorkTitle`.
// - Har kalit uchala tilda bo'lishi shart. `@kalit` metama'lumoti (placeholder)
//   faqat uz.arb da (u shablon).
// - uz_Cyrl.arb / uz_Latn.arb faqat shu bo'limning uz.arb dagi kalitlarini
//   o'z ichiga oladi, placeholder va ICU tuzilmasi uz dagidek bo'ladi.
// - Xato bo'lgan bo'lim o'tkazib yuboriladi va xabar chiqariladi, boshqalari
//   yig'ilaveradi. Skript bir vaqtda faqat bitta nusxada ishlaydi (qulf).
import 'dart:convert';
import 'dart:io';

import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

const _locales = ['uz', 'ru', 'en'];

/// O'zbek yozuvi variantlari: lokal → uz matnidan yasovchi funksiya.
final _scripts = <String, String Function(String)>{'uz_Cyrl': UzTranslit.latToCyr, 'uz_Latn': UzTranslit.latToNew};

const _partsDir = 'lib/core/l10n/parts';
const _outDir = 'lib/core/l10n';
const _lockPath = '.dart_tool/l10n.lock';

Future<void> main(List<String> args) async {
  final lock = await _acquireLock();
  var failed = false;
  try {
    failed = !_merge();
    if (!args.contains('--no-gen')) {
      final r = await Process.run('flutter', ['gen-l10n'], runInShell: true);
      stdout.write(r.stdout);
      stderr.write(r.stderr);
      if (r.exitCode != 0) failed = true;
    }
  } finally {
    try {
      lock.deleteSync();
    } catch (_) {}
  }
  if (failed) exitCode = 1;
}

Future<File> _acquireLock() async {
  final f = File(_lockPath);
  f.parent.createSync(recursive: true);
  final deadline = DateTime.now().add(const Duration(minutes: 3));
  while (true) {
    try {
      f.createSync(exclusive: true);
      f.writeAsStringSync('$pid');
      return f;
    } on FileSystemException {
      try {
        if (DateTime.now().difference(f.lastModifiedSync()) > const Duration(minutes: 2)) {
          f.deleteSync();
          continue;
        }
      } catch (_) {}
      if (DateTime.now().isAfter(deadline)) {
        stderr.writeln('l10n: qulf vaqti tugadi ($_lockPath)');
        exit(2);
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }
}

String _prefixOf(String part) {
  final words = part.split('_').where((w) => w.isNotEmpty).toList();
  return words.first + words.skip(1).map((w) => w[0].toUpperCase() + w.substring(1)).join();
}

/// ICU tuzilmasi (matnsiz): placeholderlar, plural/select va tanlovchilar.
/// Variant matni shablon bilan bir xil tuzilmada bo'lishi shart.
String icuSkeleton(String message) => UzTranslit.mapMessage(message, (_) => '');

Map<String, dynamic>? _readArb(File f, List<String> errors) {
  try {
    final v = jsonDecode(f.readAsStringSync());
    if (v is! Map) throw const FormatException('obyekt emas');
    return v.cast<String, dynamic>();
  } catch (e) {
    errors.add('${f.uri.pathSegments.last} JSON xato: $e');
    return null;
  }
}

bool _merge() {
  final dir = Directory(_partsDir);
  if (!dir.existsSync()) {
    stderr.writeln('l10n: $_partsDir topilmadi');
    return false;
  }
  final parts = dir.listSync().whereType<Directory>().toList()..sort((a, b) => a.path.compareTo(b.path));
  final merged = {
    for (final l in _locales) l: <String, dynamic>{'@@locale': l},
  };
  final overrides = {for (final s in _scripts.keys) s: <String, String>{}};
  final owners = <String, String>{};
  var ok = true;

  for (final p in parts) {
    final name = p.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final prefix = _prefixOf(name);
    final maps = <String, Map<String, dynamic>>{};
    final errors = <String>[];
    for (final l in _locales) {
      final f = File('${p.path}/$l.arb');
      if (!f.existsSync()) {
        errors.add('$l.arb yo\'q');
        continue;
      }
      final m = _readArb(f, errors);
      if (m != null) maps[l] = m;
    }
    final uz = maps['uz'];
    final scriptMaps = <String, Map<String, String>>{};
    if (uz != null) {
      for (final l in _locales) {
        final m = maps[l];
        if (m == null) continue;
        for (final k in m.keys) {
          if (k.startsWith('@@')) continue;
          final base = k.startsWith('@') ? k.substring(1) : k;
          if (!base.startsWith(prefix)) errors.add('$l.arb: "$base" "$prefix" bilan boshlanmaydi');
          if (!uz.containsKey(base)) errors.add('$l.arb: "$base" uz.arb da yo\'q');
          if (!k.startsWith('@') && m[k] is! String) errors.add('$l.arb: "$k" matn emas');
        }
      }
      for (final k in uz.keys.where((k) => !k.startsWith('@'))) {
        for (final l in const ['ru', 'en']) {
          if (maps[l] != null && !maps[l]!.containsKey(k)) errors.add('$l.arb: "$k" yo\'q');
        }
        if (owners.containsKey(k)) errors.add('"$k" "${owners[k]}" bo\'limida ham bor');
      }
      // Ixtiyoriy qo'lda yozilgan yozuv variantlari (avtomatikdan ustun).
      for (final s in _scripts.keys) {
        final f = File('${p.path}/$s.arb');
        if (!f.existsSync()) continue;
        final m = _readArb(f, errors);
        if (m == null) continue;
        final values = <String, String>{};
        for (final e in m.entries) {
          if (e.key.startsWith('@@')) continue;
          if (e.key.startsWith('@')) {
            errors.add('$s.arb: "${e.key}" — metama\'lumot faqat uz.arb da');
            continue;
          }
          final v = e.value;
          final template = uz[e.key];
          if (template is! String) {
            errors.add('$s.arb: "${e.key}" uz.arb da yo\'q');
          } else if (v is! String) {
            errors.add('$s.arb: "${e.key}" matn emas');
          } else if (icuSkeleton(v) != icuSkeleton(template)) {
            errors.add('$s.arb: "${e.key}" placeholder/ICU tuzilmasi uz.arb dagidan farq qiladi');
          } else {
            values[e.key] = v;
          }
        }
        scriptMaps[s] = values;
      }
    }
    if (errors.isNotEmpty || uz == null) {
      ok = false;
      stderr.writeln('l10n: [$name] o\'tkazib yuborildi:');
      for (final e in errors) {
        stderr.writeln('  - $e');
      }
      continue;
    }
    for (final k in uz.keys.where((k) => !k.startsWith('@'))) {
      owners[k] = name;
    }
    for (final l in _locales) {
      for (final e in maps[l]!.entries) {
        if (e.key.startsWith('@@')) continue;
        if (l != 'uz' && e.key.startsWith('@')) continue;
        merged[l]![e.key] = e.value;
      }
    }
    for (final e in scriptMaps.entries) {
      overrides[e.key]!.addAll(e.value);
    }
  }

  // O'zbek yozuvi variantlari: uz shablonidan (qo'lda yozilgani ustun).
  final variants = <String, Map<String, dynamic>>{};
  for (final s in _scripts.entries) {
    final out = <String, dynamic>{'@@locale': s.key};
    for (final e in merged['uz']!.entries) {
      if (e.key.startsWith('@')) continue;
      final source = e.value as String;
      final value = overrides[s.key]![e.key] ?? s.value(source);
      if (icuSkeleton(value) != icuSkeleton(source)) {
        ok = false;
        stderr.writeln('l10n: ${s.key} "${e.key}" — tuzilma buzildi, uz matni qoldirildi');
        out[e.key] = source;
        continue;
      }
      out[e.key] = value;
    }
    variants[s.key] = out;
  }

  const enc = JsonEncoder.withIndent('  ');
  void write(String locale, Map<String, dynamic> data) {
    final out = File('$_outDir/app_$locale.arb');
    final text = '${enc.convert(data)}\n';
    if (!out.existsSync() || out.readAsStringSync() != text) out.writeAsStringSync(text);
  }

  for (final l in _locales) {
    write(l, merged[l]!);
  }
  variants.forEach(write);
  final manual = overrides.values.fold<int>(0, (n, m) => n + m.length);
  stdout.writeln(
    'l10n: ${owners.length} ta kalit, ${parts.length} ta bo\'lim; '
    'yozuvlar: ${_scripts.keys.join(', ')} (qo\'lda: $manual)',
  );
  return ok;
}
