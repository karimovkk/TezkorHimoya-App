// Qo'ng'iroq ekranlari — v1 prototipi (2026-11-21, egasi tanlagan "iPhone"
// uslubi): prototipdagi matnlar.
//
// Ilovada bular `parts/calls/{uz,ru,en}.arb` kalitlari bo'ladi (ba'zilari
// allaqachon bor — izohda ARB kaliti). Kirill va yangi lotin — `UzTranslit`
// bilan (ilovadagi `tool/l10n.dart` kabi). Sodda so'zlar: egasi talabi.
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

class CallV1Text {
  const CallV1Text._(this._lang, this._script);

  factory CallV1Text.of(BuildContext context) {
    final loc = Localizations.localeOf(context);
    return CallV1Text._(loc.languageCode, loc.scriptCode ?? '');
  }

  final String _lang;
  final String _script;

  String _t(String uz, String ru, String en) {
    switch (_lang) {
      case 'ru':
        return ru;
      case 'en':
        return en;
    }
    if (_script == 'Cyrl') return UzTranslit.latToCyr(uz);
    if (_script == 'Latn') return UzTranslit.latToNew(uz);
    return uz;
  }

  // ── Kiruvchi qo'ng'iroq ──────────────────────────────────────────────────

  /// Ism ostidagi qator: qaysi ilova va qanday qo'ng'iroq (iPhone'dagi
  /// "WhatsApp Audio" kabi).
  String kind({required bool video}) => video
      ? _t("Tezkor Himoya · video qo'ng'iroq", 'Tezkor Himoya · видеозвонок', 'Tezkor Himoya · video call')
      : _t("Tezkor Himoya · audio qo'ng'iroq", 'Tezkor Himoya · аудиозвонок', 'Tezkor Himoya · audio call');

  /// `callsAccept`.
  String get accept => _t('Qabul qilish', 'Принять', 'Accept');

  /// `callsDecline`.
  String get decline => _t('Rad etish', 'Отклонить', 'Decline');

  /// Rad etib, chatga qisqa javob yozish (iPhone'dagi "Message").
  String get message => _t('Xabar', 'Сообщение', 'Message');

  /// Video qo'ng'iroqni kamerasiz (faqat ovoz bilan) qabul qilish.
  String get noCamera => _t('Kamerasiz', 'Без камеры', 'No camera');

  // ── Ilova ichidagi banner ────────────────────────────────────────────────

  /// `callsLiveAudio` / `callsLiveVideo`.
  String bannerKind({required bool video}) =>
      video ? _t("Video qo'ng'iroq", 'Видеозвонок', 'Video call') : _t("Audio qo'ng'iroq", 'Аудиозвонок', 'Audio call');

  // ── Qo'ng'iroq paytida ───────────────────────────────────────────────────

  /// `callsRinging`.
  String get calling => _t('Chaqirilmoqda…', 'Вызов…', 'Calling…');

  /// `callsReconnecting`.
  String get reconnecting => _t('Aloqa tiklanmoqda…', 'Восстанавливаем связь…', 'Reconnecting…');

  /// Qayta ulanish paytida ostidagi izoh.
  String get reconnectingHint =>
      _t("Qo'ng'iroq uzilmadi, kuting", 'Звонок не прервался, подождите', 'The call is still on, please wait');

  /// "Qo'ng'iroq tugadi · 12:34" (`callsEnded` + davomiylik).
  String ended(String duration) =>
      _t("Qo'ng'iroq tugadi · $duration", 'Звонок завершён · $duration', 'Call ended · $duration');

  /// Mikrofonni o'chirish (iPhone'dagi "mute"; belgi — chizilgan mikrofon).
  String get muted => _t('Ovozsiz', 'Без звука', 'Mute');
  String get speaker => _t('Karnay', 'Динамик', 'Speaker');

  /// Quloqchin (Bluetooth) ulanganda "Karnay" o'rnida — bosilsa tanlov oynasi.
  String get audioOut => _t('Ovoz', 'Звук', 'Audio');
  String get video => _t('Video', 'Видео', 'Video');
  String get chat => _t('Chat', 'Чат', 'Chat');

  /// `callsEnd`.
  String get end => _t('Tugatish', 'Завершить', 'End');

  /// Qo'ng'iroqni kichraytirib, ilovadan foydalanish.
  String get minimize => _t('Kichraytirish', 'Свернуть', 'Minimize');

  /// `callsSwitchCam`.
  String get switchCamera => _t('Kamerani almashtirish', 'Сменить камеру', 'Flip camera');

  String get cameraOff => _t("Kamerani o'chirish", 'Выключить камеру', 'Turn camera off');

  // ── Ovoz chiqishi ────────────────────────────────────────────────────────

  String get routeTitle => _t('Ovoz qayerdan chiqsin?', 'Куда выводить звук?', 'Where should the sound play?');
  String get routePhone => _t('Telefon', 'Телефон', 'Phone');
  String get routeSpeaker => _t('Karnay', 'Динамик', 'Speaker');

  // ── Yozib olish ──────────────────────────────────────────────────────────

  /// Tepada qizil nuqta bilan.
  String get recording => _t('Yozib olinmoqda', 'Идёт запись', 'Recording');

  /// Mijozga: advokat yozib olmoqchi (egasi so'ragan oyna).
  String get consentTitle =>
      _t('Advokat suhbatni yozib olmoqchi', 'Адвокат хочет записать разговор', 'The advocate wants to record the call');

  String get consentBody => _t(
    "Yozuv advokatning qurilmasida saqlanadi. Rozi bo'lmasangiz, suhbat yozib olinmaydi.",
    'Запись сохранится на устройстве адвоката. Если вы не согласны, разговор не запишут.',
    "The recording stays on the advocate's device. If you don't agree, the call won't be recorded.",
  );

  String get consentYes => _t('Roziman', 'Согласен', 'I agree');
  String get consentNo => _t('Rozi emasman', 'Не согласен', "I don't agree");

  /// Advokatga: mijoz yozib olishni so'radi (web shartnomasidagi oqim:
  /// `recording-request` → `recording-permission`).
  String get askTitle =>
      _t('Mijoz suhbatni yozib olmoqchi', 'Клиент хочет записать разговор', 'The client wants to record the call');

  String get askBody => _t(
    'Ruxsat bersangiz, yozuv mijozning qurilmasida saqlanadi.',
    'Если разрешите, запись сохранится на устройстве клиента.',
    "If you allow it, the recording stays on the client's device.",
  );

  String get askAllow => _t('Ruxsat berish', 'Разрешить', 'Allow');
  String get askDeny => _t('Rad etish', 'Отклонить', 'Decline');

  /// "Javob kutilmoqda · 0:28".
  String waiting(String left) => _t('Javob kutilmoqda · $left', 'Ждём ответа · $left', 'Waiting for an answer · $left');

  // ── Chat ─────────────────────────────────────────────────────────────────

  String get missed => _t("Javobsiz qo'ng'iroq", 'Пропущенный звонок', 'Missed call');
  String get callBack => _t("Qayta qo'ng'iroq", 'Перезвонить', 'Call back');
  String get today => _t('Bugun', 'Сегодня', 'Today');
  String get composerHint => _t('Xabar yozing…', 'Сообщение…', 'Message…');

  // ── Qo'shimcha holatlar ──────────────────────────────────────────────────

  /// Kichraytirilgan qo'ng'iroq kapsulasi.
  String backToCall(String time) =>
      _t("Qo'ng'iroqqa qaytish · $time", 'Вернуться к звонку · $time', 'Back to call · $time');

  /// Vaqti cheklangan qo'ng'iroqda (Tezkor — 30 daqiqa) qolgan vaqt chipi.
  String timeLeft(String time) => _t('$time qoldi', 'Осталось $time', '$time left');

  // ── "Xabar" (rad etib, qisqa javob) ──────────────────────────────────────

  String get replyTitle => _t('Xabar bilan javob berish', 'Ответить сообщением', 'Reply with a message');
  String get replyHint => _t(
    "Qo'ng'iroq rad etiladi, xabar chatga boradi",
    'Звонок будет отклонён, сообщение уйдёт в чат',
    'The call is declined and the message goes to the chat',
  );
  List<String> get replies => [
    _t('Hozir gaplasha olmayman.', 'Не могу сейчас говорить.', "Can't talk right now."),
    _t("Keyinroq o'zim qo'ng'iroq qilaman.", 'Перезвоню позже.', "I'll call you back later."),
    _t('Chatga yozib qoldiring, iltimos.', 'Напишите, пожалуйста, в чат.', 'Please write in the chat.'),
  ];
  String get replyCustom => _t('Boshqa xabar…', 'Другое сообщение…', 'Other message…');

  /// Qo'ng'iroq paytida ikkinchi qo'ng'iroq.
  String get secondCall => _t("Kiruvchi qo'ng'iroq", 'Входящий звонок', 'Incoming call');

  /// "Qabul qilish" ostida: hozirgi qo'ng'iroq tugaydi.
  String get endsCurrent => _t('hozirgisi tugaydi', 'текущий завершится', 'ends the current call');

  // ── Fon sahifalari (chat) ────────────────────────────────────────────────

  String get chatsTitle => _t('Xabarlar', 'Сообщения', 'Messages');
  String get search => _t('Qidirish', 'Поиск', 'Search');
  String get yesterday => _t('Kecha', 'Вчера', 'Yesterday');

  /// Bo'lib o'tgan qo'ng'iroq davomiyligi: "12 daqiqa".
  String minutes(int n) => _t('$n daqiqa', '$n мин', '$n min');
}
