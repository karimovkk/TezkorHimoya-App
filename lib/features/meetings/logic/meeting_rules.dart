import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';

/// «Uchrashuvlar» sahifasidagi kapsula filtri.
enum MeetingFilter { active, scheduled, past }

/// Karta holati (web `MeetingLauncher.mineRow` + `joinState`).
enum MeetingState {
  /// Davom etmoqda.
  live,

  /// Rejalashtirilgan, vaqti hali kelmagan — «HH:MM da ochiladi».
  opensLater,

  /// Vaqti keldi yoki faol, lekin backend `can_start_now: false` dedi.
  closedNow,

  /// Rejalashtirilgan, vaqti keldi — qo'shilish mumkin.
  ready,

  /// Tugagan (davomiyligi bilan).
  ended,

  /// Bekor qilingan.
  cancelled,

  /// Muddati o'tgan.
  expired,

  /// Taklif qilingan edim, qo'shilmadim — tugadi.
  missed,
}

/// Qo'ng'iroqlar tarixidagi tur (telefon jurnali kabi).
enum CallLogKind {
  /// Men boshlaganman.
  outgoing,

  /// Menga kelgan, qo'shildim.
  answered,

  /// Rad etdim.
  declined,

  /// Javob bermadim.
  missed,

  /// Hozir davom etmoqda (qo'shilish mumkin bo'lsa — qo'shiladi).
  live,
}

/// Qo'shilish tugmasi holati: [show] — tugma bormi, [ok] — bosiladimi,
/// [state] — nofaol bo'lsa sababi ([MeetingState.opensLater] yoki
/// [MeetingState.closedNow]).
typedef MeetingJoin = ({bool show, bool ok, MeetingState state});

/// Uchrashuvlar qoidalari — sof funksiyalar (vaqt va "men" tashqaridan).
///
/// Web: `MeetingLauncher.tsx` (`LIVE`, `OUT`, `joinState`, `mineRow`,
/// guruhlar), `IncomingCallWatcher.tsx` 291-317 (qaytish kartasi).
abstract final class MeetingRules {
  /// Qo'shilish mumkin bo'lgan uchrashuv holatlari.
  static const live = {'active', 'scheduled'};

  /// Mendan chiqib ketgan (rad etdim, chiqarildim) — «Uchrashuvlar»da
  /// ko'rsatilmaydi (tarixda — bor).
  static const out = {'removed', 'kicked', 'declined'};

  /// Tugagan uchrashuv holatlari (tarixda "javob bermadim" uchun).
  static const over = {'ended', 'cancelled', 'expired', 'completed', 'missed'};

  /// Rejalashtirilgan uchrashuvni qayta o'qish oynasi (web `RECHECK_WINDOW`).
  static const recheckWindow = Duration(hours: 24);

  /// Boshlanish vaqtidan keyin qayta o'qish (web `RECHECK_DELAY`).
  static const recheckDelay = Duration(milliseconds: 1500);

  /// `call.*` hodisasidan keyin qayta o'qish (web 400 ms).
  static const eventDelay = Duration(milliseconds: 400);

  static bool mine(MeetingItem m, String me) => me.isNotEmpty && m.callerUserId == me;

  /// «Uchrashuvlar» ro'yxatida ko'rinadimi (rad etgan va chiqarilganlarim — yo'q).
  static bool visible(MeetingItem m) => !out.contains(m.status);

  static MeetingFilter groupOf(MeetingItem m) => switch (m.callStatus) {
    'active' => MeetingFilter.active,
    'scheduled' => MeetingFilter.scheduled,
    _ => MeetingFilter.past,
  };

  /// [filter] guruhi, tartib bilan: faol — yangisi oldin, rejalashtirilgan —
  /// yaqinidan, o'tgan — eng yangisi oldin.
  static List<MeetingItem> group(List<MeetingItem> all, MeetingFilter filter) {
    final list = [
      for (final m in all)
        if (visible(m) && groupOf(m) == filter) m,
    ];
    int newestFirst(MeetingItem a, MeetingItem b) => _at(b).compareTo(_at(a));
    switch (filter) {
      case MeetingFilter.active:
        list.sort(newestFirst);
      case MeetingFilter.scheduled:
        list.sort((a, b) => _startMs(a).compareTo(_startMs(b)));
      case MeetingFilter.past:
        list.sort(newestFirst);
    }
    return list;
  }

  static int _startMs(MeetingItem m) => m.startedAt?.millisecondsSinceEpoch ?? (1 << 52);

  static DateTime _at(MeetingItem m) =>
      m.endedAt ?? m.startedAt ?? m.autoEndAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  /// Boshlanish vaqti hali kelmaganmi (daqiqa aniqligida — web kabi).
  static bool _startsLater(MeetingItem m, DateTime now) {
    final at = m.startedAt;
    if (at == null) return false;
    return at.millisecondsSinceEpoch ~/ 60000 > now.millisecondsSinceEpoch ~/ 60000;
  }

  /// Qo'shilish tugmasi (web `joinState`).
  static MeetingJoin join(MeetingItem m, DateTime now) {
    if (!live.contains(m.callStatus) || out.contains(m.status)) {
      return (show: false, ok: false, state: stateOf(m, now));
    }
    if (m.callStatus == 'scheduled' && _startsLater(m, now)) {
      return (show: true, ok: false, state: MeetingState.opensLater);
    }
    if (m.canStartNow == false) return (show: true, ok: false, state: MeetingState.closedNow);
    return (show: true, ok: true, state: m.callStatus == 'active' ? MeetingState.live : MeetingState.ready);
  }

  /// Karta holati: Faol / «HH:MM da ochiladi» / Hozir qo'shilib bo'lmaydi /
  /// Tugagan · davomiylik / Bekor / Muddati o'tgan / Javobsiz.
  static MeetingState stateOf(MeetingItem m, DateTime now) {
    switch (m.callStatus) {
      case 'active':
        return m.canStartNow == false ? MeetingState.closedNow : MeetingState.live;
      case 'scheduled':
        if (_startsLater(m, now)) return MeetingState.opensLater;
        return m.canStartNow == false ? MeetingState.closedNow : MeetingState.ready;
      case 'cancelled':
        return MeetingState.cancelled;
      case 'expired':
        return MeetingState.expired;
    }
    // Taklif qilingan edim, hech qo'shilmadim — uchrashuv tugadi.
    if (m.status == 'invited') return MeetingState.missed;
    return MeetingState.ended;
  }

  /// Tugmada «Qayta kirish» (avval qo'shilganman yoki o'zim boshlagan uchrashuv
  /// hozir faol) yoki «Qo'shilish» (rejalashtirilganini tashkilotchi ham "qo'shilib" ochadi).
  static bool rejoin(MeetingItem m, String me) =>
      m.status == 'joined' || m.status == 'left' || (mine(m, me) && m.callStatus == 'active');

  /// Rejalashtirilganlardan eng yaqin boshlanishi — [recheckWindow] ichida
  /// bo'lsa, shu paytdan [recheckDelay] keyin ro'yxat qayta o'qiladi
  /// (rejalashtirilgan uchrashuv faol bo'ladi). null — kerak emas.
  static DateTime? nextRecheck(List<MeetingItem> all, DateTime now) {
    DateTime? next;
    for (final m in all) {
      if (m.callStatus != 'scheduled' || !visible(m)) continue;
      final at = m.startedAt;
      if (at == null || at.isBefore(now)) continue;
      if (next == null || at.isBefore(next)) next = at;
    }
    if (next == null || next.difference(now) > recheckWindow) return null;
    return next.add(recheckDelay);
  }

  /// «Uchrashuv davom etmoqda — qaytasizmi?»: faol uchrashuv, men qatnashgan
  /// va chiqib ketganman (`left`) yoki ilova yopilib qolgan qo'ng'iroq
  /// yozuvi ([recordCallId]) shu uchrashuvniki va men hali `joined`. Hozir
  /// shu qo'ng'iroqda bo'lsam ([currentCallId]) — yo'q.
  static MeetingItem? resumable(List<MeetingItem> all, {String? currentCallId, String? recordCallId}) {
    for (final m in group(all, MeetingFilter.active)) {
      if (m.callId == currentCallId) continue;
      if (m.canStartNow == false) continue;
      if (m.status == 'left' || (m.status == 'joined' && m.callId == recordCallId)) return m;
    }
    return null;
  }

  /// Qo'ng'iroqlar tarixidagi tur: hozir davom etayotgani (men undan chiqib
  /// ketmagan bo'lsam) — «Davom etmoqda», qolgani — yo'nalish bo'yicha.
  static CallLogKind logKind(MeetingItem m, String me) {
    if (m.callStatus == 'active' && !out.contains(m.status)) return CallLogKind.live;
    if (mine(m, me)) return CallLogKind.outgoing;
    switch (m.status) {
      case 'declined':
        return CallLogKind.declined;
      case 'joined':
      case 'left':
      case 'removed':
      case 'kicked':
        return CallLogKind.answered;
    }
    return CallLogKind.missed;
  }

  /// Tarix: bo'lib o'tgan va davom etayotgan qo'ng'iroqlar (rad etilgan va
  /// chiqarilganlari ham), eng yangisi oldin; hali boshlanmagan
  /// rejalashtirilganlari — yo'q (ular «Uchrashuvlar»da).
  static List<MeetingItem> history(List<MeetingItem> all) {
    final list = [
      for (final m in all)
        if (m.callStatus != 'scheduled') m,
    ];
    list.sort((a, b) => _at(b).compareTo(_at(a)));
    return list;
  }

  /// Avtomatik nom (nom yozilmasa): «{ism} bilan video uchrashuv», «{ism} va
  /// yana {n} kishi bilan …», ism noma'lum — «Video uchrashuv». Matnlar
  /// [text] dan (tarjima) — mantiq tilga bog'liq emas.
  static String autoTitle(
    List<String> names, {
    required String Function(String name) one,
    required String Function(String name, int more) many,
    required String none,
  }) {
    if (names.isEmpty) return none;
    final first = names.first.trim();
    if (first.isEmpty) return none;
    return names.length > 1 ? many(first, names.length - 1) : one(first);
  }
}
