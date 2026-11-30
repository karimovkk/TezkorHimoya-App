/// Bu nashrda ko'rsatilmaydigan tizim xabarlari: backend buyurtmaning
/// rasmiylashtirilishi va hisob-kitobi haqida yozgan izohlar (backend
/// so'zlari bo'yicha). Eski `reaction` kabi — tasmada ham, ro'yxatdagi oxirgi
/// xabarda ham chiqmaydi.
bool isHiddenNotice(String messageType, String content) =>
    messageType == 'system' && _hiddenNoticeWords.hasMatch(content);

final _hiddenNoticeWords = RegExp(
  "to['ʻ‘’`]?l(ov|an|ash|ab)|тўл(ов|ан|аш|аб)|оплат|плат[её]ж|payment|refund|возврат|pul qaytar|пул қайтар|"
  "click|atmos|payme|narx|нарх|"
  "цена|цену|стоимост|price|tarif|тариф|obuna|обуна|подписк|subscription|komissiya|комисси|commission",
  caseSensitive: false,
);
