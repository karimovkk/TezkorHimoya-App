/// Ilova qulfi qoidalari: sobitlar va sof funksiyalar (Flutter'siz — testda
/// to'g'ridan-to'g'ri tekshiriladi).
library;

/// PIN-kod uzunligi (hozircha faqat 4 xonali).
const kPinLength = 4;

/// Ketma-ket shuncha xato — hisobdan majburiy chiqish va qulf o'chiriladi.
const kMaxFailures = 10;

/// Avtomatik qulflash variantlari (soniya): darhol, 1, 5 va 15 daqiqa.
const kLockDelays = [0, 60, 300, 900];

/// Standart: ilovadan chiqishingiz bilan (foydalanuvchi: "ilovaga kirganda parol so'rasin").
const kDefaultDelaySec = 0;

/// Sozlamada PIN-kod kiritilgach (yoki yaratilgach) qo'shimcha so'ramaydigan oyna.
const kSudoWindow = Duration(minutes: 2);

/// Ilovaning o'zi tashqariga chiqargan (fayl, havola) bo'lsa — shu
/// vaqt ichida fonga o'tish "safar" deb hisoblanadi.
const kTripArmWindow = Duration(seconds: 5);

/// Safardan qaytishda qulflamaslik chegarasi (kamida): max(kechikish, 3 daqiqa).
const kTripGraceFloor = Duration(minutes: 3);

/// O'zimizning biometrik oynamiz sabab fonga o'tish-qaytish (≤ 30 s) qulflamaydi.
const kPromptGrace = Duration(seconds: 30);

/// Yozuvni o'qish shundan uzoq cho'zilsa — xato holati (yopiq qoladi).
const kCheckingTimeout = Duration(seconds: 5);

/// Qulf paneli ostida kontent animatsiyalari (yo'naltirish) tugashi uchun vaqt.
const kTransitionHold = Duration(milliseconds: 600);

/// [failed] ta ketma-ket xatodan keyingi kutish: 1–4 — yo'q, 5 → 30 s,
/// 6 → 1 daq, 7 → 5 daq, 8 → 15 daq, 9 (va undan ko'p) → 60 daq.
Duration cooldownFor(int failed) => failed < 5
    ? Duration.zero
    : switch (failed) {
        5 => const Duration(seconds: 30),
        6 => const Duration(minutes: 1),
        7 => const Duration(minutes: 5),
        8 => const Duration(minutes: 15),
        _ => const Duration(minutes: 60),
      };

/// Eng ko'p ishlatiladigan (topish oson) 4 xonali kodlar — son ko'rinishida
/// (0000 → 0; raqamlar satrga aylantirilmaydi). Klaviatura ustuni 2580 va
/// 0852 (→ 852) ham shu yerda.
const _commonPins = {
  1234, 1111, 0, 1212, 7777, 1004, 2000, 4444, 2222, 6969, //
  9999, 3333, 5555, 6666, 1122, 1313, 8888, 4321, 2001, 1010, //
  2580, 852,
};

/// PIN-kodni topish osonmi: hamma raqam bir xil, ketma-ket o'suvchi yoki
/// kamayuvchi, "abab" ko'rinishi, klaviatura ustuni (2580/0852) yoki eng
/// ko'p ishlatiladigan 20 tadan biri. [d] — raqamlar (0..9).
bool isWeakPin(List<int> d) {
  if (d.isEmpty) return true;
  if (d.every((x) => x == d.first)) return true;
  var up = true;
  var down = true;
  for (var i = 1; i < d.length; i++) {
    if (d[i] - d[i - 1] != 1) up = false;
    if (d[i] - d[i - 1] != -1) down = false;
  }
  if (up || down) return true;
  if (d.length != 4) return false;
  if (d[0] == d[2] && d[1] == d[3]) return true;
  // Satr emas, son (xotirada matn ko'rinishida qolmasin).
  var value = 0;
  for (final x in d) {
    value = value * 10 + x;
  }
  return _commonPins.contains(value);
}

/// Ilova ko'ringanda qulflash kerakmi.
///
/// - [wall] — devor soati bo'yicha fonda o'tgan vaqt (manfiy — soat orqaga
///   surilgan: qulflanadi);
/// - [mono] — monoton soat bo'yicha (qurilma uxlaganda yurmasligi mumkin);
///   ikkalasining kattasi olinadi;
/// - [promptTrip] — o'zimizning biometrik oynamiz sabab (≤ [kPromptGrace]);
/// - [trip] — ilova o'zi tashqariga chiqargan (< max(kechikish, 3 daq)).
bool shouldLockOnShow({
  required int delaySec,
  required Duration wall,
  required Duration mono,
  required bool trip,
  required bool promptTrip,
}) {
  if (wall.isNegative) return true;
  final away = wall > mono ? wall : mono;
  if (promptTrip && away <= kPromptGrace) return false;
  final delay = Duration(seconds: delaySec);
  final grace = delay > kTripGraceFloor ? delay : kTripGraceFloor;
  if (trip && away < grace) return false;
  return away >= delay;
}

/// PBKDF2 takrorlar soni: [sampleIter] takror [elapsed] vaqt oldi — [target]
/// ga yetadigan son, 10 000 ga pastga yaxlitlanib, [min]..[max] oralig'ida.
int calibrateIterations(int sampleIter, Duration elapsed, Duration target, int min, int max) {
  if (elapsed <= Duration.zero) return max;
  final raw = sampleIter * target.inMicroseconds / elapsed.inMicroseconds;
  final floored = raw.isFinite ? (raw ~/ 10000) * 10000 : max;
  if (floored < min) return min;
  if (floored > max) return max;
  return floored;
}
