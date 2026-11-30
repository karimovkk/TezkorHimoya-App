// Qo'ng'iroq ekranlari — v1 prototipi: soxta ma'lumot (vaqt qotirilgan).

abstract final class CallV1Data {
  /// Qo'ng'iroq qilayotgan advokat (mijoz ko'radi).
  static const lawyer = 'Dilnoza Rahimova';
  static const lawyerLetters = 'DR';

  /// Uzun ism — ikki qatorga o'tishini ko'rsatish uchun.
  static const longName = "Abdurahmonov Shohruh Abdulla o'g'li";
  static const longLetters = 'AS';

  /// Mijoz (advokat ko'radi, ikkinchi qo'ng'iroq).
  static const client = 'Aziz Karimov';
  static const clientLetters = 'AK';

  /// Qo'ng'iroq davomiyligi.
  static const live = Duration(minutes: 4, seconds: 12);
  static const ended = Duration(minutes: 12, seconds: 34);
  static const minimized = Duration(minutes: 3, seconds: 21);

  /// Vaqti cheklangan qo'ng'iroqda qolgan vaqt (30 daqiqadan).
  static const left = Duration(minutes: 25, seconds: 48);

  /// Rozilik oynasining sanog'i.
  static const consentLeft = Duration(seconds: 28);
  static const askLeft = Duration(seconds: 33);

  /// Bluetooth quloqchin nomi (tizimdan keladi).
  static const headset = 'AirPods Pro';

  /// Chatdagi yozishma.
  static const chatSubject = "Mehnat nizosi bo'yicha maslahat";
  static const myText = 'Assalomu alaykum. Mehnat shartnomasi nusxasini yubordim.';
  static const myAt = '13:58';
  static const lawyerText =
      "Assalomu alaykum! Hujjatlaringizni ko'rib chiqdim. Bir nechta savolim bor — hozir qo'ng'iroq qilaman.";
  static const lawyerAt = '14:03';
  static const missedAt = '14:05';

  /// Kechagi (bo'lib o'tgan) qo'ng'iroq vaqti.
  static const pastCallAt = '18:40';

  /// Ilova ichidagi banner ostidagi chatlar ro'yxati.
  static const chats = [
    ('Dilnoza Rahimova', 'DR', "Hujjatlaringizni ko'rib chiqdim…", '14:03', 1),
    ('Tezkor Himoya yordam', 'TH', "Murojaatingiz ko'rib chiqilmoqda", '12:40', 0),
    ('Javohir Tursunov', 'JT', 'Sud majlisi 25-noyabr, soat 10:00 da', 'Kecha', 0),
    ('Malika Yusupova', 'MY', "Shartnoma loyihasini yubordim, ko'rib chiqing", 'Kecha', 0),
    ('Bekzod Aliyev', 'BA', 'Rahmat, kelishdik!', 'Dush', 0),
    ('Nodira Qodirova', 'NQ', 'Ariza tayyor, imzolash kerak', '18-noy', 0),
  ];
}
