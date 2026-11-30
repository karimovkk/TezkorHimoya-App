import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyph.dart';
import 'package:tezkor_himoya_app/core/theme/state_shape.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// Holat belgilari jadvali (2026-11-19, foydalanuvchi talabi: bo'sh/xato
/// holatdagi belgi fonsiz, qalin, bir rangli va ma'nosiga mos harakatli):
/// `IconBadge` ga berilgan belgi → chiziladigan rasm va harakat.
///
/// Rasmlar — ilovaning o'z bir rangli belgilari (`assets/images/glyphs/`,
/// `services/`, `statuses/`; ChatGPT'da "Xizmatlar" uslubida yasalgan).
/// Rasmi yo'q yoki harakati rasmga sig'maydiganlari kod bilan chiziladi
/// ([StateShape]: lupa, "×" va "✓" doira, soat, kalit). Jadvalda yo'q belgi:
/// [AppGlyphs] rasmi, bo'lmasa o'zi — standart [StateMotion.float] harakati bilan.
///
/// Yangi holat belgisi qo'shilsa — shu yerga (test `lib/` dagi hamma
/// holat belgilari jadvalda borligini tekshiradi).
abstract final class StateGlyphs {
  static String _g(String name) => 'assets/images/glyphs/$name.png';
  static String _s(String name) => 'assets/images/services/$name.png';

  static String _key(IconData icon) => '${icon.fontFamily}:${icon.codePoint}';

  /// [icon] ning holat belgisi; [motion] berilsa — o'sha harakat bilan.
  static StateGlyph of(IconData icon, {StateMotion? motion}) {
    final glyph = _byKey[_key(icon)] ?? _fallback(icon);
    return motion == null ? glyph : glyph.withMotion(motion);
  }

  /// [icon] jadvalda alohida yozilganmi (testlar uchun).
  static bool has(IconData icon) => _byKey.containsKey(_key(icon));

  /// Jadvaldagi hamma yozuvlar (testlar va ko'rinish uchun).
  static List<(IconData, StateGlyph)> get entries => List.unmodifiable(_pairs);

  /// Jadvaldagi hamma rasm yo'llari (testlar uchun: mavjud va foni shaffof).
  static Set<String> get assets => {for (final (_, g) in _pairs) ?g.asset};

  static StateGlyph _fallback(IconData icon) {
    final png = AppGlyphs.of(icon);
    assert(() {
      // Ishlab chiqishda ogohlantirish (bir marta): ingichka Phosphor belgi
      // qalin belgilar orasida ajralib qoladi — jadvalga qo'shing.
      if (png == null && _warned.add(_key(icon))) {
        debugPrint(
          'StateGlyphs: ${_key(icon)} jadvalda ham, AppGlyphs da ham yo\'q — StateGlyphs._pairs ga qo\'shing.',
        );
      }
      return true;
    }());
    return png != null ? StateGlyph.asset(png, StateMotion.float) : StateGlyph.icon(icon, StateMotion.float);
  }

  static final _warned = <String>{};

  static final Map<String, StateGlyph> _byKey = {for (final (icon, glyph) in _pairs) _key(icon): glyph};

  // Juda keng yoki yassi rasmlar (karta 160×110, qo'l siqish 160×103 …) va
  // chetida bo'sh joyi bor "Xizmatlar" rasmlari (240×192) — biroz kattaroq.
  static const _wide = 1.1;
  static const _service = 1.12;

  // Rasmning bo'yalgan qismi (belgi qutisida; test PNG'dan tekshiradi) —
  // ostida bo'sh joy bor: sakrashdagi chang oyoq ostiga tushsin.
  static const _groupInk = Rect.fromLTRB(0, 0.175, 0.994, 0.825);
  static const _familyInk = Rect.fromLTRB(0.092, 0.1, 0.908, 0.9);
  static const _trafficInk = Rect.fromLTRB(0.021, 0.167, 0.979, 0.833);

  static final List<(IconData, StateGlyph)> _pairs = [
    // Qidiruv — rasmi yo'q, kod bilan chiziladigan lupa (foydalanuvchi namunasi).
    for (final i in [AppIcons.duoSearch, AppIcons.search])
      (i, const StateGlyph.shape(StateShape.magnifier, StateMotion.search, pivot: StateShape.lensPivot)),

    // Bo'sh va xato holatlar.
    for (final i in [AppIcons.duoEmpty, AppIcons.inbox]) (i, StateGlyph.asset(_g('inbox'), StateMotion.float)),
    for (final i in [AppIcons.duoOffline, AppIcons.offline])
      (i, const StateGlyph.shape(StateShape.wifiOff, StateMotion.offline)),
    for (final i in [AppIcons.duoWarning, AppIcons.warning, AppIcons.error])
      (i, StateGlyph.asset(_g('warning'), StateMotion.shake)),
    for (final i in [AppIcons.cancel, AppIcons.cancelFill])
      (i, const StateGlyph.shape(StateShape.xCircle, StateMotion.shake, boost: 0.94)),

    // Baho va yutuq — uchqunlar.
    for (final i in [AppIcons.duoStar, AppIcons.star, AppIcons.starFill])
      (i, StateGlyph.asset(_g('star'), StateMotion.twinkle)),
    for (final i in [AppIcons.duoTrophy, AppIcons.trophy]) (i, StateGlyph.asset(_g('trophy'), StateMotion.twinkle)),
    for (final i in [AppIcons.duoCertificate, AppIcons.certificate])
      (i, StateGlyph.asset(_g('certificate'), StateMotion.twinkle)),
    (AppIcons.medal, StateGlyph.asset(_g('medal'), StateMotion.twinkle)),
    (AppIcons.duoAi, StateGlyph.asset(_g('ai'), StateMotion.twinkle)),
    (AppIcons.duoLightbulb, StateGlyph.asset(_g('lightbulb'), StateMotion.twinkle)),

    // Qulf va kalit.
    for (final i in [AppIcons.duoLock, AppIcons.duoLockKey, AppIcons.lock])
      (i, StateGlyph.asset(_g('lock'), StateMotion.lock)),
    (AppIcons.duoKey, const StateGlyph.shape(StateShape.key, StateMotion.turn, axis: math.pi * 40 / 180)),

    // Bildirishnoma va e'lon.
    for (final i in [AppIcons.duoBell, AppIcons.notifications])
      (i, StateGlyph.asset(_g('notifications'), StateMotion.ring)),
    (AppIcons.duoMegaphone, StateGlyph.asset(_g('campaign'), StateMotion.float)),

    // Xabarlar: "yozmoqda…" (duoChatText va duoSms — bitta kod nuqtasi).
    for (final i in [AppIcons.duoChats, AppIcons.chat, AppIcons.chatText])
      (i, StateGlyph.asset(_g('chat'), StateMotion.typing)),
    for (final i in [AppIcons.duoChatText, AppIcons.duoSms, AppIcons.sms, AppIcons.channelSms])
      (i, StateGlyph.asset(_g('sms'), StateMotion.typing)),
    // Telegram (duoTelegram va duoGateway — bitta kod nuqtasi).
    for (final i in [AppIcons.duoTelegram, AppIcons.duoGateway, AppIcons.send, AppIcons.telegram])
      (i, StateGlyph.asset(_g('send'), StateMotion.send)),
    for (final i in [AppIcons.duoMobile, AppIcons.smartphone])
      (i, StateGlyph.asset(_g('smartphone'), StateMotion.buzz)),
    // Qo'ng'iroq tugagan (kulrang) — trubka, sokin suzadi. Phosphor belgisi
    // o'z qutisida ~80 % — rasmlar bilan bir xil "og'irlikda" bo'lsin.
    (AppIcons.duoPhone, const StateGlyph.icon(AppIcons.callFill, StateMotion.float, boost: 1.2)),

    // Tasdiq.
    for (final i in [AppIcons.duoShieldCheck, AppIcons.duoShield, AppIcons.shieldCheck])
      (i, StateGlyph.asset(_g('shield_check'), StateMotion.pop)),
    // Doira ichida o'yilgan "✓" — kod bilan (`SuccessBadge` ham aynan shu shakl).
    for (final i in [AppIcons.duoSealCheck, AppIcons.duoCheckCircle, AppIcons.sealCheckFill, AppIcons.success])
      (i, const StateGlyph.shape(StateShape.checkCircle, StateMotion.pop)),

    // Vaqt.
    for (final i in [AppIcons.duoHourglass, AppIcons.hourglass])
      (i, StateGlyph.asset(_g('hourglass'), StateMotion.flip)),
    // Soat — kod bilan (rasmdagi halqa pastdan kesilgan edi): o'zi joyida,
    // millari "chiq-chiq" yuradi.
    for (final i in [AppIcons.duoClock, AppIcons.schedule])
      (i, const StateGlyph.shape(StateShape.clock, StateMotion.tick, spin: 0)),
    (AppIcons.history, StateGlyph.asset(_g('history'), StateMotion.tick)),
    for (final i in [AppIcons.duoCalendar, AppIcons.calendar])
      (i, StateGlyph.asset(_g('calendar'), StateMotion.calendar)),

    // Hujjatlar.
    for (final i in [AppIcons.duoDocument, AppIcons.document, AppIcons.file])
      (i, StateGlyph.asset(_g('document'), StateMotion.float)),
    // Buyurtmalar (bo'sh ro'yxat) — bosh sahifadagi "Buyurtmalar" kartasi belgisi.
    for (final i in [AppIcons.checklist, AppIcons.ordersNav])
      (i, StateGlyph.asset(_s('orders'), StateMotion.float, boost: _service)),
    for (final i in [AppIcons.duoFolder, AppIcons.folder])
      (i, StateGlyph.asset(_s('my_documents'), StateMotion.float, boost: _service)),
    (AppIcons.duoScroll, StateGlyph.asset(_g('policy'), StateMotion.float)),

    // Huquq: tarozi asosida turib, yengil "tortadi" (±4°) — tepasidan osilgan
    // mayatnikdek ag'darilib ketayotgandek ko'rinmasin.
    for (final i in [AppIcons.duoScales, AppIcons.scales])
      (i, StateGlyph.asset(_g('scales'), StateMotion.swing, pivot: const Offset(0.5, 0.97), spin: 0.3)),
    (AppIcons.duoGavel, StateGlyph.asset(_g('gavel'), StateMotion.float)),

    // Odamlar.
    for (final i in [AppIcons.duoUser, AppIcons.person]) (i, StateGlyph.asset(_g('person'), StateMotion.hop)),
    (AppIcons.personAdd, StateGlyph.asset(_g('person_add'), StateMotion.hop)),
    for (final i in [AppIcons.duoUsers, AppIcons.group])
      (i, StateGlyph.asset(_g('group'), StateMotion.hop, boost: _wide, ink: _groupInk)),
    for (final i in [AppIcons.duoFamily, AppIcons.family])
      (i, StateGlyph.asset(_s('family'), StateMotion.hop, boost: _service, ink: _familyInk)),
    for (final i in [AppIcons.duoBriefcase, AppIcons.duoBriefcaseMetal])
      (i, StateGlyph.asset(_g('briefcase'), StateMotion.hop)),
    (AppIcons.duoRobot, StateGlyph.asset(_g('bot'), StateMotion.hop)),
    for (final i in [AppIcons.duoSupport, AppIcons.support]) (i, StateGlyph.asset(_g('support'), StateMotion.listen)),

    // Tezkor yordam.
    for (final i in [AppIcons.duoBolt, AppIcons.bolt]) (i, StateGlyph.asset(_g('bolt'), StateMotion.zap)),
    for (final i in [AppIcons.duoSiren, AppIcons.sos]) (i, StateGlyph.asset(_g('sos'), StateMotion.alarm)),
    (AppIcons.duoCar, StateGlyph.asset(_s('traffic'), StateMotion.hop, boost: _service, ink: _trafficInk)),
    (AppIcons.duoVideo, StateGlyph.asset(_g('video'), StateMotion.float)),

    // Kelishuv.
    for (final i in [AppIcons.duoHandshake, AppIcons.handshake])
      (i, StateGlyph.asset(_g('handshake'), StateMotion.handshake, boost: _wide)),
    // Yorliq ipidan (o'ng yuqoridagi teshik) osilib tebranadi.
    (AppIcons.duoTag, StateGlyph.asset(_g('tag'), StateMotion.swing, pivot: const Offset(0.84, 0.16))),

    // Joylar va qurilmalar.
    (AppIcons.duoDevices, StateGlyph.asset(_g('devices'), StateMotion.float)),
    for (final i in [AppIcons.duoDesktop, AppIcons.computer]) (i, StateGlyph.asset(_g('computer'), StateMotion.float)),
    for (final i in [AppIcons.duoBuildings, AppIcons.organization])
      (i, StateGlyph.asset(_g('organization'), StateMotion.float)),
    (AppIcons.duoHouse, StateGlyph.asset(_g('home'), StateMotion.float)),
    (AppIcons.duoBank, StateGlyph.asset(_g('bank'), StateMotion.float)),
    // Huquqiy yo'nalish belgilari (qarz undirish, soliq, davlat organlari).
    for (final i in [AppIcons.duoWallet, AppIcons.duoCard]) (i, StateGlyph.asset(_g('bank'), StateMotion.float)),
    (AppIcons.duoGlobe, StateGlyph.asset(_g('language'), StateMotion.float)),
    (AppIcons.duoIdCard, const StateGlyph.icon(AppIcons.idCardFill, StateMotion.float, boost: 1.12)),
    // Qo'ng'iroqdan chiqarish (ishtirokchilar oynasi, 2026-11-23): rasmi yo'q —
    // to'ldirilgan Phosphor (ingichkasi qalin belgilar orasida ajralib qolardi).
    (AppIcons.personOff, const StateGlyph.icon(AppIcons.personOffFill, StateMotion.float, boost: 1.12)),
    (AppIcons.store, StateGlyph.asset(_g('store'), StateMotion.float)),
  ];
}
