import 'package:flutter/widgets.dart';

/// Ilova ikonkalari — Phosphor Icons (MIT), 2026-11-14 qarori.
///
/// - Hamma ekran ikonkani shu yerdan oladi: `Icon(AppIcons.document)`.
///   Material `Icons.*` ishlatilmaydi.
/// - Oddiy holat — Regular (ingichka kontur). Tanlangan/faol — Fill.
/// - Katta bezak belgilari (doira ichidagi sarlavha belgisi, bo'sh holat) —
///   Duotone (`duo*`): `DuoIcon` / `IconBadge` ikkinchi och qatlamni
///   [duoLayers] dan qo'shib chizadi.
/// - Shriftlar `assets/fonts/phosphor/` da (paket Flutter 3.50 bilan mos
///   emas: `IconData` endi `final`). Hamma qiymat `const` — release
///   build'da ikonka shriftlari kichraytiriladi (tree-shaking).
/// - Nomlar ma'no bo'yicha: ikonka almashsa, ekranlar o'zgarmaydi.
/// - Generator: Phosphor manba fayllaridan (scratchpad `gen_v2.py`); qo'lda qo'shish ham mumkin.
abstract final class AppIcons {
  /// Qo'shish.
  static const add = IconData(0xe3d4, fontFamily: 'PhosphorRegular');

  /// Karta qo'shish.
  static const addCard = IconData(0xe3d6, fontFamily: 'PhosphorRegular');

  /// Qo'shish (doira).
  static const addCircle = IconData(0xe3d6, fontFamily: 'PhosphorRegular');

  /// Rasm qo'shish.
  static const addPhoto = IconData(0xec58, fontFamily: 'PhosphorRegular');

  /// AI yordamchi.
  static const ai = IconData(0xe6a2, fontFamily: 'PhosphorRegular');

  /// AI (to'ldirilgan).
  static const aiFill = IconData(0xe6a2, fontFamily: 'PhosphorFill');

  /// Pastki menyu: AI.
  static const aiNav = IconData(0xe6a2, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: AI (tanlangan).
  static const aiNavActive = IconData(0xe6a2, fontFamily: 'PhosphorFill');

  /// Pastga.
  static const arrowDown = IconData(0xe03e, fontFamily: 'PhosphorRegular');

  /// Oldinga.
  static const arrowForward = IconData(0xe06c, fontFamily: 'PhosphorRegular');

  /// Chapga strelka.
  static const arrowLeft = IconData(0xe058, fontFamily: 'PhosphorRegular');

  /// Tashqariga / o'tish.
  static const arrowUpRight = IconData(0xe092, fontFamily: 'PhosphorRegular');

  /// Topshiriq.
  static const assignment = IconData(0xe198, fontFamily: 'PhosphorRegular');

  /// Biriktirish.
  static const attach = IconData(0xe39a, fontFamily: 'PhosphorRegular');

  /// Authenticator ilovasi.
  static const authenticator = IconData(0xe1e2, fontFamily: 'PhosphorRegular');

  /// Bola (oila).
  static const baby = IconData(0xe774, fontFamily: 'PhosphorRegular');

  /// Orqaga (AppBar).
  static const back = IconData(0xe138, fontFamily: 'PhosphorRegular');

  /// Ilova qulfi klaviaturasi: oxirgi raqamni o'chirish.
  static const backspace = IconData(0xe0ae, fontFamily: 'PhosphorRegular');

  /// Bank.
  static const bank = IconData(0xe0b4, fontFamily: 'PhosphorRegular');

  /// Taqiqlangan.
  static const block = IconData(0xe3de, fontFamily: 'PhosphorRegular');

  /// Tezkor.
  static const bolt = IconData(0xe2de, fontFamily: 'PhosphorRegular');

  /// Qo'llanma.
  static const book = IconData(0xe8f2, fontFamily: 'PhosphorRegular');

  /// Saqlash.
  static const bookmark = IconData(0xe0ea, fontFamily: 'PhosphorRegular');

  /// Saqlangan.
  static const bookmarkFill = IconData(0xe0ea, fontFamily: 'PhosphorFill');

  /// Rasm ochilmadi.
  static const brokenImage = IconData(0xe7a8, fontFamily: 'PhosphorRegular');

  /// Sana.
  static const calendar = IconData(0xe10a, fontFamily: 'PhosphorRegular');

  /// Sana (to'ldirilgan) — yon menyudagi "Ish vaqti".
  static const calendarFill = IconData(0xe10a, fontFamily: 'PhosphorFill');

  /// Rejalashtirilgan.
  static const calendarCheck = IconData(0xe712, fontFamily: 'PhosphorRegular');

  /// Qo'ng'iroq.
  static const call = IconData(0xe3b8, fontFamily: 'PhosphorRegular');

  /// Qo'ng'iroqni tugatish.
  static const callEnd = IconData(0xe3bc, fontFamily: 'PhosphorFill');

  /// Qo'ng'iroq (to'ldirilgan).
  static const callFill = IconData(0xe3b8, fontFamily: 'PhosphorFill');

  /// Qo'ng'iroq yo'q.
  static const callOff = IconData(0xe3c2, fontFamily: 'PhosphorRegular');

  /// Javobsiz qo'ng'iroq (trubka va "×", to'ldirilgan) — chatdagi qo'ng'iroq kartasi.
  static const callMissed = IconData(0xe3c4, fontFamily: 'PhosphorFill');

  /// Qo'ng'iroq ekrani (2026-11-21, `call_v1` prototipi): ovozsiz (to'ldirilgan).
  static const callMicOff = IconData(0xe328, fontFamily: 'PhosphorFill');

  /// Qo'ng'iroq ekrani: karnay (to'ldirilgan) va gudok paytidagi kontur.
  static const callSpeaker = IconData(0xe44a, fontFamily: 'PhosphorFill');
  static const callSpeakerLine = IconData(0xe44a, fontFamily: 'PhosphorRegular');

  /// Qo'ng'iroq ekrani: quloqchin (tugma — to'ldirilgan, ro'yxat — kontur).
  static const callHeadphones = IconData(0xe2a6, fontFamily: 'PhosphorFill');
  static const callHeadphonesLine = IconData(0xe2a6, fontFamily: 'PhosphorRegular');

  /// Qo'ng'iroq ekrani: telefonning o'z karnayi (quloqqa tutiladigan).
  static const callEarpiece = IconData(0xe1e4, fontFamily: 'PhosphorRegular');

  /// Qo'ng'iroq ekrani: kichraytirish (qo'ng'iroq davom etadi).
  static const callMinimize = IconData(0xe09e, fontFamily: 'PhosphorRegular');

  /// Ochiq qulf (to'ldirilgan): qulf ustidagi qo'ng'iroqda "Qulfni ochish".
  static const lockOpen = IconData(0xe30a, fontFamily: 'PhosphorFill');

  /// Qo'ng'iroq ekrani: kamerasiz qabul qilish, kamera o'chiq (to'ldirilgan).
  static const callVideoOff = IconData(0xe4dc, fontFamily: 'PhosphorFill');

  /// Kamera: "Kamera bilan skanerlash" (skanerga sahifa qo'shish, 2026-11-21).
  static const camera = IconData(0xe10e, fontFamily: 'PhosphorRegular');

  /// Kamera (to'ldirilgan): profil rasmini almashtirish tugmasi.
  static const cameraFill = IconData(0xe10e, fontFamily: 'PhosphorFill');

  /// Kesish (galereya suratidagi hujjat chetlari: kesilgan ↔ asl surat).
  static const crop = IconData(0xe1d4, fontFamily: 'PhosphorRegular');

  /// Skanerlash ramkasi: "Skanerlarim" (profil, 2026-11-21).
  static const scan = IconData(0xebb6, fontFamily: 'PhosphorRegular');

  /// Skanerlash ramkasi (to'ldirilgan): yon menyudagi "Skanerlarim".
  static const scanFill = IconData(0xebb6, fontFamily: 'PhosphorFill');

  /// Soat yo'nalishida burish (skanerlangan sahifa, 90°).
  static const rotateRight = IconData(0xe036, fontFamily: 'PhosphorRegular');

  /// Kamerani almashtirish.
  static const cameraSwitch = IconData(0xe7a4, fontFamily: 'PhosphorRegular');

  /// E'lon.
  static const campaign = IconData(0xe324, fontFamily: 'PhosphorRegular');

  /// Bekor qilish.
  static const cancel = IconData(0xe4f8, fontFamily: 'PhosphorRegular');

  /// Bekor qilingan.
  static const cancelFill = IconData(0xe4f8, fontFamily: 'PhosphorFill');

  /// Avtohalokat.
  static const carCrash = IconData(0xe112, fontFamily: 'PhosphorRegular');

  /// Karta yo'q.
  static const cardOff = IconData(0xe1d2, fontFamily: 'PhosphorRegular');

  /// Guvohnoma / litsenziya.
  static const certificate = IconData(0xe766, fontFamily: 'PhosphorRegular');

  /// Guvohnoma (to'ldirilgan) — yon menyudagi "Guvohnoma".
  static const certificateFill = IconData(0xe766, fontFamily: 'PhosphorFill');

  /// Kod kanali: Telegram bot.
  static const channelBot = IconData(0xe5bc, fontFamily: 'PhosphorRegular');

  /// Kod kanali: Telegram Verification Codes — Telegram belgisi (2026-11-16,
  /// foydalanuvchi: "check iconini olib tashla").
  static const channelGateway = IconData(0xe5bc, fontFamily: 'PhosphorRegular');

  /// Kod kanali: SMS.
  static const channelSms = IconData(0xe166, fontFamily: 'PhosphorRegular');

  /// Statistika.
  static const chartBar = IconData(0xe150, fontFamily: 'PhosphorRegular');

  /// Chat.
  static const chat = IconData(0xe168, fontFamily: 'PhosphorRegular');

  /// Chat (to'ldirilgan).
  static const chatFill = IconData(0xe168, fontFamily: 'PhosphorFill');

  /// Matnli xabar.
  static const chatText = IconData(0xe17a, fontFamily: 'PhosphorRegular');

  /// Suhbatlar.
  static const chats = IconData(0xe17e, fontFamily: 'PhosphorRegular');

  /// Suhbatlar (tanlangan).
  static const chatsActive = IconData(0xe17e, fontFamily: 'PhosphorFill');

  /// Pastki menyu: chatlar.
  static const chatsNav = IconData(0xe17e, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: chatlar (tanlangan).
  static const chatsNavActive = IconData(0xe17e, fontFamily: 'PhosphorFill');

  /// Belgi.
  static const check = IconData(0xe182, fontFamily: 'PhosphorRegular');

  /// Belgilangan.
  static const checkSquare = IconData(0xe186, fontFamily: 'PhosphorRegular');

  /// Ro'yxat.
  static const checklist = IconData(0xeadc, fontFamily: 'PhosphorRegular');

  /// Ikki belgi (o'qildi).
  static const checks = IconData(0xe53a, fontFamily: 'PhosphorRegular');

  /// Chapga.
  static const chevronLeft = IconData(0xe138, fontFamily: 'PhosphorRegular');

  /// O'ngga (ro'yxat qatori).
  static const chevronRight = IconData(0xe13a, fontFamily: 'PhosphorRegular');

  /// Vaqt (to'ldirilgan).
  static const clockFill = IconData(0xe19a, fontFamily: 'PhosphorFill');

  /// Yopish.
  static const close = IconData(0xe4f6, fontFamily: 'PhosphorRegular');

  /// Yopish (yuqoriga).
  static const collapse = IconData(0xe13c, fontFamily: 'PhosphorRegular');

  /// Yo'nalish.
  static const compass = IconData(0xe1c8, fontFamily: 'PhosphorRegular');

  /// Yakunlangan.
  static const completed = IconData(0xe188, fontFamily: 'PhosphorRegular');

  /// Kompyuter.
  static const computer = IconData(0xe560, fontFamily: 'PhosphorRegular');

  /// Nusxa olish.
  static const copy = IconData(0xe1ca, fontFamily: 'PhosphorRegular');

  /// Kabinet.
  static const dashboard = IconData(0xe464, fontFamily: 'PhosphorRegular');

  /// Kabinet (tanlangan).
  static const dashboardActive = IconData(0xe464, fontFamily: 'PhosphorFill');

  /// O'chirish.
  static const delete = IconData(0xe4a6, fontFamily: 'PhosphorRegular');

  /// Qurilmalar.
  static const devices = IconData(0xeba4, fontFamily: 'PhosphorRegular');

  /// Hujjat.
  static const document = IconData(0xe23a, fontFamily: 'PhosphorRegular');

  /// Hujjat qo'shish.
  static const documentAdd = IconData(0xe236, fontFamily: 'PhosphorRegular');

  /// Tayyor hujjat (yuklab olishga tayyor).
  static const documentDone = IconData(0xe232, fontFamily: 'PhosphorRegular');

  /// Nuqta.
  static const dot = IconData(0xe18a, fontFamily: 'PhosphorFill');

  /// Yuklab olish.
  static const download = IconData(0xe20c, fontFamily: 'PhosphorRegular');

  /// Tahrirlash.
  static const edit = IconData(0xe3b4, fontFamily: 'PhosphorRegular');

  /// Qayd yozish.
  static const editNote = IconData(0xe34c, fontFamily: 'PhosphorRegular');

  /// Pochta.
  static const envelope = IconData(0xe218, fontFamily: 'PhosphorRegular');

  /// Xato.
  static const error = IconData(0xe4e2, fontFamily: 'PhosphorRegular');

  /// Ochish (pastga).
  static const expand = IconData(0xe136, fontFamily: 'PhosphorRegular');

  /// Tajriba.
  static const experience = IconData(0xe6f6, fontFamily: 'PhosphorRegular');

  /// Yuz bilan kirish (Face ID ramkasi, Phosphor "scan-smiley").
  static const faceId = IconData(0xebb4, fontFamily: 'PhosphorRegular');

  /// Yuz bilan kirish — to'ldirilgan (ilova qulfi sozlamasi: yonidagi rasm
  /// belgilari bilan bir og'irlikda; rasm varianti yasalguncha).
  static const faceIdFill = IconData(0xebb4, fontFamily: 'PhosphorFill');

  /// Oila.
  static const family = IconData(0xe68c, fontFamily: 'PhosphorRegular');

  /// Tezlashtirish.
  static const fastForward = IconData(0xe6a6, fontFamily: 'PhosphorRegular');

  /// Fayl.
  static const file = IconData(0xe230, fontFamily: 'PhosphorRegular');

  /// Word fayl.
  static const fileDoc = IconData(0xeb1e, fontFamily: 'PhosphorRegular');

  /// PDF fayl.
  static const filePdf = IconData(0xe702, fontFamily: 'PhosphorRegular');

  /// Filtrlar.
  static const filters = IconData(0xe434, fontFamily: 'PhosphorRegular');

  /// Mutaxassis topish.
  static const findLawyer = IconData(0xe6fc, fontFamily: 'PhosphorRegular');

  /// Barmoq izi (Touch ID, Android biometrikasi).
  static const fingerprint = IconData(0xe23e, fontFamily: 'PhosphorRegular');

  /// Barmoq izi — to'ldirilgan (ilova qulfi sozlamasi).
  static const fingerprintFill = IconData(0xe23e, fontFamily: 'PhosphorFill');

  /// Papka.
  static const folder = IconData(0xe256, fontFamily: 'PhosphorRegular');

  /// Galereya.
  static const gallery = IconData(0xe836, fontFamily: 'PhosphorRegular');

  /// Galereya (tanlangan).
  static const galleryFill = IconData(0xe836, fontFamily: 'PhosphorFill');

  /// Sud / bolg'acha.
  static const gavel = IconData(0xea32, fontFamily: 'PhosphorRegular');

  /// Sud (to'ldirilgan).
  static const gavelFill = IconData(0xea32, fontFamily: 'PhosphorFill');

  /// Ta'lim.
  static const graduation = IconData(0xe62c, fontFamily: 'PhosphorRegular');

  /// Guruh.
  static const group = IconData(0xe68e, fontFamily: 'PhosphorRegular');

  /// Hamkorlik / kelishuv.
  static const handshake = IconData(0xe582, fontFamily: 'PhosphorRegular');

  /// Sevimli.
  static const heart = IconData(0xe2a8, fontFamily: 'PhosphorRegular');

  /// Sevimli (to'ldirilgan).
  static const heartFill = IconData(0xe2a8, fontFamily: 'PhosphorFill');

  /// Yordam.
  static const help = IconData(0xe3e8, fontFamily: 'PhosphorRegular');

  /// Yordam markazi.
  static const helpCenter = IconData(0xe63a, fontFamily: 'PhosphorRegular');

  /// Tarix.
  static const history = IconData(0xe1a0, fontFamily: 'PhosphorRegular');

  /// Bosh sahifa.
  static const home = IconData(0xe2c2, fontFamily: 'PhosphorRegular');

  /// Bosh sahifa (tanlangan).
  static const homeFill = IconData(0xe2c2, fontFamily: 'PhosphorFill');

  /// Pastki menyu: bosh sahifa.
  static const homeNav = IconData(0xe2c2, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: bosh sahifa (tanlangan).
  static const homeNavActive = IconData(0xe2c2, fontFamily: 'PhosphorFill');

  /// Kutilmoqda.
  static const hourglass = IconData(0xe2b8, fontFamily: 'PhosphorRegular');

  /// Kutilmoqda.
  static const hourglassEmpty = IconData(0xe2ba, fontFamily: 'PhosphorRegular');

  /// Shaxs guvohnomasi.
  static const idCard = IconData(0xe2c8, fontFamily: 'PhosphorRegular');

  /// Rasm.
  static const image = IconData(0xe2ca, fontFamily: 'PhosphorRegular');

  /// Bo'sh / kirish qutisi.
  static const inbox = IconData(0xe4aa, fontFamily: 'PhosphorRegular');

  /// Ma'lumot.
  static const info = IconData(0xe2ce, fontFamily: 'PhosphorRegular');

  /// Kalit.
  static const key = IconData(0xe2d6, fontFamily: 'PhosphorRegular');

  /// Kalit yo'q.
  static const keyOff = IconData(0xe300, fontFamily: 'PhosphorRegular');

  /// Til.
  static const language = IconData(0xe288, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: mutaxassislar.
  static const lawyersNav = IconData(0xe750, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: mutaxassislar (tanlangan).
  static const lawyersNavActive = IconData(0xe750, fontFamily: 'PhosphorFill');

  /// Bir nechta.
  static const layers = IconData(0xe466, fontFamily: 'PhosphorRegular');

  /// Maslahat.
  static const lightbulb = IconData(0xe2dc, fontFamily: 'PhosphorRegular');

  /// Tezkor (to'ldirilgan).
  static const lightningFill = IconData(0xe2de, fontFamily: 'PhosphorFill');

  /// Havola.
  static const link = IconData(0xe2e2, fontFamily: 'PhosphorRegular');

  /// Havola uzilgan.
  static const linkOff = IconData(0xe2e4, fontFamily: 'PhosphorRegular');

  /// Yopiq.
  static const lock = IconData(0xe308, fontFamily: 'PhosphorRegular');

  /// Kutilmoqda (yopiq).
  static const lockClock = IconData(0xe2b8, fontFamily: 'PhosphorRegular');

  /// Parolni tiklash.
  static const lockReset = IconData(0xe300, fontFamily: 'PhosphorRegular');

  /// Chiqish.
  static const logout = IconData(0xe42a, fontFamily: 'PhosphorRegular');

  /// Xarita.
  static const mapTrifold = IconData(0xe31a, fontFamily: 'PhosphorRegular');

  /// Medal.
  static const medal = IconData(0xe320, fontFamily: 'PhosphorRegular');

  /// Mikrofon.
  static const mic = IconData(0xe326, fontFamily: 'PhosphorRegular');

  /// Mikrofon (yoqiq).
  static const micFill = IconData(0xe326, fontFamily: 'PhosphorFill');

  /// Mikrofon o'chiq.
  static const micOff = IconData(0xe328, fontFamily: 'PhosphorRegular');

  /// Qorong'i tema.
  static const moon = IconData(0xe330, fontFamily: 'PhosphorRegular');

  /// Ko'proq (gorizontal).
  static const more = IconData(0xe1fe, fontFamily: 'PhosphorRegular');

  /// Ko'proq (vertikal).
  static const moreVertical = IconData(0xe208, fontFamily: 'PhosphorRegular');

  /// Yangi xabar.
  static const newChat = IconData(0xe16e, fontFamily: 'PhosphorRegular');

  /// Bildirishnomalar.
  static const notifications = IconData(0xe0ce, fontFamily: 'PhosphorRegular');

  /// Bildirishnomalar (to'ldirilgan — bosh sahifa sarlavhasi).
  static const notificationsFill = IconData(0xe0ce, fontFamily: 'PhosphorFill');

  /// Yangi bildirishnoma.
  static const notificationsActive = IconData(0xe5e8, fontFamily: 'PhosphorRegular');

  /// PIN-kod klaviaturasi — to'ldirilgan (ilova qulfi: "PIN-kod bilan qulflash";
  /// 2FA qulfidan ajralib tursin).
  static const numpadFill = IconData(0xe3c8, fontFamily: 'PhosphorFill');

  /// Internet yo'q.
  static const offline = IconData(0xe4f2, fontFamily: 'PhosphorRegular');

  /// Tashqarida ochish.
  static const openExternal = IconData(0xe5de, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: buyurtmalar (ClipboardText — bosh sahifadagi "Buyurtmalar"
  /// kartasidagi planshet bilan bir xil ma'no; 2026-11-18).
  static const ordersNav = IconData(0xe198, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: buyurtmalar (tanlangan).
  static const ordersNavActive = IconData(0xe198, fontFamily: 'PhosphorFill');

  /// Tashkilot.
  static const organization = IconData(0xe102, fontFamily: 'PhosphorRegular');

  /// Muddati o'tgan.
  static const overdue = IconData(0xe4e4, fontFamily: 'PhosphorRegular');

  /// Yuborish (qiya).
  static const paperPlane = IconData(0xe398, fontFamily: 'PhosphorFill');

  /// Parol.
  static const password = IconData(0xe752, fontFamily: 'PhosphorRegular');

  /// Parol — to'ldirilgan (ilova qulfi: "PIN-kodni o'zgartirish").
  static const passwordFill = IconData(0xe752, fontFamily: 'PhosphorFill');

  /// To'xtatilgan.
  static const pauseCircle = IconData(0xe3a0, fontFamily: 'PhosphorRegular');

  /// Pauza (ovozli xabar pleeri, to'ldirilgan).
  static const pauseFill = IconData(0xe39e, fontFamily: 'PhosphorFill');

  /// Odamlar.
  static const people = IconData(0xe4d6, fontFamily: 'PhosphorRegular');

  /// Foydalanuvchi.
  static const person = IconData(0xe4c2, fontFamily: 'PhosphorRegular');

  /// Profil (tanlangan).
  static const personActive = IconData(0xe4c4, fontFamily: 'PhosphorFill');

  /// Odam qo'shish.
  static const personAdd = IconData(0xe4d0, fontFamily: 'PhosphorRegular');

  /// Foydalanuvchi (to'ldirilgan).
  static const personFill = IconData(0xe4c2, fontFamily: 'PhosphorFill');

  /// Foydalanuvchi yo'q.
  static const personOff = IconData(0xe4ce, fontFamily: 'PhosphorRegular');

  /// Telefon raqami.
  static const phoneField = IconData(0xe1e0, fontFamily: 'PhosphorRegular');

  /// Kiruvchi qo'ng'iroq.
  static const phoneIncoming = IconData(0xe3be, fontFamily: 'PhosphorRegular');

  /// Chiquvchi qo'ng'iroq.
  static const phoneOutgoing = IconData(0xe3c0, fontFamily: 'PhosphorRegular');

  /// Manzil.
  static const place = IconData(0xe316, fontFamily: 'PhosphorRegular');

  /// Tinglash (uchrashuv yozuvi).
  static const play = IconData(0xe3d0, fontFamily: 'PhosphorRegular');

  /// Tinglash (to'ldirilgan).
  static const playFill = IconData(0xe3d0, fontFamily: 'PhosphorFill');

  /// Qoidalar / shartlar.
  static const policy = IconData(0xeb7a, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: profil.
  static const profileNav = IconData(0xe4c4, fontFamily: 'PhosphorRegular');

  /// Pastki menyu: profil (tanlangan).
  static const profileNavActive = IconData(0xe4c4, fontFamily: 'PhosphorFill');

  /// QR kod.
  static const qrCode = IconData(0xe3e6, fontFamily: 'PhosphorRegular');

  /// Iqtibos (sharh).
  static const quote = IconData(0xe660, fontFamily: 'PhosphorRegular');

  /// Tanlanmagan.
  static const radioOff = IconData(0xe18a, fontFamily: 'PhosphorRegular');

  /// Tanlangan.
  static const radioOn = IconData(0xeb08, fontFamily: 'PhosphorFill');

  /// Yozib olish (qo'ng'iroqda).
  static const record = IconData(0xe3ee, fontFamily: 'PhosphorRegular');

  /// Yozib olish (to'ldirilgan).
  static const recordFill = IconData(0xe3ee, fontFamily: 'PhosphorFill');

  /// Yangilash.
  static const refresh = IconData(0xe036, fontFamily: 'PhosphorRegular');

  /// Ayirish.
  static const remove = IconData(0xe32a, fontFamily: 'PhosphorRegular');

  /// Olib tashlash.
  static const removeCircle = IconData(0xe32c, fontFamily: 'PhosphorRegular');

  /// Javob berish.
  static const reply = IconData(0xe024, fontFamily: 'PhosphorRegular');

  /// Shikoyat.
  static const report = IconData(0xe244, fontFamily: 'PhosphorRegular');

  /// Bot.
  static const robot = IconData(0xe762, fontFamily: 'PhosphorRegular');

  /// Boshlash.
  static const rocket = IconData(0xe3fe, fontFamily: 'PhosphorRegular');

  /// Rol: advokat.
  static const roleAdvocate = IconData(0xe750, fontFamily: 'PhosphorRegular');

  /// Rol: mijoz.
  static const roleClient = IconData(0xe4c2, fontFamily: 'PhosphorRegular');

  /// Rol: yurist.
  static const roleLawyer = IconData(0xe0ee, fontFamily: 'PhosphorRegular');

  /// Saqlandi.
  static const saved = IconData(0xe1b0, fontFamily: 'PhosphorRegular');

  /// Adolat tarozisi.
  static const scales = IconData(0xe750, fontFamily: 'PhosphorRegular');

  /// Adolat tarozisi (to'ldirilgan).
  static const scalesFill = IconData(0xe750, fontFamily: 'PhosphorFill');

  /// Vaqt.
  static const schedule = IconData(0xe19a, fontFamily: 'PhosphorRegular');

  /// Tasdiq muhri (to'ldirilgan).
  static const sealCheckFill = IconData(0xe606, fontFamily: 'PhosphorFill');

  /// Qidirish.
  static const search = IconData(0xe30c, fontFamily: 'PhosphorRegular');

  /// Topilmadi.
  static const searchOff = IconData(0xe30e, fontFamily: 'PhosphorRegular');

  /// Yuborish.
  static const send = IconData(0xe396, fontFamily: 'PhosphorRegular');

  /// Yuborish (to'ldirilgan).
  static const sendFill = IconData(0xe396, fontFamily: 'PhosphorFill');

  /// Sozlamalar.
  static const settings = IconData(0xe272, fontFamily: 'PhosphorRegular');

  /// Ulashish.
  static const share = IconData(0xe408, fontFamily: 'PhosphorRegular');

  /// Himoya.
  static const shield = IconData(0xe40a, fontFamily: 'PhosphorRegular');

  /// Himoyalangan / tasdiqlangan.
  static const shieldCheck = IconData(0xe40c, fontFamily: 'PhosphorRegular');

  /// Xavf.
  static const shieldWarning = IconData(0xe412, fontFamily: 'PhosphorRegular');

  /// Kirish.
  static const signIn = IconData(0xe428, fontFamily: 'PhosphorRegular');

  /// Imzo.
  static const signature = IconData(0xebac, fontFamily: 'PhosphorRegular');

  /// Telefon (qurilma).
  static const smartphone = IconData(0xe1e0, fontFamily: 'PhosphorRegular');

  /// SMS.
  static const sms = IconData(0xe166, fontFamily: 'PhosphorRegular');

  /// Saralash.
  static const sort = IconData(0xe098, fontFamily: 'PhosphorRegular');

  /// Shoshilinch.
  static const sos = IconData(0xe9b8, fontFamily: 'PhosphorRegular');

  /// Muhr.
  static const stamp = IconData(0xea48, fontFamily: 'PhosphorRegular');

  /// Yulduz.
  static const star = IconData(0xe46a, fontFamily: 'PhosphorRegular');

  /// Yulduz (to'ldirilgan).
  static const starFill = IconData(0xe46a, fontFamily: 'PhosphorFill');

  /// Yarim yulduz.
  static const starHalf = IconData(0xe70a, fontFamily: 'PhosphorFill');

  /// To'xtatish (yozuv).
  static const stop = IconData(0xe46c, fontFamily: 'PhosphorRegular');

  /// To'xtatish (to'ldirilgan).
  static const stopFill = IconData(0xe46c, fontFamily: 'PhosphorFill');

  /// Do'kon / xizmatlar.
  static const store = IconData(0xe470, fontFamily: 'PhosphorRegular');

  /// Do'kon (to'ldirilgan) — tanlangan "Xizmatlarim" va yon menyu bandi.
  static const storeFill = IconData(0xe470, fontFamily: 'PhosphorFill');

  /// Bajarildi.
  static const success = IconData(0xe184, fontFamily: 'PhosphorRegular');

  /// Bajarildi (to'ldirilgan).
  static const successFill = IconData(0xe184, fontFamily: 'PhosphorFill');

  /// Yorug' tema.
  static const sun = IconData(0xe472, fontFamily: 'PhosphorRegular');

  /// Qo'llab-quvvatlash.
  static const support = IconData(0xe584, fontFamily: 'PhosphorRegular');

  /// Qo'llab-quvvatlash (to'ldirilgan — bosh sahifa sarlavhasi).
  static const supportFill = IconData(0xe584, fontFamily: 'PhosphorFill');

  /// Sinxronlash.
  static const sync = IconData(0xe094, fontFamily: 'PhosphorRegular');

  /// Planshet.
  static const tablet = IconData(0xe1e6, fontFamily: 'PhosphorRegular');

  /// Telegram.
  static const telegram = IconData(0xe5bc, fontFamily: 'PhosphorRegular');

  /// Yoqdi.
  static const thumbUp = IconData(0xe48e, fontFamily: 'PhosphorRegular');

  /// Taymer.
  static const timer = IconData(0xe492, fontFamily: 'PhosphorRegular');

  /// Vaqt tugadi.
  static const timerOff = IconData(0xed2c, fontFamily: 'PhosphorRegular');

  /// Tarjima.
  static const translate = IconData(0xe4a2, fontFamily: 'PhosphorRegular');

  /// O'sish.
  static const trendingUp = IconData(0xe4ae, fontFamily: 'PhosphorRegular');

  /// Yutuq.
  static const trophy = IconData(0xe67e, fontFamily: 'PhosphorRegular');

  /// Yozmoqda.
  static const typing = IconData(0xe176, fontFamily: 'PhosphorRegular');

  /// Fayl yuklash.
  static const upload = IconData(0xe61e, fontFamily: 'PhosphorRegular');

  /// Tasdiqlangan.
  static const verified = IconData(0xe606, fontFamily: 'PhosphorRegular');

  /// Tasdiqlangan (belgi).
  static const verifiedFill = IconData(0xe606, fontFamily: 'PhosphorFill');

  /// Video.
  static const video = IconData(0xe4da, fontFamily: 'PhosphorRegular');

  /// Video qo'ng'iroq.
  static const videoCall = IconData(0xedce, fontFamily: 'PhosphorRegular');

  /// Kamera (yoqiq).
  static const videoFill = IconData(0xe4da, fontFamily: 'PhosphorFill');

  /// Kamera o'chiq.
  static const videoOff = IconData(0xe4dc, fontFamily: 'PhosphorRegular');

  /// Ko'rsatish.
  static const visibility = IconData(0xe220, fontFamily: 'PhosphorRegular');

  /// Yashirish.
  static const visibilityOff = IconData(0xe224, fontFamily: 'PhosphorRegular');

  /// Quloq.
  static const volumeDown = IconData(0xe44c, fontFamily: 'PhosphorRegular');

  /// Karnay.
  static const volumeUp = IconData(0xe44a, fontFamily: 'PhosphorRegular');

  /// Ogohlantirish.
  static const warning = IconData(0xe4e0, fontFamily: 'PhosphorRegular');

  /// Ovoz to'lqini — uchrashuv yozuvlari.
  static const waveform = IconData(0xe802, fontFamily: 'PhosphorRegular');

  /// Ovoz to'lqini (to'ldirilgan; yon menyu).
  static const waveformFill = IconData(0xe802, fontFamily: 'PhosphorFill');

  /// Ish / yurist.
  static const work = IconData(0xe0ee, fontFamily: 'PhosphorRegular');

  /// Ish (tanlangan).
  static const workActive = IconData(0xe0ee, fontFamily: 'PhosphorFill');

  /// Ish yopiq.
  static const workOff = IconData(0xe5f2, fontFamily: 'PhosphorRegular');

  // ── Duotone: katta bezak belgilari ──────────────────────────────────

  // Yon menyu (to'liq ko'k panel) uchun to'ldirilgan variantlar — oddiy
  // belgilar bilan bir xil kod nuqtasi, `PhosphorFill` shrifti.
  static const documentAddFill = IconData(0xe236, fontFamily: 'PhosphorFill');
  static const folderFill = IconData(0xe256, fontFamily: 'PhosphorFill');
  static const languageFill = IconData(0xe288, fontFamily: 'PhosphorFill');
  static const documentFill = IconData(0xe23a, fontFamily: 'PhosphorFill');
  static const scheduleFill = IconData(0xe19a, fontFamily: 'PhosphorFill');
  static const editFill = IconData(0xe3b4, fontFamily: 'PhosphorFill');
  static const idCardFill = IconData(0xe2c8, fontFamily: 'PhosphorFill');
  static const trophyFill = IconData(0xe67e, fontFamily: 'PhosphorFill');
  static const experienceFill = IconData(0xe6f6, fontFamily: 'PhosphorFill');

  // 2026-11-23 (advokat yon menyusi: Mijozlar, Tashkilot, Hujjat shablonlari,
  // "Xato va takliflar").
  static const groupFill = IconData(0xe68e, fontFamily: 'PhosphorFill');
  static const organizationFill = IconData(0xe102, fontFamily: 'PhosphorFill');
  static const copyFill = IconData(0xe1ca, fontFamily: 'PhosphorFill');
  static const lightbulbFill = IconData(0xe2dc, fontFamily: 'PhosphorFill');

  // 2026-11-23 (tekshiruv): qalin gliflar orasidagi ingichka belgilar o'rniga
  // to'ldirilgani (TH AI tayyor savollari, "Xato va takliflar", qo'ng'iroqdan
  // chiqarish, "Ko'rsatkichlar").
  static const searchFill = IconData(0xe30c, fontFamily: 'PhosphorFill');
  static const linkFill = IconData(0xe2e2, fontFamily: 'PhosphorFill');
  static const quoteFill = IconData(0xe660, fontFamily: 'PhosphorFill');
  static const checksFill = IconData(0xe53a, fontFamily: 'PhosphorFill');
  static const reportFill = IconData(0xe244, fontFamily: 'PhosphorFill');
  static const personOffFill = IconData(0xe4ce, fontFamily: 'PhosphorFill');

  /// Vazifalar (planshet) — rasm varianti `glyphs/checklist.png` ([AppGlyphs]).
  static const tasks = IconData(0xe196, fontFamily: 'PhosphorRegular');

  /// Vazifalar — yon menyuda (oq, to'ldirilgan ro'yxat va belgilar).
  static const tasksFill = IconData(0xeadc, fontFamily: 'PhosphorFill');

  /// Parolni tiklash.
  static const duoKey = IconData(0xe2d7, fontFamily: 'PhosphorDuotone');

  /// Yangi parol.
  static const duoLockKey = IconData(0xe2ff, fontFamily: 'PhosphorDuotone');

  /// Ikki bosqichli tasdiqlash.
  static const duoShieldCheck = IconData(0xe40f, fontFamily: 'PhosphorDuotone');

  /// Tasdiqlangan / muvaffaqiyat.
  static const duoSealCheck = IconData(0xe607, fontFamily: 'PhosphorDuotone');

  /// Bajarildi.
  static const duoCheckCircle = IconData(0xe185, fontFamily: 'PhosphorDuotone');

  /// Telegram bot.
  static const duoTelegram = IconData(0xe5bd, fontFamily: 'PhosphorDuotone');

  /// SMS.
  static const duoSms = IconData(0xe167, fontFamily: 'PhosphorDuotone');

  /// Kod kanali (katta): Telegram Verification Codes — Telegram belgisi.
  static const duoGateway = IconData(0xe5bd, fontFamily: 'PhosphorDuotone');

  /// Telefon.
  static const duoMobile = IconData(0xe1e1, fontFamily: 'PhosphorDuotone');

  /// Kutilmoqda.
  static const duoHourglass = IconData(0xe2b9, fontFamily: 'PhosphorDuotone');

  /// Veb-sayt.
  static const duoDesktop = IconData(0xe561, fontFamily: 'PhosphorDuotone');

  /// Xato.
  static const duoWarning = IconData(0xe4e3, fontFamily: 'PhosphorDuotone');

  /// Internet yo'q.
  static const duoOffline = IconData(0xe4f3, fontFamily: 'PhosphorDuotone');

  /// Bo'sh.
  static const duoEmpty = IconData(0xe4ab, fontFamily: 'PhosphorDuotone');

  /// Qidiruv.
  static const duoSearch = IconData(0xe30d, fontFamily: 'PhosphorDuotone');

  /// Hujjat.
  static const duoDocument = IconData(0xe23b, fontFamily: 'PhosphorDuotone');

  /// Bildirishnomalar.
  static const duoBell = IconData(0xe0cf, fontFamily: 'PhosphorDuotone');

  /// Suhbatlar.
  static const duoChats = IconData(0xe17f, fontFamily: 'PhosphorDuotone');

  /// AI yordamchi.
  static const duoAi = IconData(0xe6a3, fontFamily: 'PhosphorDuotone');

  /// Huquq / mutaxassislar.
  static const duoScales = IconData(0xe751, fontFamily: 'PhosphorDuotone');

  /// Yurist.
  static const duoBriefcase = IconData(0xe0ef, fontFamily: 'PhosphorDuotone');

  /// Foydalanuvchi.
  static const duoUser = IconData(0xe4c3, fontFamily: 'PhosphorDuotone');

  /// Qo'llab-quvvatlash.
  static const duoSupport = IconData(0xe585, fontFamily: 'PhosphorDuotone');

  /// Tezkor advokat.
  static const duoBolt = IconData(0xe2df, fontFamily: 'PhosphorDuotone');

  /// Shoshilinch.
  static const duoSiren = IconData(0xe9b9, fontFamily: 'PhosphorDuotone');

  /// Hamyon (huquqiy yo'nalish belgisi: qarz undirish).
  static const duoWallet = IconData(0xe68b, fontFamily: 'PhosphorDuotone');

  /// Yopiq.
  static const duoLock = IconData(0xe309, fontFamily: 'PhosphorDuotone');

  /// Sharhlar / reyting.
  static const duoStar = IconData(0xe46b, fontFamily: 'PhosphorDuotone');

  /// Oila / odamlar.
  static const duoUsers = IconData(0xe4d7, fontFamily: 'PhosphorDuotone');

  /// Karta (huquqiy yo'nalish belgisi: soliq).
  static const duoCard = IconData(0xe1d3, fontFamily: 'PhosphorDuotone');

  /// Seanslar / qurilmalar.
  static const duoDevices = IconData(0xeba5, fontFamily: 'PhosphorDuotone');

  /// Til.
  static const duoGlobe = IconData(0xe289, fontFamily: 'PhosphorDuotone');

  /// Sana / jadval.
  static const duoCalendar = IconData(0xe10b, fontFamily: 'PhosphorDuotone');

  /// Video qo'ng'iroq.
  static const duoVideo = IconData(0xe4db, fontFamily: 'PhosphorDuotone');

  /// Qo'ng'iroq.
  static const duoPhone = IconData(0xe3b9, fontFamily: 'PhosphorDuotone');

  /// Tarix.
  static const duoClock = IconData(0xe1a1, fontFamily: 'PhosphorDuotone');

  /// Litsenziya.
  static const duoCertificate = IconData(0xe767, fontFamily: 'PhosphorDuotone');

  /// Yutuqlar.
  static const duoTrophy = IconData(0xe67f, fontFamily: 'PhosphorDuotone');

  /// Kelishuv.
  static const duoHandshake = IconData(0xe583, fontFamily: 'PhosphorDuotone');

  /// Papka.
  static const duoFolder = IconData(0xe257, fontFamily: 'PhosphorDuotone');

  /// Xabar.
  static const duoChatText = IconData(0xe167, fontFamily: 'PhosphorDuotone');

  /// AI bot.
  static const duoRobot = IconData(0xe763, fontFamily: 'PhosphorDuotone');

  /// E'lon.
  static const duoMegaphone = IconData(0xe325, fontFamily: 'PhosphorDuotone');

  /// Maslahat.
  static const duoLightbulb = IconData(0xe2dd, fontFamily: 'PhosphorDuotone');

  /// Bank.
  static const duoBank = IconData(0xe0b5, fontFamily: 'PhosphorDuotone');

  /// Shaxsni tasdiqlash.
  static const duoIdCard = IconData(0xe2c9, fontFamily: 'PhosphorDuotone');

  /// Himoya.
  static const duoShield = IconData(0xe40d, fontFamily: 'PhosphorDuotone');

  /// Avtohalokat.
  static const duoCar = IconData(0xe113, fontFamily: 'PhosphorDuotone');

  /// Oila huquqi.
  static const duoFamily = IconData(0xe68d, fontFamily: 'PhosphorDuotone');

  /// Ko'chmas mulk.
  static const duoHouse = IconData(0xe2c3, fontFamily: 'PhosphorDuotone');

  /// Biznes.
  static const duoBuildings = IconData(0xe105, fontFamily: 'PhosphorDuotone');

  /// Mehnat.
  static const duoBriefcaseMetal = IconData(0xe5f3, fontFamily: 'PhosphorDuotone');

  /// Meros / hujjat.
  static const duoScroll = IconData(0xeb7b, fontFamily: 'PhosphorDuotone');

  /// Iste'molchi.
  static const duoTag = IconData(0xe479, fontFamily: 'PhosphorDuotone');

  /// Sud.
  static const duoGavel = IconData(0xea33, fontFamily: 'PhosphorDuotone');

  /// Mahkamlash (qo'ng'iroq sahnasida plitka) — w2-meetings.
  static const pushPin = IconData(0xe3e2, fontFamily: 'PhosphorRegular');

  /// Mahkamlangan (to'ldirilgan) — w2-meetings.
  static const pushPinFill = IconData(0xe3e2, fontFamily: 'PhosphorFill');

  /// Ekran ulashish (monitor) — w2-meetings.
  static const monitor = IconData(0xe32e, fontFamily: 'PhosphorRegular');

  /// Ekran ulashish (to'ldirilgan) — w2-meetings.
  static const monitorFill = IconData(0xe32e, fontFamily: 'PhosphorFill');

  /// So'zlovchi ko'rinishi (odam markazda) — w2-meetings.
  static const userFocus = IconData(0xe6fc, fontFamily: 'PhosphorRegular');

  /// So'zlovchi ko'rinishi (tanlangan) — w2-meetings.
  static const userFocusFill = IconData(0xe6fc, fontFamily: 'PhosphorFill');

  /// Kichraytirish (asl o'lchamga qaytarish) — w2-meetings.
  static const zoomOut = IconData(0xe30e, fontFamily: 'PhosphorRegular');

  /// Duotone belgining ikkinchi (och) qatlami: asosiy glif kodi → qatlam.
  static const duoLayers = <int, IconData>{
    0xe2d7: IconData(0xe2d6, fontFamily: 'PhosphorDuotone'),
    0xe2ff: IconData(0xe2fe, fontFamily: 'PhosphorDuotone'),
    0xe40f: IconData(0xe40c, fontFamily: 'PhosphorDuotone'),
    0xe607: IconData(0xe606, fontFamily: 'PhosphorDuotone'),
    0xe185: IconData(0xe184, fontFamily: 'PhosphorDuotone'),
    0xe5bd: IconData(0xe5bc, fontFamily: 'PhosphorDuotone'),
    0xe167: IconData(0xe166, fontFamily: 'PhosphorDuotone'),
    0xe1e1: IconData(0xe1e0, fontFamily: 'PhosphorDuotone'),
    0xe2b9: IconData(0xe2b8, fontFamily: 'PhosphorDuotone'),
    0xe561: IconData(0xe560, fontFamily: 'PhosphorDuotone'),
    0xe4e3: IconData(0xe4e2, fontFamily: 'PhosphorDuotone'),
    0xe4f3: IconData(0xe4f2, fontFamily: 'PhosphorDuotone'),
    0xe4ab: IconData(0xe4aa, fontFamily: 'PhosphorDuotone'),
    0xe30d: IconData(0xe30c, fontFamily: 'PhosphorDuotone'),
    0xe23b: IconData(0xe23a, fontFamily: 'PhosphorDuotone'),
    0xe0cf: IconData(0xe0ce, fontFamily: 'PhosphorDuotone'),
    0xe17f: IconData(0xe17e, fontFamily: 'PhosphorDuotone'),
    0xe6a3: IconData(0xe6a2, fontFamily: 'PhosphorDuotone'),
    0xe751: IconData(0xe750, fontFamily: 'PhosphorDuotone'),
    0xe0ef: IconData(0xe0ee, fontFamily: 'PhosphorDuotone'),
    0xe4c3: IconData(0xe4c2, fontFamily: 'PhosphorDuotone'),
    0xe585: IconData(0xe584, fontFamily: 'PhosphorDuotone'),
    0xe2df: IconData(0xe2de, fontFamily: 'PhosphorDuotone'),
    0xe9b9: IconData(0xe9b8, fontFamily: 'PhosphorDuotone'),
    0xe3f1: IconData(0xe3ec, fontFamily: 'PhosphorDuotone'),
    0xe68b: IconData(0xe68a, fontFamily: 'PhosphorDuotone'),
    0xe277: IconData(0xe276, fontFamily: 'PhosphorDuotone'),
    0xe617: IconData(0xe616, fontFamily: 'PhosphorDuotone'),
    0xe309: IconData(0xe308, fontFamily: 'PhosphorDuotone'),
    0xe46b: IconData(0xe46a, fontFamily: 'PhosphorDuotone'),
    0xe4d7: IconData(0xe4d6, fontFamily: 'PhosphorDuotone'),
    0xe1d3: IconData(0xe1d2, fontFamily: 'PhosphorDuotone'),
    0xeba5: IconData(0xeba4, fontFamily: 'PhosphorDuotone'),
    0xe289: IconData(0xe288, fontFamily: 'PhosphorDuotone'),
    0xe10b: IconData(0xe10a, fontFamily: 'PhosphorDuotone'),
    0xe4db: IconData(0xe4da, fontFamily: 'PhosphorDuotone'),
    0xe3b9: IconData(0xe3b8, fontFamily: 'PhosphorDuotone'),
    0xe1a1: IconData(0xe1a0, fontFamily: 'PhosphorDuotone'),
    0xe767: IconData(0xe766, fontFamily: 'PhosphorDuotone'),
    0xe67f: IconData(0xe67e, fontFamily: 'PhosphorDuotone'),
    0xe583: IconData(0xe582, fontFamily: 'PhosphorDuotone'),
    0xe257: IconData(0xe256, fontFamily: 'PhosphorDuotone'),
    0xe763: IconData(0xe762, fontFamily: 'PhosphorDuotone'),
    0xe325: IconData(0xe324, fontFamily: 'PhosphorDuotone'),
    0xe2dd: IconData(0xe2dc, fontFamily: 'PhosphorDuotone'),
    0xe0b5: IconData(0xe0b4, fontFamily: 'PhosphorDuotone'),
    0xe2c9: IconData(0xe2c8, fontFamily: 'PhosphorDuotone'),
    0xe40d: IconData(0xe40a, fontFamily: 'PhosphorDuotone'),
    0xe113: IconData(0xe112, fontFamily: 'PhosphorDuotone'),
    0xe68d: IconData(0xe68c, fontFamily: 'PhosphorDuotone'),
    0xe2c3: IconData(0xe2c2, fontFamily: 'PhosphorDuotone'),
    0xe105: IconData(0xe102, fontFamily: 'PhosphorDuotone'),
    0xe5f3: IconData(0xe5f2, fontFamily: 'PhosphorDuotone'),
    0xeb7b: IconData(0xeb7a, fontFamily: 'PhosphorDuotone'),
    0xe479: IconData(0xe478, fontFamily: 'PhosphorDuotone'),
    0xea33: IconData(0xea32, fontFamily: 'PhosphorDuotone'),
  };

  // ── Skaner tahriri (2026-11-24) ──
  static const handPointing = IconData(0xe29a, fontFamily: 'PhosphorRegular');
  static const pen = IconData(0xe3aa, fontFamily: 'PhosphorRegular');

  /// Kattalashtirish dastagi (skaner tahririda tanlangan element burchagi).
  static const arrowsOut = IconData(0xe0a2, fontFamily: 'PhosphorRegular');

  /// Burish dastagi.
  static const arrowClockwise = IconData(0xe036, fontFamily: 'PhosphorRegular');

  /// Uchqun (skanni tiniqlashtirish).
  static const sparkle = IconData(0xe6a2, fontFamily: 'PhosphorFill');

  /// Uchrashuvdagi "Fon effektlari" qatori (uchqun, oddiy chiziq).
  static const effects = IconData(0xe6a2, fontFamily: 'PhosphorRegular');

  /// Ustunli grafik — to'ldirilgan (yon menyu: «Natijalarim»).
  static const chartBarFill = IconData(0xe150, fontFamily: 'PhosphorFill');

  /// Qum soat — to'ldirilgan (kutilayotgan summa).
  static const hourglassFill = IconData(0xe2b8, fontFamily: 'PhosphorFill');

  /// Vazifa muhimligi (2026-11-25, egasi: "ustunli belgi internet belgisiga o'xshab qolgan"): yuqori — olov
  /// (shoshilinch), o'rta — yuqoriga o'q, past — pastga o'q.
  static const priorityHigh = IconData(0xe242, fontFamily: 'PhosphorFill');
  static const priorityMedium = IconData(0xe52e, fontFamily: 'PhosphorFill');
  static const priorityLow = IconData(0xe518, fontFamily: 'PhosphorFill');

  /// Bayroqcha (vazifaning yuqori muhimligi).
  static const flag = IconData(0xe244, fontFamily: 'PhosphorRegular');
  static const highlighter = IconData(0xec76, fontFamily: 'PhosphorRegular');
  static const eraser = IconData(0xe21e, fontFamily: 'PhosphorRegular');
  static const square = IconData(0xe45e, fontFamily: 'PhosphorRegular');
  static const textT = IconData(0xe48a, fontFamily: 'PhosphorRegular');
  static const drop = IconData(0xe210, fontFamily: 'PhosphorRegular');
  static const sliders = IconData(0xe432, fontFamily: 'PhosphorRegular');
  static const undo = IconData(0xe038, fontFamily: 'PhosphorRegular');
  static const redo = IconData(0xe036, fontFamily: 'PhosphorRegular');

  // Chat — Telegram imkoniyatlari (2026-11-26): ro'yxat menyusi, surish, xabar menyusi, rasm muharriri.
  static const bellSlash = IconData(0xe0d4, fontFamily: 'PhosphorRegular');
  static const bellSlashFill = IconData(0xe0d4, fontFamily: 'PhosphorFill');
  static const archive = IconData(0xe00c, fontFamily: 'PhosphorRegular');
  static const archiveFill = IconData(0xe00c, fontFamily: 'PhosphorFill');
  static const pushPinSlash = IconData(0xe3e4, fontFamily: 'PhosphorRegular');
  static const pushPinSlashFill = IconData(0xe3e4, fontFamily: 'PhosphorFill');
  static const envelopeOpen = IconData(0xe216, fontFamily: 'PhosphorRegular');
  static const envelopeOpenFill = IconData(0xe216, fontFamily: 'PhosphorFill');
  static const deleteFill = IconData(0xe4a6, fontFamily: 'PhosphorFill');
  static const forward = IconData(0xe026, fontFamily: 'PhosphorRegular');
  static const scribble = IconData(0xe662, fontFamily: 'PhosphorRegular');
  static const paintBrush = IconData(0xe6f0, fontFamily: 'PhosphorRegular');
  static const ear = IconData(0xe70c, fontFamily: 'PhosphorRegular');
  static const selectAll = IconData(0xe746, fontFamily: 'PhosphorRegular');
  static const lockFill = IconData(0xe308, fontFamily: 'PhosphorFill');
  static const collapseUp = IconData(0xe13c, fontFamily: 'PhosphorRegular');
  static const pause = IconData(0xe39e, fontFamily: 'PhosphorRegular');
  static const moreHorizontal = IconData(0xe1fe, fontFamily: 'PhosphorRegular');
}
