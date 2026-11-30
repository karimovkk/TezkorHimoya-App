import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Oddiy sozlamalar: til, tema va maxfiy bo'lmagan qurilma holatlari.
/// TOKEN, parol, OTP kod yoki shaxsiy ma'lumot bu yerga YOZILMAYDI.
/// Yagona istisno — davom etayotgan qo'ng'iroq yozuvi ([activeCall]): unda
/// qo'ng'iroq nomi bor, u qo'ng'iroq tugashi bilan o'chiriladi.
class Prefs {
  Prefs(this._p);

  final SharedPreferences _p;

  static Future<Prefs> load() async => Prefs(await SharedPreferences.getInstance());

  static const _locale = 'locale';
  static const _themeMode = 'theme_mode';
  static const _guestAiId = 'guest_ai_client_id';
  static const _guestAiAsked = 'guest_ai_questions';
  static const _pendingConsents = 'pending_consents';
  static const _pendingConsentsOwner = 'pending_consents_owner';
  static const _pendingConsentsSavedAt = 'pending_consents_saved_at';
  static const _activeCall = 'active_call';

  /// [activeCall] da saqlanadigan kalitlar — boshqasi (masalan, LiveKit
  /// tokeni yoki manzili) [setActiveCall] da tashlab yuboriladi.
  static const activeCallKeys = {
    'room_id',
    'call_id',
    'call_type',
    'is_caller',
    'title',
    'started_at',
    'saved_at',
    'user_id',
  };

  /// Ilova tili: `uz` (hozirgi lotin, standart) | `uz_Latn` (yangi lotin
  /// alifbosi) | `uz_Cyrl` | `ru` | `en`; null — tanlanmagan. Eski versiyalar
  /// faqat `uz`/`ru`/`en` yozgan — ular o'zgarishsiz amal qiladi; boshqa
  /// ko'rinishlarni `AppLanguage.fromCode` tushunadi, noma'lumi — `uz`.
  String? get locale => _p.getString(_locale);
  Future<void> setLocale(String code) => _p.setString(_locale, code);

  /// `system` | `light` | `dark`. Standart — yorug' (foydalanuvchi qarori).
  String get themeMode => _p.getString(_themeMode) ?? 'light';
  Future<void> setThemeMode(String mode) => _p.setString(_themeMode, mode);

  /// Mehmon AI suhbati uchun qurilmadagi tasodifiy UUID (token emas).
  String? get guestAiClientId => _p.getString(_guestAiId);
  Future<void> setGuestAiClientId(String id) => _p.setString(_guestAiId, id);

  /// Mehmon bergan AI savollari soni (2 tadan keyin login so'raladi).
  int get guestAiQuestions => _p.getInt(_guestAiAsked) ?? 0;
  Future<void> setGuestAiQuestions(int n) => _p.setInt(_guestAiAsked, n);

  /// Ro'yxatdan o'tishda belgilangan, token paydo bo'lgach yuboriladigan
  /// roziliklar: `"<id>|<version>"`. Server butunlay rad etganlari
  /// `"<id>|<version>|refused"` — ular qayta yuborilmaydi (legal bo'limi).
  List<String> get pendingConsents => _p.getStringList(_pendingConsents) ?? const [];
  Future<void> setPendingConsents(List<String> items) => _p.setStringList(_pendingConsents, items);

  /// Navbat egasi: telefonning oxirgi 9 raqami (to'liq raqam emas). Navbat
  /// faqat shu raqam bilan kirganda yuboriladi.
  String? get pendingConsentsOwner => _p.getString(_pendingConsentsOwner);
  Future<void> setPendingConsentsOwner(String? owner) =>
      owner == null ? _p.remove(_pendingConsentsOwner) : _p.setString(_pendingConsentsOwner, owner);

  /// Navbat saqlangan vaqt (ms). 30 kundan eski navbat tashlanadi.
  int? get pendingConsentsSavedAt => _p.getInt(_pendingConsentsSavedAt);
  Future<void> setPendingConsentsSavedAt(int? ms) =>
      ms == null ? _p.remove(_pendingConsentsSavedAt) : _p.setInt(_pendingConsentsSavedAt, ms);

  /// Davom etayotgan qo'ng'iroq: ilova o'ldirilsa yoki aloqa uzilsa, keyingi
  /// ochilishda qaytishni taklif qilish uchun (web: sessionStorage
  /// `lexgo_active_call`). Shakli: `{room_id, call_id, call_type: audio|video,
  /// is_caller, title, started_at, saved_at, user_id}` — vaqtlar ms (epoch),
  /// `started_at` null bo'lishi mumkin (chaqiruvchi hali kutayotgan edi);
  /// `user_id` — yozuv egasi (boshqa hisobga "qaytasizmi?" taklif qilinmaydi;
  /// hisobdan chiqishda yozuv o'chiriladi).
  /// LiveKit tokeni va manzili YO'Q — qaytishda join-token qayta olinadi.
  /// null — yozuv yo'q yoki buzilgan.
  Map<String, Object?>? get activeCall {
    final raw = _p.getString(_activeCall);
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final out = <String, Object?>{
        for (final e in j.entries)
          if (activeCallKeys.contains(e.key)) e.key as String: e.value,
      };
      final room = out['room_id'];
      final call = out['call_id'];
      if (room is! String || room.isEmpty || call is! String || call.isEmpty) return null;
      return out;
    } on FormatException {
      return null;
    }
  }

  /// Yozuvni saqlaydi: faqat [activeCallKeys] va oddiy qiymatlar (matn, son,
  /// bool, null) — token tasodifan ham yozilmaydi.
  Future<void> setActiveCall(Map<String, Object?> record) {
    final clean = <String, Object?>{
      for (final e in record.entries)
        if (activeCallKeys.contains(e.key) &&
            (e.value == null || e.value is String || e.value is num || e.value is bool))
          e.key: e.value,
    };
    return _p.setString(_activeCall, jsonEncode(clean));
  }

  /// Yozuvni o'chiradi. [callId] berilsa — faqat yozuv shu qo'ng'iroqniki
  /// bo'lsa (yangi qo'ng'iroq yozuvini eskisining yopilishi o'chirmasin).
  Future<void> clearActiveCall({String? callId}) async {
    if (callId != null) {
      final current = activeCall;
      if (current != null && current['call_id'] != callId) return;
    }
    await _p.remove(_activeCall);
  }

  static const _sellerLiveDone = 'seller_live_done';

  /// Advokatning javob muddati Live Activity'si yakunlangan buyurtmalar
  /// (javob berilgan, muddati o'tgan yoki ekran qulfidan surib yopilgan) —
  /// ilova qayta ochilganda orol yana chiqmasin. Faqat egasining id'si va
  /// buyurtma id → javob muddati (ms, 0 — muddatsiz); shaxsiy ma'lumot yo'q.
  /// Boshqa hisob yozgan yoki buzilgan yozuv — bo'sh.
  Map<String, int> sellerLiveDone(String userId) {
    final raw = _p.getString(_sellerLiveDone);
    if (raw == null || raw.isEmpty || userId.isEmpty) return const {};
    try {
      final j = jsonDecode(raw);
      if (j is! Map || j['u'] != userId || j['ids'] is! Map) return const {};
      return {
        for (final e in (j['ids'] as Map).entries)
          if (e.key is String && e.value is int) e.key as String: e.value as int,
      };
    } on FormatException {
      return const {};
    }
  }

  /// [sellerLiveDone] ni almashtiradi (bo'sh — o'chiradi).
  Future<void> setSellerLiveDone(String userId, Map<String, int> done) => done.isEmpty || userId.isEmpty
      ? _p.remove(_sellerLiveDone)
      : _p.setString(_sellerLiveDone, jsonEncode({'u': userId, 'ids': done}));

  static const _callBackground = 'call_background';

  /// Uchrashuvdagi fon effekti (`blur_light`, `blur`, `bg:<fon>`; null — yo'q): keyingi uchrashuvda ham
  /// o'zi qo'llanadi. Faqat effekt nomi — kadr yoki rasm saqlanmaydi.
  String? get callBackground => _p.getString(_callBackground);

  Future<void> setCallBackground(String? id) =>
      id == null ? _p.remove(_callBackground) : _p.setString(_callBackground, id);

  static const _sttJobs = 'stt_jobs';

  /// Matnga o'girishning ketayotgan ishlari (`core/transcripts`): egasining
  /// id'si va har ishning manbasi, id'lari va vaqti. Matn hech qachon yo'q.
  String? get sttJobs => _p.getString(_sttJobs);

  /// [sttJobs] ni almashtiradi (null — o'chiradi).
  Future<void> setSttJobs(String? json) => json == null ? _p.remove(_sttJobs) : _p.setString(_sttJobs, json);

  /// Bosh sahifa tanishtiruvi shu ochilishda ko'rsatildimi. Foydalanuvchi
  /// talabi (2026-11-17): ilova to'liq yopilib qayta ochilganda yana chiqsin —
  /// shuning uchun xotiraga yozilmaydi, faqat ilova ishlab turguncha esda.
  bool _homeTourDone = false;
  bool get homeTourDone => _homeTourDone;
  Future<void> setHomeTourDone() async => _homeTourDone = true;

  static const _tasksIntroSeen = 'tasks_intro_seen';

  /// "Vazifalarim" tanishtiruvini ko'rgan hisoblar (foydalanuvchi id'lari,
  /// oxirgi [_tasksIntroKeep] tasi) — har hisobga bir marta o'zi ochiladi,
  /// keyin faqat "?" tugmasidan. Shaxsiy ma'lumot yo'q.
  bool tasksIntroSeen(String userId) =>
      userId.isNotEmpty && (_p.getStringList(_tasksIntroSeen) ?? const []).contains(userId);

  /// [userId] ni ko'rganlar qatoriga qo'shadi.
  Future<void> setTasksIntroSeen(String userId) async {
    if (userId.isEmpty) return;
    final ids = [...(_p.getStringList(_tasksIntroSeen) ?? const <String>[]).where((id) => id != userId), userId];
    await _p.setStringList(
      _tasksIntroSeen,
      ids.length > _tasksIntroKeep ? ids.sublist(ids.length - _tasksIntroKeep) : ids,
    );
  }

  static const _tasksIntroKeep = 8;

  static const _chatLocalPrefix = 'chat_local_';

  /// Chatlarning shu telefondagi sozlamalari (qadalgan, ovozsiz, arxiv, "faqat o'zimda"
  /// o'chirilgan xabarlar) — hisob bo'yicha JSON; xabar matni yo'q, faqat id'lar.
  /// Backend sinxroni kelguncha (`TEZKOR_HIMOYA_BACKEND_CHAT_PUSH_2026_11_26.md`, 4–5).
  String? chatLocal(String userId) => userId.isEmpty ? null : _p.getString('$_chatLocalPrefix$userId');

  Future<void> setChatLocal(String userId, String json) async {
    if (userId.isEmpty) return;
    await _p.setString('$_chatLocalPrefix$userId', json);
  }

  static const _resumableUploads = 'workspace_resumable_uploads';

  /// Tugallanmagan bo'laklab yuklashlar (MD 2026-11-26 §15): kalit (fayl xeshi, hajmi, papka) → `upload_id` va
  /// muddati, JSON. Fayl mazmuni va nomi saqlanmaydi.
  String? get resumableUploads => _p.getString(_resumableUploads);

  Future<void> setResumableUploads(String? json) =>
      json == null ? _p.remove(_resumableUploads) : _p.setString(_resumableUploads, json);
}
