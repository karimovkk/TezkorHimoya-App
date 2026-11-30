import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_presets.dart';
import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

void main() {
  test('canonical titles are exactly the Uzbek (current Latin) labels', () {
    final uz = lookupAppLocalizations(const Locale('uz'));
    for (final p in DocPreset.values) {
      expect(DocRequestPresets.canonical[p], DocRequestPresets.label(uz, p), reason: p.name);
    }
  });

  test('a preset sent in any of the 5 languages is shown in the viewer language', () {
    for (final from in AppLanguage.values) {
      final src = lookupAppLocalizations(from.locale);
      for (final p in DocPreset.values) {
        final sent = DocRequestPresets.label(src, p);
        expect(DocRequestPresets.match(sent), p, reason: '${from.code}: $sent');
        for (final to in AppLanguage.values) {
          final l = lookupAppLocalizations(to.locale);
          expect(DocRequestPresets.display(l, sent), DocRequestPresets.label(l, p));
        }
      }
    }
  });

  test('matching ignores case, spaces, apostrophe style and a trailing dot', () {
    expect(DocRequestPresets.match('  pasport   NUSXASI. '), DocPreset.passport);
    expect(DocRequestPresets.match('Копия паспорта'), DocPreset.passport);
    expect(DocRequestPresets.match('Court decision'), DocPreset.court);
  });

  test('custom titles stay verbatim (not transliterated)', () {
    final cyr = lookupAppLocalizations(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'));
    expect(DocRequestPresets.match('Nikoh guvohnomasi'), isNull);
    expect(DocRequestPresets.display(cyr, ' Nikoh guvohnomasi '), 'Nikoh guvohnomasi');
    expect(DocRequestPresets.display(cyr, 'Pasport nusxasi'), 'Паспорт нусхаси');
    expect(DocRequestPresets.match(''), isNull);
  });
}
