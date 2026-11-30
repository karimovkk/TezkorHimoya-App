import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

void _check(Map<String, String> cases, String Function(String) f) =>
    cases.forEach((input, expected) => expect(f(input), expected, reason: input));

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

void main() {
  group('cyrToLat', () {
    test('backend category titles', () {
      const cases = {
        'Уй-жой ва кўчмас мулк': "Uy-joy va ko'chmas mulk",
        'Шошилинч ёрдам (SOS)': 'Shoshilinch yordam (SOS)',
        'Юридик маслаҳат': 'Yuridik maslahat',
        'Ер участкалари': 'Yer uchastkalari',
        'Уй бузилиши ва компенсация': 'Uy buzilishi va kompensatsiya',
        'Банк, кредит ва суғурта': "Bank, kredit va sug'urta",
        'МИБ ва мажбурий ижро': 'MIB va majburiy ijro',
        'Автомобиль ва авария': 'Avtomobil va avariya',
        'Харидор ва истеъмолчи ҳуқуқлари': "Xaridor va iste'molchi huquqlari",
        'Паспорт, прописка ва миграция': 'Pasport, propiska va migratsiya',
        'Таълим ва талабалар': "Ta'lim va talabalar",
        'Шаън, туҳмат ва шахсий маълумотлар': "Sha'n, tuhmat va shaxsiy ma'lumotlar",
        'Ҳужжат тайёрлаш ва апостиль': 'Hujjat tayyorlash va apostil',
        'Лицензия, рухсатнома ва текширувлар': 'Litsenziya, ruxsatnoma va tekshiruvlar',
        'IT, стартап ва онлайн бизнес': 'IT, startap va onlayn biznes',
        'Ходимлар ва кадрлар (иш берувчи учун)': 'Xodimlar va kadrlar (ish beruvchi uchun)',
      };
      cases.forEach((cyr, lat) => expect(UzTranslit.cyrToLat(cyr), lat, reason: cyr));
    });

    test('capitals, s+h and latin passthrough', () {
      expect(UzTranslit.cyrToLat('ШАХС'), 'SHAXS');
      expect(UzTranslit.cyrToLat('Шахс'), 'Shaxs');
      expect(UzTranslit.cyrToLat('Ўзбекистон'), "O'zbekiston");
      expect(UzTranslit.cyrToLat('Исҳоқ'), "Is'hoq");
      expect(UzTranslit.cyrToLat('поезд'), 'poyezd');
      expect(UzTranslit.cyrToLat('Tezkor Himoya'), 'Tezkor Himoya');
    });
  });

  group('latToCyr', () {
    test('letters, digraphs and apostrophe forms', () {
      _check({
        'bola': 'бола',
        'qiz': 'қиз',
        'xat': 'хат',
        'hujjat': 'ҳужжат',
        'jarima': 'жарима',
        'vaqt': 'вақт',
        'shahar': 'шаҳар',
        'choy': 'чой',
        'bosh': 'бош',
        'kuch': 'куч',
        'tong': 'тонг',
        "o'zbek": 'ўзбек',
        "g'alaba": 'ғалаба',
        "tog'": 'тоғ',
        'oʻzbek': 'ўзбек',
        'gʻalaba': 'ғалаба',
        'o‘zbek': 'ўзбек',
        'o’zbek': 'ўзбек',
        'oʼzbek': 'ўзбек',
        'o`zbek': 'ўзбек',
        "qo'ng'iroq": 'қўнғироқ',
        "to'liq": 'тўлиқ',
        "bo'lim": 'бўлим',
        "so'z": 'сўз',
        "noto'g'ri": 'нотўғри',
        "Is'hoq": 'Исҳоқ',
        "mas'ul": 'масъул',
        "ma'lumot": 'маълумот',
        "ta'lim": 'таълим',
        "san'at": 'санъат',
        "sun'iy": 'сунъий',
        "she'r": 'шеър',
        "mo''jiza": 'мўъжиза',
        "Ya'ni": 'Яъни',
        "da'vo": 'даъво',
        "Iste'molchi": 'Истеъмолчи',
      }, UzTranslit.latToCyr);
    });

    test('e/э, ye/yo/yu/ya and y', () {
      _check({
        'eshik': 'эшик',
        'Ekran': 'Экран',
        'Elektron': 'Электрон',
        "e'lon": 'эълон',
        "E'lon": 'Эълон',
        'ega': 'эга',
        'Eksport': 'Экспорт',
        'aeroport': 'аэропорт',
        'poeziya': 'поэзия',
        'kelajak': 'келажак',
        'telefon': 'телефон',
        'Yer': 'Ер',
        'yetarli': 'етарли',
        'poyezd': 'поезд',
        'kliyent': 'клиент',
        'obyekt': 'объект',
        'Subyekt': 'Субъект',
        'yordam': 'ёрдам',
        'Yoki': 'Ёки',
        'dunyo': 'дунё',
        'Qashqadaryo': 'Қашқадарё',
        'yurist': 'юрист',
        'Byuro': 'Бюро',
        'Menyu': 'Меню',
        'yaxshi': 'яхши',
        'kelyapti': 'келяпти',
        'Familiya': 'Фамилия',
        "yo'l": 'йўл',
        "Yo'q": 'Йўқ',
        "yo'nalish": 'йўналиш',
        'kiyim': 'кийим',
        'qiyin': 'қийин',
        'shaxsiy': 'шахсий',
        'Navoiy': 'Навоий',
        'tayyor': 'тайёр',
        'uy': 'уй',
        'yil': 'йил',
      }, UzTranslit.latToCyr);
    });

    test('ts, -tsiya and other loanword patterns', () {
      _check({
        'ketsa': 'кетса',
        'etsa': 'этса',
        'aytsin': 'айтсин',
        'Sifatsiz': 'Сифатсиз',
        'Muvaffaqiyatsiz': 'Муваффақиятсиз',
        'harakatsizligi': 'ҳаракатсизлиги',
        'kompensatsiya': 'компенсация',
        'Apellyatsiya': 'Апелляция',
        'Identifikatsiya': 'Идентификация',
        'migratsiyaga': 'миграцияга',
        'Politsiya': 'Полиция',
        'Litsenziya': 'Лицензия',
        'protsent': 'процент',
        'tsirk': 'цирк',
        'shprits': 'шприц',
        'patsiyent': 'пациент',
        'Aksiya': 'Акция',
        'opsiyalar': 'опциялар',
        'instansiya': 'инстанция',
        'tavsiya': 'тавсия',
        'Versiya': 'Версия',
        'sessiya': 'сессия',
        'missiya': 'миссия',
        'pensiya': 'пенсия',
        'pensiyaga': 'пенсияга',
        'Konsultatsiya': 'Консультация',
        'videokonsultatsiya': 'видеоконсультация',
        'Filtr': 'Фильтр',
        'filtrlar': 'фильтрлар',
        'kompyuter': 'компьютер',
        'proporsional': 'пропорционал',
      }, UzTranslit.latToCyr);
    });

    test('soft sign words and months', () {
      _check({
        'parol': 'пароль',
        'Parol': 'Пароль',
        'Parolni': 'Паролни',
        'profil': 'профиль',
        'Profilingiz': 'Профилингиз',
        'avtomobil': 'автомобиль',
        'kalendar': 'календарь',
        'online': 'онлайн',
        'yanvar': 'январь',
        'fevral': 'февраль',
        'mart': 'март',
        'aprel': 'апрель',
        'may': 'май',
        'iyun': 'июнь',
        'iyul': 'июль',
        'avgust': 'август',
        'sentabr': 'сентябрь',
        'oktabr': 'октябрь',
        'noyabr': 'ноябрь',
        'dekabr': 'декабрь',
        'sentabrdan': 'сентябрдан',
        'oktabrda': 'октябрда',
        'yakshanba': 'якшанба',
        'chorshanba': 'чоршанба',
        '13 noyabr 2026': '13 ноябрь 2026',
      }, UzTranslit.latToCyr);
    });

    test('case is kept', () {
      _check({
        'SHAXS': 'ШАХС',
        'Shaxs': 'Шахс',
        'SHOSHILINCH': 'ШОШИЛИНЧ',
        "O'ZBEKISTON": 'ЎЗБЕКИСТОН',
        "O'zbekiston": 'Ўзбекистон',
        "G'alaba": 'Ғалаба',
        'Chat': 'Чат',
        'CHAT': 'ЧАТ',
        'YO\'L': 'ЙЎЛ',
        'OBYEKT': 'ОБЪЕКТ',
        'DIQQAT': 'ДИҚҚАТ',
        'Tez-tez': 'Тез-тез',
      }, UzTranslit.latToCyr);
    });

    test('acronyms: latin ones stay, uzbek ones transliterate', () {
      _check({
        'AI': 'AI',
        'SOS': 'SOS',
        'ID': 'ID',
        'SMS': 'SMS',
        'PDF': 'PDF',
        'IT': 'IT',
        'OTP': 'OTP',
        'QR': 'QR',
        'PIN': 'PIN',
        'UZS': 'UZS',
        'URL': 'URL',
        'CVV': 'CVV',
        '2FA': '2FA',
        'MP4': 'MP4',
        'MM/YY': 'MM/YY',
        'YTH': 'ЙТҲ',
        'MIB': 'МИБ',
        'IIB': 'ИИБ',
        'IIV': 'ИИВ',
        'FHDY': 'ФҲДЁ',
        'JShShIR': 'ЖШШИР',
        'MChJ': 'МЧЖ',
        'YaTT': 'ЯТТ',
        'QQS': 'ҚҚС',
        'MB': 'МБ',
        'F.I.Sh.': 'Ф.И.Ш.',
        'XXI asr': 'XXI аср',
        'II guruh': 'II гуруҳ',
      }, UzTranslit.latToCyr);
    });

    test('brands, links and placeholders are never transliterated', () {
      _check({
        'Tezkor Himoya': 'Tezkor Himoya',
        'Tezkor Himoyaga': "Tezkor Himoya'га",
        'Tezkor Himoyadan xabar': "Tezkor Himoya'дан хабар",
        'tezkor yordam': 'тезкор ёрдам',
        'himoya qilish': 'ҳимоя қилиш',
        'Chrome': 'Chrome',
        "Chrome'ni": "Chrome'ни",
        'Telegram': 'Telegram',
        'Telegramga': "Telegram'га",
        'Telegramning': "Telegram'нинг",
        'Google': 'Google',
        'Apple': 'Apple',
        'LiveKit': 'LiveKit',
        'iOS': 'iOS',
        'MyID': 'MyID',
        'WhatsApp': 'WhatsApp',
        "AI'ga": "AI'га",
        'Email': 'Email',
        'Wi-Fi': 'Wi-Fi',
        'https://tezkorhimoya.uz/oferta?lang=uz': 'https://tezkorhimoya.uz/oferta?lang=uz',
        'tezkorhimoya.uz saytida': 'tezkorhimoya.uz сайтида',
        'ism@mail.uz': 'ism@mail.uz',
        '@tezkorhimoya_bot': '@tezkorhimoya_bot',
        '{name}': '{name}',
        'Salom, {name}!': 'Салом, {name}!',
        '{count} ta xizmat': '{count} та хизмат',
        '+998 78 777 00 00': '+998 78 777 00 00',
        '5 000 kishi': '5 000 киши',
        '1-chorak': '1-чорак',
        'Free, Lite va Pro': 'Free, Lite ва Pro',
      }, UzTranslit.latToCyr);
    });

    test('regions', () {
      _check({
        'Toshkent shahri': 'Тошкент шаҳри',
        'Andijon': 'Андижон',
        'Buxoro': 'Бухоро',
        "Farg'ona": 'Фарғона',
        'Jizzax': 'Жиззах',
        'Namangan': 'Наманган',
        'Navoiy': 'Навоий',
        'Qashqadaryo': 'Қашқадарё',
        "Qoraqalpog'iston Respublikasi": 'Қорақалпоғистон Республикаси',
        'Samarqand': 'Самарқанд',
        'Sirdaryo': 'Сирдарё',
        'Surxondaryo': 'Сурхондарё',
        'Toshkent viloyati': 'Тошкент вилояти',
        'Xorazm': 'Хоразм',
      }, UzTranslit.latToCyr);
    });

    test('app sentences', () {
      _check({
        'Hisob yaratish': 'Ҳисоб яратиш',
        'Parolni unutdingizmi?': 'Паролни унутдингизми?',
        "Ro'yxatdan o'tish": 'Рўйхатдан ўтиш',
        'Tezkor navbatchi advokat': 'Тезкор навбатчи адвокат',
        'Yuridik hujjatlarim': 'Юридик ҳужжатларим',
        'Shaxsiy kabinetim': 'Шахсий кабинетим',
        "Sun'iy intellekt": 'Сунъий интеллект',
        "Vaziyatingizni oddiy so'zlar bilan yozing…": 'Вазиятингизни оддий сўзлар билан ёзинг…',
        "Telegram'da yozgan bo'lsangiz, holatni tekshiring.": "Telegram'да ёзган бўлсангиз, ҳолатни текширинг.",
        'Telegram Verification Codes': 'Telegram Verification Codes',
        'Advokat bilan online konsultatsiya': 'Адвокат билан онлайн консультация',
        "«Mening fayllarim»da istalgan vaqtda o'chirasiz.": '«Менинг файлларим»да исталган вақтда ўчирасиз.',
        "Shaxsiy ma'lumotlar (telefon, email, JShShIR, pasport) yuborishdan oldin yashiriladi.":
            'Шахсий маълумотлар (телефон, email, ЖШШИР, паспорт) юборишдан олдин яширилади.',
      }, UzTranslit.latToCyr);
    });

    test('ICU messages keep their syntax', () {
      _check({
        '{months, plural, =1{har oy} other{har {months} oyda}}':
            '{months, plural, =1{ҳар ой} other{ҳар {months} ойда}}',
        "Muddat {months, plural, other{{months} oydan}} keyin tugaydi, boshqa xabar yuborilmaydi.":
            'Муддат {months, plural, other{{months} ойдан}} кейин тугайди, бошқа хабар юборилмайди.',
        '{role, select, client{Mijoz} lawyer{Yurist} other{Advokat}}':
            '{role, select, client{Мижоз} lawyer{Юрист} other{Адвокат}}',
        "{h} soat {m} daqiqa qoldi": '{h} соат {m} дақиқа қолди',
      }, UzTranslit.latToCyr);
    });

    test('cyrillic and other scripts pass through', () {
      _check({'Русский': 'Русский', 'Ўзбекча': 'Ўзбекча', '': '', '—': '—', '12:30': '12:30'}, UzTranslit.latToCyr);
    });
  });

  group('latToNew (O\'RQ-1184)', () {
    test('changed letters', () {
      _check({
        "O'zbekcha": 'Özbekça',
        "o'zbek": 'özbek',
        "O'ZBEKISTON": 'ÖZBEKISTON',
        "G'alaba": 'Ğalaba',
        "tog'": 'toğ',
        'oʻzbek': 'özbek',
        'gʻalaba': 'ğalaba',
        'o‘qing': 'öqing',
        'o’zbek': 'özbek',
        'shahar': 'şahar',
        'Shoshilinch': 'Şoşilinç',
        'SHOSHILINCH': 'ŞOŞILINÇ',
        'Chat': 'Çat',
        'kuch': 'kuç',
        "qo'ng'iroq": 'qönğiroq',
        "Ro'yxatdan o'tish": 'Röyxatdan ötiş',
        'Hisob yaratish': 'Hisob yaratiş',
        'Shaxsiy kabinetim': 'Şaxsiy kabinetim',
        'Tezkor navbatchi advokat': 'Tezkor navbatçi advokat',
        'Yuridik hujjatlarim': 'Yuridik hujjatlarim',
        'JShShIR': 'JŞŞIR',
        'MChJ': 'MÇJ',
      }, UzTranslit.latToNew);
    });

    test('tutuq belgisi and s+h', () {
      _check({
        "ma'lumot": 'maʼlumot',
        "e'lon": 'eʼlon',
        "Sun'iy intellekt": 'Sunʼiy intellekt',
        "she'r": 'şeʼr',
        "mo''jiza": 'möʼjiza',
        'maʼno': 'maʼno',
        "Is'hoq": 'Ishoq',
        "as'hob": 'ashob',
      }, UzTranslit.latToNew);
    });

    test('unchanged letters and protected text', () {
      _check({
        'tong': 'tong',
        'ketsa': 'ketsa',
        'kompensatsiya': 'kompensatsiya',
        'yer': 'yer',
        'yordam': 'yordam',
        'Toshkent': 'Toşkent',
        'Tezkor Himoya': 'Tezkor Himoya',
        'Tezkor Himoyaga': 'Tezkor Himoyaga',
        'English': 'English',
        'ChatGPT': 'ChatGPT',
        'Chrome': 'Chrome',
        "Chrome'ni": "Chrome'ni",
        'Telegram': 'Telegram',
        'SMS': 'SMS',
        'https://t.me/shoshilinch': 'https://t.me/shoshilinch',
        'shoshilinch@mail.uz': 'shoshilinch@mail.uz',
        '{share} ulashish': '{share} ulaşiş',
        '{n, plural, =1{bitta ish} other{{n} ta ish}}': '{n, plural, =1{bitta iş} other{{n} ta iş}}',
      }, UzTranslit.latToNew);
    });
  });

  group('round trip', () {
    test('latin → cyrillic → latin for common app strings', () {
      const strings = [
        'Hisob yaratish',
        'Kirish',
        'Parolni unutdingizmi?',
        "Ro'yxatdan o'tish",
        'Shoshilinch yordam',
        'Tezkor navbatchi advokat',
        'Xizmatlar',
        'Buyurtmalar',
        'Yuridik hujjatlarim',
        "Sun'iy intellekt",
        "Buyurtma tasdiqlandi",
        "Ma'lumotlar saqlandi",
        "Yo'nalishlar",
        "E'lonlar",
        "Qo'ng'iroq",
        'Bildirishnomalar',
        'Mutaxassislar',
        'Shaxsiy kabinetim',
        "Iste'molchi huquqlari",
        'Yer va mulk',
        'Ekran',
        'Konsultatsiya',
        'Aksiya',
        "Qoraqalpog'iston Respublikasi",
      ];
      for (final s in strings) {
        expect(UzTranslit.cyrToLat(UzTranslit.latToCyr(s)), s, reason: s);
      }
    });

    test('new latin keeps the meaning (no digraph left)', () {
      const strings = ["Bo'sh joy", 'Chiqish', "Sharh qo'shish", "G'alaba", "O'chirish"];
      for (final s in strings) {
        final n = UzTranslit.latToNew(s);
        expect(n.contains(RegExp("sh|ch|Sh|Ch|o'|g'|O'|G'")), isFalse, reason: n);
      }
    });
  });

  group('mapMessage', () {
    test('only text parts are mapped', () {
      String up(String s) => s.toUpperCase();
      expect(UzTranslit.mapMessage('Salom {name}!', up), 'SALOM {name}!');
      expect(
        UzTranslit.mapMessage('{n, plural, =0{yo\'q} other{{n} ta}} qoldi', up),
        "{n, plural, =0{YO'Q} other{{n} TA}} QOLDI",
      );
      expect(UzTranslit.mapMessage('a } b', up), 'A } B');
    });
  });

  group('serverTextFor', () {
    test('cyrillic backend text follows the UI script', () {
      const t = 'Мерос';
      expect(serverTextFor(const Locale('uz'), t), 'Meros');
      expect(serverTextFor(const Locale('en'), t), 'Meros');
      expect(serverTextFor(const Locale('ru'), t), t);
      expect(serverTextFor(_cyrl, t), t);
      expect(serverTextFor(_latn, 'Шошилинч ёрдам'), 'Şoşilinç yordam');
      expect(serverTextFor(const Locale('uz'), null), '');
    });

    test('latin backend text follows the UI script', () {
      const t = "Ish ko'rib chiqilmoqda";
      expect(serverTextFor(const Locale('uz'), t), t);
      expect(serverTextFor(_cyrl, t), 'Иш кўриб чиқилмоқда');
      expect(serverTextFor(_latn, t), 'Iş körib çiqilmoqda');
      expect(serverTextFor(const Locale('ru'), t), t);
      expect(serverTextFor(const Locale('en'), t), t);
    });

    test('new alphabet backend text follows the UI script', () {
      const t = 'Şaxsiy maʼlumotlar özgardi';
      expect(serverTextFor(const Locale('uz'), t), "Shaxsiy ma'lumotlar o'zgardi");
      expect(serverTextFor(_latn, t), t);
      expect(serverTextFor(_cyrl, t), 'Шахсий маълумотлар ўзгарди');
    });

    test('script of the locale', () {
      expect(uzScriptOf(const Locale('uz')), UzScript.latin);
      expect(uzScriptOf(_latn), UzScript.latinNew);
      expect(uzScriptOf(_cyrl), UzScript.cyrillic);
      expect(uzScriptOf(const Locale('ru')), isNull);
    });
  });

  group('newToLat', () {
    test('back to the current alphabet', () {
      _check({
        'Özbekça': "O'zbekcha",
        'ŞOŞILINÇ': 'SHOSHILINCH',
        'Şoşilinç yordam': 'Shoshilinch yordam',
        'toğ': "tog'",
        'Ğalaba': "G'alaba",
        'maʼlumot': "ma'lumot",
        'Çatni oçiş': 'Chatni ochish',
        'Tezkor Himoya': 'Tezkor Himoya',
        'Мерос': 'Мерос',
      }, UzTranslit.newToLat);
    });

    test('round trip through the new alphabet', () {
      const strings = [
        "O'zbekcha",
        'Shoshilinch yordam',
        "Qo'ng'iroqlar",
        "Ma'lumotlarni saqlash",
        'Chatni ochish',
        "Ro'yxatdan o'tish",
        'SHAXSIY',
      ];
      for (final s in strings) {
        expect(UzTranslit.newToLat(UzTranslit.latToNew(s)), s, reason: s);
      }
      expect(UzTranslit.hasNewLetters('Özbek'), isTrue);
      expect(UzTranslit.hasNewLetters("O'zbek"), isFalse);
    });
  });
}
