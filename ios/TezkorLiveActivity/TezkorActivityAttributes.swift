import ActivityKit
import Foundation

/// Tezkor Himoya Live Activity'si (Dynamic Island va ekran qulfi) ma'lumoti.
///
/// Fayl ikki targetda kompilyatsiya qilinadi: ilova (`Runner`, Live
/// Activity'ni ochadi va yangilaydi) va kengaytma (`TezkorLiveActivity`,
/// uni chizadi). Matnlar Flutter'dan tayyor — tarjima qilingan — holda keladi
/// (`lib/core/live_activity/`), shuning uchun bu yerda til yo'q.
///
/// Turlar (`kind`) va bosqichlar (`phase`) — Dart'dagi `LiveKind` va
/// `*LivePhase` bilan bir xil (`lib/core/live_activity/live_content.dart`):
/// - `urgent` — mijozning Tezkor advokat so'rovi: `searching`, `queued`,
///   `assigned`, `scheduled`, `live`, `done`, `cancelled`;
/// - `call` — davom etayotgan audio/video qo'ng'iroq: `connecting`, `ringing`,
///   `live`, `reconnecting`, `ended`;
/// - `deadline` — advokat/yuristning buyurtmaga javob berish muddati:
///   `waiting`, yakunlari `answered`, `accepted`, `declined`, `taken`,
///   `reassigned`, `expired`;
/// - `support` — yordam murojaati: `waiting`, `ai`, `claimed`, `replied`,
///   `confirm`, `closed`;
/// - `order` — mijoz buyurtmasi: `awaiting` (mutaxassis javobi), `accepted`,
///   `choose`, `working`, `review`, `rate`, `done`, `cancelled`;
/// - `duty` — advokatga biriktirilgan Tezkor so'rov: `scheduled`, `waiting`
///   (mijoz xonada), `live`, `done`, `cancelled`;
/// - `delivery` — advokatning ishni topshirish muddati: `working`, `overdue`,
///   `delivered`, `cancelled`.
///
/// Dekodlash yumshoq (`init(from:)` pastda): yo'q kalitlar standart
/// qiymatni oladi — ilova yangilanganda eski ochiq Live Activity ham, kelajakda
/// backend push'i (`content-state`) ham ochiladi. Push'da sanalar —
/// `JSONDecoder` standarti: 2001-01-01 dan beri soniyalar (Unix emas).
@available(iOS 16.1, *)
struct TezkorActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    /// Holat kaliti — dizayn (rang, belgi) shunga qarab tanlanadi (yuqorida).
    var phase: String

    /// Asosiy qator ("Advokat qidirilmoqda").
    var title: String

    /// Ikkinchi qator.
    var subtitle: String = ""

    /// Qisqa yorliq (taymer bo'lmaganda ixcham ko'rinishda).
    var badge: String = ""

    /// Ism (advokat, operator yoki suhbatdosh) — bosh harflari ko'rsatiladi.
    var person: String = ""

    /// Shu vaqtdan beri (o'sib boruvchi taymer). Teskari sanoqda — oynaning
    /// boshi (halqa shu oraliqda kamayadi).
    var startedAt: Date?

    /// Shu vaqtgacha (teskari sanoq).
    var endsAt: Date?

    /// Joriy qadam (0 dan), -1 — qadamlar ko'rsatilmaydi.
    var step: Int = -1

    /// Qo'ng'iroq: mikrofon o'chiq.
    var muted: Bool = false

    /// Qo'ng'iroq: video.
    var video: Bool = false

    /// Yordamda — o'qilmagan javoblar; javob muddati, buyurtma, Tezkor ish
    /// va topshirishda — yana nechtasi kutmoqda ("+2").
    var count: Int = 0

    /// Taymer ostidagi izoh ("o'tdi", "qoldi").
    var timerLabel: String = ""

    /// [count] yozuvi ("+2 buyurtma"), bo'sh — "+N".
    var countLabel: String = ""

    /// Sanoq to'xtatilgan payt (pauza): taymer va halqa shu paytda qotadi.
    var pausedAt: Date?

    enum CodingKeys: String, CodingKey {
      case phase, title, subtitle, badge, person, startedAt, endsAt, step, muted, video, count, timerLabel
      case countLabel, pausedAt
    }
  }

  /// Kengaygan orol va ekran qulfidagi tugma: bosilganda ilovaning shu
  /// sahifasi ochiladi (`tezkorhimoya://live?route=`, Dart tekshiradi).
  struct Action: Codable, Hashable {
    var label: String
    var route: String

    enum CodingKeys: String, CodingKey { case label, route }
  }

  var kind: String
  var refId: String

  /// "Tezkor Himoya".
  var appName: String

  /// Tur nomi ("Tezkor advokat").
  var headline: String

  /// Qadamlar nomlari (bo'sh — qadamlar yo'q).
  var steps: [String] = []

  /// Bosilganda ochiladigan ilova sahifasi (`/c/urgent/...`), bo'sh — ilova
  /// qayerda bo'lsa o'sha joyda ochiladi.
  var route: String = ""

  /// Muddat o'tganda (tizim `staleDate` da eskirgan deb belgilaydi yoki
  /// teskari sanoq tugaydi) ilova yangilamasa ham ko'rsatiladigan sarlavha
  /// ("Javob muddati tugadi", "Uchrashuv vaqti keldi").
  var staleText: String = ""

  /// Tugmalar (ko'pi bilan 2 ta; birinchisi — asosiy, o'ng chetda).
  var actions: [Action] = []

  enum CodingKeys: String, CodingKey { case kind, refId, appName, headline, steps, route, staleText, actions }
}

@available(iOS 16.1, *)
extension TezkorActivityAttributes {
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? ""
    refId = try c.decodeIfPresent(String.self, forKey: .refId) ?? ""
    appName = try c.decodeIfPresent(String.self, forKey: .appName) ?? ""
    headline = try c.decodeIfPresent(String.self, forKey: .headline) ?? ""
    steps = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
    route = try c.decodeIfPresent(String.self, forKey: .route) ?? ""
    staleText = try c.decodeIfPresent(String.self, forKey: .staleText) ?? ""
    actions = try c.decodeIfPresent([Action].self, forKey: .actions) ?? []
  }
}

@available(iOS 16.1, *)
extension TezkorActivityAttributes.Action {
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
    route = try c.decodeIfPresent(String.self, forKey: .route) ?? ""
  }
}

@available(iOS 16.1, *)
extension TezkorActivityAttributes.ContentState {
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    phase = try c.decodeIfPresent(String.self, forKey: .phase) ?? ""
    title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
    subtitle = try c.decodeIfPresent(String.self, forKey: .subtitle) ?? ""
    badge = try c.decodeIfPresent(String.self, forKey: .badge) ?? ""
    person = try c.decodeIfPresent(String.self, forKey: .person) ?? ""
    startedAt = try c.decodeIfPresent(Date.self, forKey: .startedAt)
    endsAt = try c.decodeIfPresent(Date.self, forKey: .endsAt)
    step = try c.decodeIfPresent(Int.self, forKey: .step) ?? -1
    muted = try c.decodeIfPresent(Bool.self, forKey: .muted) ?? false
    video = try c.decodeIfPresent(Bool.self, forKey: .video) ?? false
    count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 0
    timerLabel = try c.decodeIfPresent(String.self, forKey: .timerLabel) ?? ""
    countLabel = try c.decodeIfPresent(String.self, forKey: .countLabel) ?? ""
    pausedAt = try c.decodeIfPresent(Date.self, forKey: .pausedAt)
  }
}

@available(iOS 16.1, *)
enum TezkorLiveLink {
  static let scheme = "tezkorhimoya"
  static let host = "live"

  /// `tezkorhimoya://live?kind=&id=&route=/c/urgent/123` — ilova
  /// `LiveActivityBridge` orqali Flutter'ga uzatadi. [route] berilsa —
  /// tugma sahifasi, aks holda Live Activity'ning o'z sahifasi.
  static func url(_ a: TezkorActivityAttributes, route: String? = nil) -> URL? {
    var c = URLComponents()
    c.scheme = scheme
    c.host = host
    c.queryItems = [
      URLQueryItem(name: "kind", value: a.kind),
      URLQueryItem(name: "id", value: a.refId),
      URLQueryItem(name: "route", value: route ?? a.route),
    ]
    return c.url
  }
}
