import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

const _uz = Locale('uz');
const _ru = Locale('ru');
const _en = Locale('en');
const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

void main() {
  setUp(clearServerTextCache);

  group('serverTextFor', () {
    test('Cyrillic catalog text is Latin in uz and en, new Latin in uz_Latn, as is in ru and uz_Cyrl', () {
      const t = 'Оила, никоҳ ва ажрашиш';
      expect(serverTextFor(_uz, t), 'Oila, nikoh va ajrashish');
      expect(serverTextFor(_en, t), 'Oila, nikoh va ajrashish');
      expect(serverTextFor(_latn, t), 'Oila, nikoh va ajraşiş');
      expect(serverTextFor(_ru, t), t);
      expect(serverTextFor(_cyrl, t), t);
    });

    test('Latin system text is Cyrillic in uz_Cyrl and new Latin in uz_Latn', () {
      const t = "Call-markaz murojaatingizni ko'rib chiqmoqda";
      expect(serverTextFor(_cyrl, t), 'Call-марказ мурожаатингизни кўриб чиқмоқда');
      expect(serverTextFor(_latn, t), 'Call-markaz murojaatingizni körib çiqmoqda');
      expect(serverTextFor(_uz, t), t);
      expect(serverTextFor(_ru, t), t);
      expect(serverTextFor(_en, t), t);
    });

    test('Russian text never becomes Latin', () {
      const t = 'Консультация юриста по семейным делам';
      for (final l in [_uz, _en, _latn, _cyrl, _ru]) {
        expect(serverTextFor(l, t), t, reason: '$l');
      }
      // O'zbekcha harfi bor kirill matn — o'zbekcha (ruscha so'z bo'lsa ham).
      expect(serverTextFor(_uz, 'Шошилинч ёрдам (SOS) — тез'), 'Shoshilinch yordam (SOS) — tez');
      // "а)" band belgisi ruscha deb olinmaydi.
      expect(serverTextFor(_uz, 'а) мол-мулк'), 'a) mol-mulk');
      // Ruscha so'z oxirlari: fe'l va sifat.
      for (final t in ['Сохранить изменения', 'Новый пароль', 'Отменить заказ']) {
        expect(serverTextFor(_uz, t), t, reason: t);
      }
      // O'zbekcha "-ами" (ёрдами) — ruscha emas.
      expect(serverTextFor(_uz, 'Адвокат ёрдами'), 'Advokat yordami');
    });

    test('English text is not turned into Cyrillic or the new alphabet', () {
      for (final t in ['Not Found', 'Field required', 'Internal Server Error', 'Input should be a valid string']) {
        expect(serverTextFor(_cyrl, t), t, reason: t);
        expect(serverTextFor(_latn, t), t, reason: t);
      }
      // O'zbekcha gapdagi inglizcha ot (backend xabarlari) — gap baribir o'giriladi.
      expect(serverTextFor(_cyrl, 'Bu raqam bilan foydalanuvchi mavjud'), 'Бу рақам билан фойдаланувчи мавжуд');
    });

    test('mixed scripts: a Cyrillic title keeps its Latin brand, a Latin template converts around a quote', () {
      const it = 'IT Park резиденти бўлиш';
      expect(serverTextFor(_cyrl, it), it);
      expect(serverTextFor(_uz, it), "IT Park rezidenti bo'lish");
      expect(serverTextFor(_latn, it), 'IT Park rezidenti böliş');
      expect(
        serverTextFor(_cyrl, "«Оилавий низолар» xizmati bo'yicha so'rov qabul qilindi"),
        '«Оилавий низолар» хизмати бўйича сўров қабул қилинди',
      );
    });

    test('brands, English words, links, e-mails, ids and numbers stay as they are', () {
      expect(serverTextFor(_cyrl, 'Shaxsiy kabinet Standard'), 'Шахсий кабинет Standard');
      expect(serverTextFor(_cyrl, 'Tezkor Himoya.AI Pro'), 'Tezkor Himoya.AI Pro');
      expect(serverTextFor(_cyrl, "Oyiga 1000 ta fair-use AI so'rovi"), 'Ойига 1000 та fair-use AI сўрови');
      expect(
        serverTextFor(_cyrl, 'Tezkor Himoya.uz platformasidan foydalanish shartlari'),
        'Tezkor Himoya.uz платформасидан фойдаланиш шартлари',
      );
      expect(serverTextFor(_latn, 'Tezkor Himoya.uz platformasi'), 'Tezkor Himoya.uz platformasi');
      expect(
        serverTextFor(_cyrl, 'Batafsil: https://tezkorhimoya.uz/help va support@tezkorhimoya.uz'),
        'Батафсил: https://tezkorhimoya.uz/help ва support@tezkorhimoya.uz',
      );
      expect(serverTextFor(_cyrl, 'Buyurtma MP-4821: 150 000 so‘m'), 'Буюртма MP-4821: 150 000 сўм');
      expect(serverTextFor(_cyrl, ''), '');
      expect(serverTextFor(_cyrl, null), '');
    });

    test('results are cached per text and script, the cache is bounded', () {
      final long = List.filled(200, "Ushbu shartnoma taraflarning huquq va majburiyatlarini belgilaydi.").join(' ');
      final a = serverTextFor(_cyrl, long);
      final b = serverTextFor(_cyrl, long);
      expect(identical(a, b), isTrue);
      expect(a.startsWith('Ушбу шартнома'), isTrue);
      // Boshqa yozuv — alohida yozuv.
      expect(serverTextFor(_latn, long).startsWith('Uşbu şartnoma'), isTrue);
      clearServerTextCache();
      for (var i = 0; i < 1500; i++) {
        serverTextFor(_cyrl, 'Hujjat $i');
      }
      expect(serverTextCacheLength, 1024);
      expect(serverTextFor(_cyrl, 'Hujjat 1499'), 'Ҳужжат 1499');
    });
  });

  group('locale helpers', () {
    test('serverTextIn follows the script of the localizations', () {
      expect(serverTextIn(lookupAppLocalizations(_cyrl), 'Mehnat nizolari'), 'Меҳнат низолари');
      expect(serverTextIn(lookupAppLocalizations(_latn), 'Mehnat nizolari'), 'Mehnat nizolari');
      expect(serverTextIn(lookupAppLocalizations(_uz), 'Меҳнат низолари'), 'Mehnat nizolari');
      expect(serverTextIn(lookupAppLocalizations(_ru), 'Меҳнат низолари'), 'Меҳнат низолари');
    });

    test('serverTextLang reads a tag, a plain `uz` takes the app script from Intl', () {
      expect(serverTextLang('uz_Cyrl', 'Meros'), 'Мерос');
      expect(serverTextLang('uz-Latn', "To'liq"), 'Töliq');
      expect(serverTextLang('uz', 'Мерос'), 'Meros');
      Intl.defaultLocale = 'uz_Cyrl';
      addTearDown(() => Intl.defaultLocale = null);
      expect(serverTextLang('uz', 'Meros'), 'Мерос');
      expect(serverTextLang('ru', 'Meros'), 'Meros');
    });

    test('localeOfName parses localization names', () {
      expect(localeOfName('uz_Cyrl'), _cyrl);
      expect(localeOfName('uz-latn'), _latn);
      expect(localeOfName('uz'), _uz);
      expect(localeOfName('ru'), _ru);
    });
  });

  group('serverI18nFor', () {
    const label = {
      'uz_latn': 'Sud bosqichi',
      'uz_cyrl': 'Суд босқичи (backend)',
      'ru': 'Судебная стадия',
      'en': 'Court',
    };

    test('the backend Cyrillic variant wins over the automatic one', () {
      expect(serverI18nFor(_cyrl, label, 'Sud'), 'Суд босқичи (backend)');
      expect(serverI18nFor(_uz, label, 'Sud'), 'Sud bosqichi');
      expect(serverI18nFor(_latn, label, 'Sud'), 'Sud bosqiçi');
      expect(serverI18nFor(_ru, label, 'Sud'), 'Судебная стадия');
      expect(serverI18nFor(_en, label, 'Sud'), 'Court');
    });

    test('without the variant the Latin one is converted, then the fallback', () {
      expect(serverI18nFor(_cyrl, const {'uz_latn': 'Sud bosqichi'}, ''), 'Суд босқичи');
      expect(serverI18nFor(_cyrl, const {'uz': 'Natija'}, ''), 'Натижа');
      expect(serverI18nFor(_cyrl, const {}, 'Qisman natija'), 'Қисман натижа');
      expect(serverI18nFor(_ru, const {'uz_latn': 'Sud'}, 'Sud'), 'Sud');
      expect(serverI18nFor(_cyrl, const {'UZ-CYRL': ' Суд '}, ''), 'Суд');
    });
  });

  group('errors', () {
    final cyrl = lookupAppLocalizations(_cyrl);
    final ru = lookupAppLocalizations(_ru);

    test('a server message follows the Uzbek script, ru/en keep the phrase table', () {
      final e = ApiError(400, message: 'Bu phone bilan user mavjud');
      expect(errorTextFor(cyrl, 'uz_Cyrl', e), startsWith('Бу '));
      expect(errorTextFor(lookupAppLocalizations(_uz), 'uz', e), 'Bu phone bilan user mavjud');
      expect(errorTextFor(ru, 'ru', e), 'Пользователь с этим номером уже существует.');
      expect(
        localizeServerText("Order boshqa yurist tomonidan olingan", 'uz_Latn'),
        'Order boşqa yurist tomonidan olingan',
      );
      expect(localizeServerText('Мерос', 'en'), 'Meros');
    });

    test('field errors and 404 keep their rules', () {
      final e = ApiError(422, fieldErrors: const {'phone': "Telefon raqam noto'g'ri"});
      Intl.defaultLocale = 'uz_Cyrl';
      addTearDown(() => Intl.defaultLocale = null);
      expect(fieldErrorsOf(e, 'uz'), {'phone': 'Телефон рақам нотўғри'});
      expect(errorTextFor(cyrl, 'uz_Cyrl', ApiError(404, message: 'Not Found')), cyrl.commonNotFound);
    });
  });
}
