// Hujjat ko'ruvchisi (`lib/core/widgets/doc_viewer/`) uchun namuna matnlar —
// testlar va ko'rinish (preview) uchun, tarmoq yo'q. Shakli backend javobidek:
// `POST /document-templates/{id}/render` (oddiy matn, `{Yorliq}` — to'ldiriladigan
// joy) va `POST /document-requests/{id}/preview` (to'ldirilgan matn).
// Katalogdagi shablonlarning deyarli hammasi kirillda (`uz-cyrl`), shuning uchun
// asosiy namuna kirill; lotin namunasi `documents_fakes.dart` dagi `tpl-ijara`
// ning nusxasi (bu fayl unga bog'liq emas). Huquqiy moddalar raqami ataylab
// yozilmagan (soxta ma'lumot).
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';

/// Kirill namuna nomi (katalogdagi `tpl-2`).
const docViewerCyrlTitle = 'Ижара тўловлари бўйича қарздорликни ундириш тўғрисида даъво ариза';

/// Kirill namuna: 2 varaq — bo'linish ko'rinsin.
const docViewerCyrlText = '''{Суд номи}га

Даъвогар: {Даъвогар (ташкилот номи)}
Манзил: {Даъвогар манзили}
СТИР: {Даъвогар СТИР}
Тел.: {Даъвогар телефони}

Жавобгар: {Жавобгар (ташкилот ёки Ф.И.Ш.)}
Манзил: {Жавобгар манзили}

Даъво баҳоси: {Қарздорлик суммаси} сўм

ДАЪВО АРИЗА
(ижара тўловлари бўйича қарздорликни ундириш тўғрисида)

Даъвогар ва жавобгар ўртасида {Ижара шартномаси санаси} куни {Шартнома рақами}-сонли ижара шартномаси тузилган. Шартномага асосан даъвогар жавобгарга {Мулк манзили} манзилида жойлашган, умумий майдони {Майдон (кв.м)} кв.м бўлган нотурар жой биносини вақтинча эгалик қилиш ва фойдаланишга топширган, жавобгар эса ҳар ойлик ижара ҳақини белгиланган муддатда тўлаш мажбуриятини олган.

Шартноманинг 3.2-бандига кўра ижара ҳақи ҳар ойнинг 10-санасига қадар даъвогарнинг ҳисоб рақамига ўтказилиши лозим эди. Мулк жавобгарга қабул қилиш-топшириш далолатномаси асосида топширилган ва жавобгар ундан ҳозирги кунгача фойдаланиб келмоқда.

Бироқ жавобгар ўз мажбуриятларини лозим даражада бажармай, {Қарздорлик даври} учун ижара ҳақини тўламаган. Натижада жавобгарнинг даъвогар олдидаги қарздорлиги {Қарздорлик суммаси} сўмни ташкил этади. Қарздорлик миқдори томонлар ўртасида имзоланган солиштирма далолатнома билан тасдиқланган.

Даъвогар {Талабнома санаси} куни жавобгарга қарздорликни ихтиёрий равишда тўлаш тўғрисида талабнома юборган, бироқ талабнома жавобсиз ва қаноатлантирилмасдан қолдирилган.

Ўзбекистон Республикаси Фуқаролик кодексига кўра мажбуриятлар шартнома шартларига ва қонун талабларига мувофиқ лозим даражада бажарилиши керак, мажбуриятни бажаришдан бир томонлама бош тортишга йўл қўйилмайди. Ижарачи мулкдан фойдаланганлик учун ҳақни шартномада белгиланган тартибда ва муддатларда тўлаши шарт.

Юқоридагиларга асосан ва Ўзбекистон Республикаси Иқтисодий процессуал кодексига амал қилиб,

СЎРАЙМАН:
1. Жавобгардан даъвогар фойдасига {Қарздорлик суммаси} сўм асосий қарз ундирилсин.
2. Жавобгардан даъвогар фойдасига шартномада белгиланган пеня ундирилсин.
3. Суд харажатлари жавобгар зиммасига юклансин.

Илова:
1. Ижара шартномаси нусхаси.
2. Қабул қилиш-топшириш далолатномаси нусхаси.
3. Солиштирма далолатнома.
4. Талабнома ва у юборилганлигини тасдиқловчи ҳужжат.
5. Давлат божи тўланганлиги тўғрисидаги тўлов топшириқномаси.
6. Даъво ариза нусхаси жавобгарга юборилганлигини тасдиқловчи ҳужжат.

Раҳбар: _______________          Сана: «___» __________ 2026 й.''';

/// Lotin namuna nomi (`tpl-ijara`).
const docViewerLatnTitle = "Ijara to'lovlari bo'yicha qarzdorlikni undirish to'g'risida da'vo ariza";

/// Lotin namuna (shablon matni, 1 varaq).
const docViewerLatnText = '''{Sud nomi}ga

Da'vogar: {Da'vogar (tashkilot nomi)}, STIR: {Da'vogar STIR}
Javobgar: {Javobgar (tashkilot yoki F.I.Sh.)}

DA'VO ARIZA
(ijara to'lovlari bo'yicha qarzdorlikni undirish to'g'risida)

{Ijara shartnomasi sanasi}dagi ijara shartnomasiga asosan da'vogar javobgarga noturar joy binosini vaqtincha foydalanishga topshirgan. Shartnomaga ko'ra ijara haqi har oyning 10-sanasiga qadar to'lanishi lozim edi.

Biroq javobgar o'z majburiyatlarini lozim darajada bajarmagani sababli {Qarzdorlik summasi (so'm)} so'm miqdorida qarzdorlik yuzaga kelgan. Da'vogar yuborgan talabnoma javobsiz qoldirilgan.

Yuqoridagilarga asosan,

SO'RAYMAN:
1. Javobgardan da'vogar foydasiga {Qarzdorlik summasi (so'm)} so'm qarzdorlik undirilsin.
2. Sud xarajatlari javobgar zimmasiga yuklansin.

Ilova: ijara shartnomasi nusxasi, talabnoma, hisob-kitob.

Rahbar: _____________          Sana: _____________''';

/// Eski fuqarolik shablonlari uslubi: `{{field}}` — anketa kaliti.
const docViewerFieldText = '''{{court_name}}ga

Da'vogar: {{plaintiff_name}}
Javobgar: {{defendant_name}}

DA'VO ARIZA

{{contract_date}}dagi shartnomaga asosan {{debt_amount}} so'm qarz undirilsin.''';

/// [docViewerFieldText] kalitlarining anketadagi yorliqlari (`debt_amount` — yo'q: kalitdan yasaladi).
const docViewerFieldLabels = {
  'court_name': 'Sud nomi',
  'plaintiff_name': "Da'vogar (tashkilot nomi)",
  'defendant_name': 'Javobgar (tashkilot yoki F.I.Sh.)',
  'contract_date': 'Ijara shartnomasi sanasi',
};

/// To'ldirish ko'rinishi (`POST …/preview`, 57 %).
const docViewerFilledText = '''Toshkent tumanlararo iqtisodiy sudiga

Da'vogar: "Nur Invest" MChJ, STIR: 305 117 842
Javobgar: _____________

DA'VO ARIZA
(ijara to'lovlari bo'yicha qarzdorlikni undirish to'g'risida)

_____________dagi ijara shartnomasiga asosan da'vogar javobgarga noturar joy binosini vaqtincha foydalanishga topshirgan.''';

/// Platforma hujjati uslubi (qavslar — matnning o'zi, raqamli sarlavhalar).
const docViewerLegalText = '''FOYDALANISH SHARTLARI

1. Umumiy qoidalar
1.1. Ushbu shartlar Tezkor Himoya platformasidan foydalanish tartibini belgilaydi va foydalanuvchi ro'yxatdan o'tgan paytdan boshlab kuchga kiradi.
1.2. Platforma {beta} rejimidagi xizmatlar uchun alohida shartlar qo'llanishi mumkin.

2. Tomonlarning huquqlari
2.1. Foydalanuvchi o'z ma'lumotlarini istalgan vaqtda yangilashi mumkin.''';

/// DOCX o'quvchisi yasaydigan bloklar namunasi: sarlavha, ro'yxat va jadval
/// (birlashgan kataklar bilan).
List<DocBlock> docViewerTableBlocks() => const [
  DocParagraph(
    [DocRun('HISOB-KITOB', bold: true, sizeFactor: 1.1)],
    align: DocAlign.center,
    keepWithNext: true,
    spaceAfterPt: 8,
  ),
  DocParagraph(
    [
      DocRun("Ijara to'lovlari bo'yicha qarzdorlik "),
      DocRun.placeholder('Qarzdorlik davri'),
      DocRun(' uchun quyidagicha hisoblangan:'),
    ],
    align: DocAlign.justify,
    firstLineIndentMm: 12.5,
    spaceAfterPt: 6,
  ),
  DocTable(
    [
      [
        DocTableCell([
          DocParagraph([DocRun('Oy', bold: true)], align: DocAlign.center),
        ]),
        DocTableCell([
          DocParagraph([DocRun('Hisoblangan', bold: true)], align: DocAlign.center),
        ]),
        DocTableCell([
          DocParagraph([DocRun("To'langan", bold: true)], align: DocAlign.center),
        ]),
      ],
      [
        DocTableCell([
          DocParagraph([DocRun('Sentyabr')]),
        ]),
        DocTableCell([
          DocParagraph([DocRun('4 500 000')], align: DocAlign.end),
        ]),
        DocTableCell([
          DocParagraph([DocRun('0')], align: DocAlign.end),
        ]),
      ],
      [
        DocTableCell([
          DocParagraph([DocRun('Oktyabr')]),
        ]),
        DocTableCell([
          DocParagraph([DocRun('4 500 000')], align: DocAlign.end),
        ]),
        DocTableCell([
          DocParagraph([DocRun('1 000 000')], align: DocAlign.end),
        ]),
      ],
      [
        DocTableCell([
          DocParagraph([DocRun('Jami qarz', bold: true)]),
        ], gridSpan: 2),
        DocTableCell([
          DocParagraph([DocRun.placeholder('Qarzdorlik summasi')], align: DocAlign.end),
        ]),
      ],
    ],
    columnWidths: [0.4, 0.3, 0.3],
    spaceAfterPt: 10,
  ),
  DocParagraph([DocRun('Ilova:')], keepWithNext: true),
  DocParagraph([DocRun("Solishtirma dalolatnoma nusxasi.")], listMarker: '1.', leftIndentMm: 8, firstLineIndentMm: -8),
  DocParagraph(
    [DocRun("To'lov topshiriqnomalari nusxalari.")],
    listMarker: '2.',
    leftIndentMm: 8,
    firstLineIndentMm: -8,
  ),
];

/// Ko'p varaqli matn (bo'linish testlari uchun): [paragraphs] ta uzun xatboshi.
String docViewerLongText(int paragraphs) {
  final b = StringBuffer('DAVO ARIZA\n\n');
  for (var i = 0; i < paragraphs; i++) {
    b
      ..write('${i + 1}-band. ')
      ..write(
        "Da'vogar va javobgar o'rtasida tuzilgan shartnomaga asosan majburiyatlar lozim darajada bajarilishi "
        "kerak edi, biroq javobgar o'z majburiyatlarini belgilangan muddatda bajarmadi va natijada da'vogarga "
        "moddiy zarar yetkazildi. Ushbu holat tomonlar o'rtasida imzolangan dalolatnoma bilan tasdiqlangan. ",
      )
      ..write("Shu sababli da'vogar sudga murojaat qilishga majbur bo'ldi.\n\n");
  }
  return b.toString();
}
