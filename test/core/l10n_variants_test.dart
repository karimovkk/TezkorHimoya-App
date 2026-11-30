import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// O'zbek yozuvi variantlari (`app_uz_Cyrl.arb`, `app_uz_Latn.arb`) —
/// `tool/l10n.dart` uz shablonidan yasaydi. Bu test ular to'liq, tuzilmasi
/// shablondagidek va yangiligini (generatsiya qilinganini) tekshiradi.
Map<String, dynamic> _arb(String name) =>
    (jsonDecode(File('lib/core/l10n/$name').readAsStringSync()) as Map).cast<String, dynamic>();

/// Matnsiz ICU tuzilmasi: placeholderlar, plural/select, tanlovchilar.
String _skeleton(String message) => UzTranslit.mapMessage(message, (_) => '');

final _placeholder = RegExp(r'\{\s*([A-Za-z_]\w*)\s*[,}]');
Set<String> _placeholders(String message) => {for (final m in _placeholder.allMatches(message)) m[1]!};

/// `parts/<bo'lim>/<script>.arb` dagi qo'lda yozilgan matnlar.
Map<String, String> _overrides(String script) {
  final out = <String, String>{};
  for (final dir in Directory('lib/core/l10n/parts').listSync().whereType<Directory>()) {
    final f = File('${dir.path}/$script.arb');
    if (!f.existsSync()) continue;
    final m = (jsonDecode(f.readAsStringSync()) as Map).cast<String, dynamic>();
    for (final e in m.entries) {
      if (!e.key.startsWith('@')) out[e.key] = e.value as String;
    }
  }
  return out;
}

void main() {
  final uz = _arb('app_uz.arb');
  final keys = uz.keys.where((k) => !k.startsWith('@')).toList();
  final scripts = {'uz_Cyrl': UzTranslit.latToCyr, 'uz_Latn': UzTranslit.latToNew};

  for (final script in scripts.entries) {
    group(script.key, () {
      final variant = _arb('app_${script.key}.arb');

      test('has every uz key with identical placeholders and ICU structure', () {
        expect(variant['@@locale'], script.key);
        final variantKeys = variant.keys.where((k) => !k.startsWith('@')).toSet();
        expect(variantKeys.difference(keys.toSet()), isEmpty, reason: 'ortiqcha kalitlar');
        expect(keys.toSet().difference(variantKeys), isEmpty, reason: "yo'q kalitlar");
        for (final k in keys) {
          final source = uz[k] as String;
          final value = variant[k];
          expect(value, isA<String>(), reason: k);
          expect(_placeholders(value as String), _placeholders(source), reason: k);
          expect(_skeleton(value), _skeleton(source), reason: k);
        }
        // Metama'lumot faqat shablonda.
        expect(variant.keys.where((k) => k.startsWith('@') && k != '@@locale'), isEmpty);
      });

      test('is up to date with the uz parts (run `dart run tool/l10n.dart`)', () {
        final manual = _overrides(script.key);
        final stale = [
          for (final k in keys)
            if (variant[k] != (manual[k] ?? script.value(uz[k] as String))) k,
        ];
        expect(stale.take(10), isEmpty, reason: '${stale.length} ta eskirgan kalit');
      });
    });
  }

  test('language names stay in their own script in every variant', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l = await AppLocalizations.delegate.load(locale);
      expect(l.langNameUz, "O'zbekcha", reason: '$locale');
      expect(l.langNameUzLatn, 'Özbekça', reason: '$locale');
      expect(l.langNameUzCyrl, 'Ўзбекча', reason: '$locale');
      expect(l.langNameRu, 'Русский', reason: '$locale');
      expect(l.langNameEn, 'English', reason: '$locale');
    }
  });

  test('generated localizations cover both scripts', () async {
    expect(
      AppLocalizations.supportedLocales,
      contains(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl')),
    );
    expect(
      AppLocalizations.supportedLocales,
      contains(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn')),
    );
    final cyr = await AppLocalizations.delegate.load(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'));
    final lat = await AppLocalizations.delegate.load(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'));
    final old = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(cyr.localeName, 'uz_Cyrl');
    expect(lat.localeName, 'uz_Latn');
    expect(old.commonCancel, 'Bekor qilish');
    expect(cyr.commonCancel, 'Бекор қилиш');
    expect(lat.commonCancel, 'Bekor qiliş');
    expect(cyr.langBadgeOld, 'эски');
    expect(cyr.langBadgeNew, 'янги');
    expect(cyr.securityLockWarnSignOut(1), 'Охирги уриниш: хато бўлса, ҳисобдан чиқасиз');
    expect(cyr.securityAutoLockMinutes(5), '5 дақиқадан кейин');
    expect(lat.langHintUzLatn('Ö, Ğ, Ş, Ç'), 'Yangi lotin alifbosi: Ö, Ğ, Ş, Ç');
    expect(cyr.commonAppName, 'Tezkor Himoya');
  });
}
