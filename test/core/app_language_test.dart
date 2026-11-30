import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/uz_script.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = Prefs(await SharedPreferences.getInstance());
  final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUpAll(initializeDateFormatting);

  group('AppLanguage', () {
    test('parses stored codes, old and odd forms', () {
      const cases = {
        'uz': AppLanguage.uz,
        'uz_Latn': AppLanguage.uzLatn,
        'uz_Cyrl': AppLanguage.uzCyrl,
        'uz-Cyrl': AppLanguage.uzCyrl,
        'UZ_CYRL': AppLanguage.uzCyrl,
        'uz-latn': AppLanguage.uzLatn,
        'uz_UZ': AppLanguage.uz,
        'ru': AppLanguage.ru,
        'ru_RU': AppLanguage.ru,
        'en': AppLanguage.en,
        'en-US': AppLanguage.en,
      };
      cases.forEach((code, lang) => expect(AppLanguage.tryParse(code), lang, reason: code));
      expect(AppLanguage.tryParse('de'), isNull);
      expect(AppLanguage.tryParse(''), isNull);
      expect(AppLanguage.tryParse(null), isNull);
      expect(AppLanguage.fromCode('xx'), AppLanguage.uz);
      expect(AppLanguage.fromCode(null), AppLanguage.uz);
    });

    test('locales, backend code and order', () {
      expect(AppLanguage.values.map((l) => l.code), ['uz', 'uz_Latn', 'uz_Cyrl', 'ru', 'en']);
      expect(AppLanguage.uzCyrl.locale, _cyrl);
      expect(AppLanguage.uzLatn.locale, _latn);
      expect(AppLanguage.uz.locale, const Locale('uz'));
      for (final l in AppLanguage.values) {
        expect(AppLanguage.fromLocale(l.locale), l);
        expect(AppLanguage.tryParse(l.code), l);
        expect(l.backendCode, l.isUzbek ? 'uz' : l.code);
      }
    });

    test('names, badges and hints', () async {
      final l = await AppLocalizations.delegate.load(const Locale('uz'));
      expect(AppLanguage.uz.badge(l), 'eski');
      expect(AppLanguage.uzLatn.badge(l), 'yangi');
      expect(AppLanguage.uzCyrl.badge(l), isNull);
      expect(AppLanguage.ru.badge(l), isNull);
      expect(AppLanguage.uzLatn.hint(l), 'Yangi lotin alifbosi: Ö, Ğ, Ş, Ç');
      expect(AppLanguage.en.hint(l), isNull);
      expect(AppLanguage.values.map((x) => x.nativeName(l)), ["O'zbekcha", 'Özbekça', 'Ўзбекча', 'Русский', 'English']);
    });
  });

  group('LocaleController', () {
    test('default is the current latin alphabet', () async {
      final c = await _container({});
      expect(c.read(localeProvider), const Locale('uz'));
      expect(c.read(appLanguageProvider), AppLanguage.uz);
      expect(c.read(langCodeProvider), 'uz');
    });

    test('stored values from older versions still work', () async {
      for (final code in ['uz', 'ru', 'en']) {
        final c = await _container({'flutter.locale': code});
        expect(c.read(localeProvider), Locale(code));
      }
      final odd = await _container({'flutter.locale': 'uz-Cyrl'});
      expect(odd.read(localeProvider), _cyrl);
      final unknown = await _container({'flutter.locale': 'fr'});
      expect(unknown.read(localeProvider), const Locale('uz'));
    });

    test('script variants keep backend language uz', () async {
      final c = await _container({'flutter.locale': 'uz_Cyrl'});
      expect(c.read(localeProvider), _cyrl);
      expect(c.read(langCodeProvider), 'uz');
      await c.read(localeProvider.notifier).set('uz_Latn');
      expect(c.read(localeProvider), _latn);
      expect(c.read(langCodeProvider), 'uz');
      expect(c.read(prefsProvider).locale, 'uz_Latn');
      await c.read(localeProvider.notifier).set('ru');
      expect(c.read(langCodeProvider), 'ru');
      await c.read(localeProvider.notifier).set('klingon');
      expect(c.read(localeProvider), const Locale('ru'));
      expect(c.read(prefsProvider).locale, 'ru');
    });
  });

  group('framework localizations', () {
    for (final locale in [_cyrl, _latn]) {
      testWidgets('$locale loads app, Material and Cupertino delegates', (tester) async {
        late BuildContext ctx;
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) {
                ctx = context;
                return const Scaffold(body: TextField());
              },
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(Localizations.localeOf(ctx), locale);
        // Backendga yuboriladigan til — `uz`.
        expect(Localizations.localeOf(ctx).languageCode, 'uz');
        expect(AppLocalizations.of(ctx).localeName, locale.toString());
        // Material/Cupertino — o'zbekcha (lotin) matnlariga qaytadi, xatosiz.
        final uzMaterial = await GlobalMaterialLocalizations.delegate.load(const Locale('uz'));
        expect(MaterialLocalizations.of(ctx).cancelButtonLabel, uzMaterial.cancelButtonLabel);
        expect(CupertinoLocalizations.of(ctx).copyButtonLabel, isNotEmpty);
        expect(MaterialLocalizations.of(ctx).formatMediumDate(DateTime(2026, 11, 13)), isNotEmpty);
      });
    }
  });

  group('date_format', () {
    final d = DateTime(2026, 11, 13, 12); // juma
    test('long dates follow the UI script', () {
      expect(formatLongDate(d, 'uz'), '13 noyabr 2026');
      expect(formatLongDate(d, 'uz_Cyrl'), '13 ноябрь 2026');
      expect(formatLongDate(d, 'uz_Latn'), '13 noyabr 2026');
      expect(formatLongDate(d, 'ru'), '13 ноября 2026');
      expect(formatLongDate(d, 'en'), '13 November 2026');
      expect(formatLongDate(null, 'uz'), '');
    });

    test('patterns with month and weekday names', () {
      expect(formatDatePattern(d, 'd MMMM', 'uz_Cyrl'), '13 ноябрь');
      expect(formatDatePattern(DateTime(2026, 9, 2), 'd MMMM', 'uz_Cyrl'), '2 сентябрь');
      expect(formatDatePattern(d, 'EEEE', 'uz_Cyrl'), 'жума');
      final thu = DateTime(2026, 11, 12);
      expect(formatDatePattern(thu, 'EEEE', 'uz'), 'payshanba');
      expect(formatDatePattern(thu, 'EEEE', 'uz_Cyrl'), 'пайшанба');
      expect(formatDatePattern(thu, 'EEEE', 'uz_Latn'), 'payşanba');
      expect(formatDatePattern(DateTime(2026, 11, 11), 'EEEE', 'uz_Latn'), 'çorşanba');
    });

    test('dateLocale adds the script of the UI language', () {
      expect(dateLocale('uz', 'uz_Cyrl'), 'uz_Cyrl');
      expect(dateLocale('uz', 'uz_Latn'), 'uz_Latn');
      expect(dateLocale('uz', 'uz'), 'uz');
      expect(dateLocale('ru', 'uz_Cyrl'), 'ru');
    });
  });

  group('script hint (Intl.defaultLocale, set by app.dart)', () {
    tearDown(() => Intl.defaultLocale = null);
    final d = DateTime(2026, 11, 13, 12);

    test('plain uz follows the UI script', () {
      expect(formatLongDate(d, 'uz'), '13 noyabr 2026');
      Intl.defaultLocale = 'uz_Cyrl';
      expect(uzScriptTag('uz'), 'cyrl');
      expect(formatLongDate(d, 'uz'), '13 ноябрь 2026');
      expect(formatDate(d), '13.11.2026');
      expect(formatTime(d), '12:00');
      Intl.defaultLocale = 'uz_Latn';
      expect(inUzScript('Chorshanba', 'uz'), 'Çorşanba');
    });

    test('other languages and explicit tags are not affected', () {
      Intl.defaultLocale = 'uz_Cyrl';
      expect(formatLongDate(d, 'en'), '13 November 2026');
      expect(uzScriptTag('uz_Latn'), 'latn');
      expect(uzScriptTag('ru'), isNull);
      Intl.defaultLocale = null;
      expect(uzScriptTag('uz'), isNull);
      expect(inUzScript('Chorshanba', 'uz_Cyrl'), 'Чоршанба');
    });
  });
}
