import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';

/// Live Activity turi (iOS: Dynamic Island va ekran qulfi). Native nomlar
/// `ios/TezkorLiveActivity/TezkorActivityAttributes.swift` bilan bir xil.
enum LiveKind {
  /// Mijozning Tezkor advokat so'rovi.
  urgent,

  /// Davom etayotgan audio/video qo'ng'iroq. Vaqti cheklangan uchrashuvda —
  /// teskari sanoq ([LiveContent.endsAt], "qoldi"), pauzada qotadi
  /// ([LiveContent.pausedAt]); ilova yangilamay qo'ysa (`staleAt`) —
  /// "Aloqa uzildi" ([LiveHeader.staleText]).
  call,

  /// Advokat/yuristning buyurtmaga javob berish muddati ([DeadlineLivePhase]).
  deadline,

  /// Yordam murojaati (operator bilan suhbat).
  support,

  /// Mijoz buyurtmasi: mutaxassis javobini kutish, ish bosqichlari, baholash
  /// ([OrderLivePhase]).
  order,

  /// Advokat/yuristga biriktirilgan Tezkor advokat so'rovi: uchrashuv vaqti,
  /// mijoz xonada ([DutyLivePhase]).
  duty,

  /// Advokat/yuristning ishni topshirish muddati ([DeliveryLivePhase]).
  delivery,
}

/// `LiveKind.deadline` bosqichlari. `waiting` — halqa ([LiveContent.startedAt]
/// — oyna boshi, [LiveContent.endsAt] — muddat; ko'k), qolganlari — yakun:
/// native belgi va rang shundan (qabul — ko'k ✓, rad/boshqasi oldi — kulrang,
/// muddat o'tdi — qizil). Sarlavha — yakun sababi.
abstract final class DeadlineLivePhase {
  static const waiting = 'waiting';

  /// Javob berildi (sababi aniq emas).
  static const answered = 'answered';
  static const accepted = 'accepted';
  static const declined = 'declined';

  /// Boshqa mutaxassis oldi.
  static const taken = 'taken';

  /// Boshqa mutaxassisga o'tkazildi.
  static const reassigned = 'reassigned';
  static const expired = 'expired';
}

/// `LiveKind.order` (mijoz) bosqichlari. Sanoqli bosqichlarda (`awaiting`,
/// `choose`, `working`, `rate`) [LiveContent.startedAt]..[LiveContent.endsAt]
/// — halqa; muddat o'tsa (`staleAt`) [LiveHeader.staleText] chiqadi (ko'k —
/// mijozning aybi emas).
abstract final class OrderLivePhase {
  /// To'langan, mutaxassis qabul qilishi kutilmoqda (`acceptance_deadline_at`).
  static const awaiting = 'awaiting';
  static const accepted = 'accepted';

  /// Davomini tanlash kerak (`resolution.offer.deadline_at`).
  static const choose = 'choose';
  static const working = 'working';

  /// Natija tekshirilmoqda.
  static const review = 'review';

  /// Baholash oynasi.
  static const rate = 'rate';
  static const done = 'done';
  static const cancelled = 'cancelled';
}

/// `LiveKind.duty` (advokat Tezkor so'rovi) bosqichlari.
abstract final class DutyLivePhase {
  /// Uchrashuvgacha sanoq; vaqti kelsa — [LiveHeader.staleText]
  /// ("Uchrashuv vaqti keldi"), tugma qoladi.
  static const scheduled = 'scheduled';

  /// Mijoz xonada kutmoqda ([LiveContent.startedAt] dan beri).
  static const waiting = 'waiting';
  static const live = 'live';
  static const done = 'done';
  static const cancelled = 'cancelled';
}

/// `LiveKind.delivery` (topshirish muddati) bosqichlari.
abstract final class DeliveryLivePhase {
  /// Muddatgacha sanoq; o'tsa (`staleAt`) — qizil [LiveHeader.staleText].
  static const working = 'working';
  static const overdue = 'overdue';
  static const delivered = 'delivered';
  static const cancelled = 'cancelled';
}

/// Kengaygan orol va ekran qulfidagi tugma: bosilganda ilovaning shu
/// sahifasi ochiladi (`tezkorhimoya://live?route=`). [route] — Live Activity
/// sahifasi ([isLiveRoute]: ruxsat etilgan prefiks va bitta ID, so'rovsiz),
/// aks holda tugma chizilmaydi.
class LiveAction {
  const LiveAction({required this.label, required this.route});

  final String label;
  final String route;

  /// Native'ga boradimi: nomi bor va sahifa ruxsat etilgan.
  bool get allowed => label.trim().isNotEmpty && isLiveRoute(route);

  Map<String, Object?> toMap() => {'label': label, 'route': route};
}

/// Live Activity'ning o'zgarmas qismi: ochilganda bir marta beriladi.
class LiveHeader {
  const LiveHeader({
    required this.kind,
    required this.refId,
    required this.appName,
    required this.headline,
    this.steps = const [],
    this.route = '',
    this.staleText = '',
    this.actions = const [],
  });

  /// Tugmalar ko'pi bilan shuncha (Apple: kengaygan orol va ekran qulfida
  /// joy kam).
  static const maxActions = 2;

  final LiveKind kind;

  /// Yozuv id'si (so'rov, qo'ng'iroq, buyurtma, murojaat).
  final String refId;

  /// "Tezkor Himoya".
  final String appName;

  /// Tur nomi ("Tezkor advokat").
  final String headline;

  /// Qadamlar nomlari (bo'sh — qadamlar chizig'i yo'q).
  final List<String> steps;

  /// Bosilganda ochiladigan sahifa (`Routes` dan), bo'sh — ilova qayerda
  /// bo'lsa o'sha joyda ochiladi.
  final String route;

  /// Muddat o'tganda (`staleAt` yoki teskari sanoq tugaganda) ilova
  /// yangilamasa ham ko'rinadigan sarlavha ("Javob muddati tugadi",
  /// "Uchrashuv vaqti keldi", "Qo'ng'iroq uzildi").
  final String staleText;

  /// Tugmalar: birinchisi — asosiy (o'ng chetda, to'q). Ruxsat etilmagan
  /// sahifali va [maxActions] dan ortig'i yuborilmaydi; yakuniy holatda va
  /// javob muddati o'tganda native chizmaydi.
  final List<LiveAction> actions;

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'refId': refId,
    'appName': appName,
    'headline': headline,
    'steps': steps,
    'route': route,
    'staleText': staleText,
    'actions': [for (final a in actions.where((a) => a.allowed).take(maxActions)) a.toMap()],
  };
}

/// Live Activity holati. Matnlar tayyor — tarjima qilingan holda beriladi.
class LiveContent {
  const LiveContent({
    required this.phase,
    required this.title,
    this.subtitle = '',
    this.badge = '',
    this.person = '',
    this.startedAt,
    this.endsAt,
    this.step = -1,
    this.muted = false,
    this.video = false,
    this.count = 0,
    this.timerLabel = '',
    this.countLabel = '',
    this.pausedAt,
  });

  /// Holat kaliti (dizayn shunga qarab tanlanadi, `TezkorActivityAttributes`;
  /// yangi turlarda — [OrderLivePhase] va h.k.).
  final String phase;
  final String title;
  final String subtitle;

  /// Qisqa yorliq (taymer bo'lmaganda).
  final String badge;

  /// Ism — bosh harflari ko'rsatiladi.
  final String person;

  /// O'sib boruvchi taymer boshi; teskari sanoqda — oyna boshi (halqa shu
  /// oraliqda kamayadi).
  final DateTime? startedAt;

  /// Teskari sanoq oxiri.
  final DateTime? endsAt;

  /// Joriy qadam (0 dan), -1 — yo'q.
  final int step;
  final bool muted;
  final bool video;

  /// Yordamda — o'qilmagan javoblar soni; `deadline`, `order`, `duty`,
  /// `delivery` da — yana nechtasi kutmoqda (orolda "+N").
  final int count;

  /// Taymer ostidagi izoh.
  final String timerLabel;

  /// [count] yozuvi ekran qulfi va kengaygan orolda ("+2 buyurtma"); bo'sh —
  /// "+N". Ixcham orolda doim "+N".
  final String countLabel;

  /// Sanoq to'xtatilgan payt (pauza): taymer va halqa shu paytda qotadi.
  final DateTime? pausedAt;

  Map<String, Object?> toMap() => {
    'phase': phase,
    'title': title,
    'subtitle': subtitle,
    'badge': badge,
    'person': person,
    'startedAt': startedAt?.millisecondsSinceEpoch,
    'endsAt': endsAt?.millisecondsSinceEpoch,
    'step': step,
    'muted': muted,
    'video': video,
    'count': count,
    'timerLabel': timerLabel,
    'countLabel': countLabel,
    'pausedAt': pausedAt?.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is LiveContent &&
      other.phase == phase &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.badge == badge &&
      other.person == person &&
      other.startedAt == startedAt &&
      other.endsAt == endsAt &&
      other.step == step &&
      other.muted == muted &&
      other.video == video &&
      other.count == count &&
      other.timerLabel == timerLabel &&
      other.countLabel == countLabel &&
      other.pausedAt == pausedAt;

  @override
  int get hashCode => Object.hash(
    phase,
    title,
    subtitle,
    badge,
    person,
    startedAt,
    endsAt,
    step,
    muted,
    video,
    count,
    timerLabel,
    countLabel,
    pausedAt,
  );
}

/// Yangilanishda e'tibor tortish: orol bir lahza kattalashadi, ekran qulfi
/// yonadi (sarlavha va matn Apple Watch'da ko'rinadi). Rejalashtirilgan
/// ochilishda ham shu ko'rsatiladi.
class LiveAlert {
  const LiveAlert({required this.title, required this.body});

  final String title;
  final String body;

  Map<String, Object?> toMap() => {'title': title, 'body': body};
}

/// Foydalanuvchi bosgan Live Activity (yoki undagi tugma).
class LiveOpen {
  const LiveOpen({required this.kind, required this.refId, required this.route});

  final LiveKind? kind;
  final String refId;
  final String route;
}

/// Live Activity ochilmadi/yangilanmadi — sababi ([LiveActivityService.lastError]).
enum LiveError {
  /// Ilova fonda: iOS yangi Live Activity'ni faqat old fonda ochadi — ilova
  /// qaytganda qayta urinish kerak.
  visibility,

  /// Foydalanuvchi sozlamada o'chirgan — `enablementChanges` da `true`
  /// kelguncha urinmaslik.
  denied,

  /// Tizim chegarasi (bir vaqtda juda ko'p, rejalashtirilganlar ham
  /// hisoblanadi) — pastroq ustuvorlikdagisini yopib, qayta urinish.
  limit,

  /// Yangilanadigan Live Activity yo'q: foydalanuvchi surib yopgan yoki
  /// tizim tugatgan — qayta ochilmaydi.
  gone,

  /// Qurilma yoki iOS versiyasi qo'llamaydi (Android, iOS < 16.2;
  /// rejalashtirish — iOS < 26).
  unsupported,

  /// Boshqa sabab.
  other;

  static LiveError? parse(Object? raw) {
    for (final e in values) {
      if (e.name == raw) return e;
    }
    return raw == null ? null : other;
  }
}

/// Ochiq Live Activity holati.
enum LiveActivityState {
  /// Ko'rinib turibdi.
  active,

  /// Muddati o'tgan (`staleAt`), lekin hali ko'rinadi.
  stale,

  /// Rejalashtirilgan (iOS 26+), hali boshlanmagan — ko'rinmaydi, lekin
  /// tizim chegarasiga kiradi.
  pending;

  static LiveActivityState? parse(Object? raw) {
    for (final s in values) {
      if (s.name == raw) return s;
    }
    return null;
  }
}

/// Ochiq (yoki rejalashtirilgan) Live Activity.
class LiveActivityInfo {
  const LiveActivityInfo({required this.kind, required this.refId, required this.state});

  final LiveKind kind;
  final String refId;
  final LiveActivityState state;

  @override
  bool operator ==(Object other) =>
      other is LiveActivityInfo && other.kind == kind && other.refId == refId && other.state == state;

  @override
  int get hashCode => Object.hash(kind, refId, state);

  @override
  String toString() => 'LiveActivityInfo(${kind.name}:$refId, ${state.name})';
}
