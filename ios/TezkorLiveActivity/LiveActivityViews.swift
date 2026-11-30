import SwiftUI

// Tezkor Himoya Live Activity ko'rinishlari: ekran qulfi, Dynamic Island
// (ixcham, minimal, kengaytirilgan) va Apple Watch / CarPlay (`.small`).
// Kengaytma (`TezkorLiveActivityBundle`) ularni WidgetKit hududlariga
// joylaydi; ilova (Runner) esa DEBUG'da tekshiruv uchun rasmga oladi
// (`LiveActivityPreviews`, `LAPreviewSheet`).
//
// Ranglar (2026-11-21, egasi qarori): muddat va jarayon — ko'k #3B74FF
// (logodagi #0055F0 ning qorong'i fondagi varianti — WCAG AA), o'tgan
// muddat — qizil, qo'ng'iroq — yashil (iOS odati), bekor/uzilgan — kulrang.
// Sariq va moviy yo'q. Orol foni har doim qora.
//
// Harakat (iOS 17+, yangilanishda, ≤ 2 s — ActivityKit qoidasi: doimiy
// animatsiya yo'q): sarlavha pastdan suriladi, belgi almashadi
// (`symbolEffect(.replace)`), raqamlar aylanadi (`numericText`), qadamlar
// silliq to'ladi. Halqa va taymerni tizimning o'zi yuritadi (ilova uxlasa ham).

@available(iOS 16.2, *)
enum LAColor {
  static func rgb(_ hex: UInt32, _ alpha: Double = 1) -> Color {
    Color(
      .sRGB,
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255,
      opacity: alpha
    )
  }

  static let blue = rgb(0x3B74FF)
  static let brand = rgb(0x0055F0)
  static let ink = rgb(0x1C1C20)
  static let night = rgb(0x0A1430)
  static let green = rgb(0x30D158)
  static let red = rgb(0xFF453A)
  static let gray = rgb(0x8E8E93)
  static let secondary = Color.white.opacity(0.66)
  static let track = Color.white.opacity(0.16)
}

/// Ko'rinish qarorlari (rang, belgi, taymer, tugmalar) bitta joyda.
@available(iOS 16.2, *)
struct LiveModel {
  enum Kind: String { case urgent, call, deadline, support, order, duty, delivery }

  /// Holat ohangi — rang shundan: jarayon va yakun — ko'k, jonli qo'ng'iroq —
  /// yashil, o'tgan muddat — qizil, bekor/uzilgan — kulrang.
  enum Tone { case progress, live, done, alert, muted }

  let attributes: TezkorActivityAttributes
  let state: TezkorActivityAttributes.ContentState
  let isStale: Bool
  let now: Date

  init(attributes: TezkorActivityAttributes, state: TezkorActivityAttributes.ContentState, isStale: Bool, now: Date = Date()) {
    self.attributes = attributes
    self.state = state
    self.isStale = isStale
    self.now = now
  }

  var kind: Kind { Kind(rawValue: attributes.kind) ?? .urgent }
  var phase: String { state.phase }

  /// Yakuniy bosqich: taymer, tugma va "+N" yo'q.
  var finished: Bool {
    switch kind {
    case .urgent: return phase == "done" || phase == "cancelled"
    case .call: return phase == "ended"
    case .deadline: return Self.deadlineEnds.contains(phase)
    case .support: return phase == "closed"
    case .order, .duty: return phase == "done" || phase == "cancelled"
    case .delivery: return phase == "delivered" || phase == "done" || phase == "cancelled"
    }
  }

  private static let deadlineEnds: Set<String> = ["answered", "accepted", "declined", "taken", "reassigned", "expired", "cancelled"]

  /// Vaqti o'tdi: tizim `staleDate` da (ilova bergan `staleAt`) eskirgan deb
  /// belgiladi — ilova yangilamasa ham: muddat tugadi, uchrashuv vaqti keldi,
  /// qo'ng'iroq uzildi (ilova yurak urishini yubormay qo'ydi). Javob
  /// muddatida (eski holat) teskari sanoq tugagani ham yetadi.
  var stale: Bool {
    guard !finished else { return false }
    if isStale { return true }
    guard kind == .deadline, phase == "waiting", state.pausedAt == nil, let end = state.endsAt else { return false }
    return end <= now
  }

  /// Sarlavha: vaqti o'tgan bo'lsa — `staleText` (bo'lmasa oxirgi holat).
  var title: String { stale && !attributes.staleText.isEmpty ? attributes.staleText : state.title }

  /// Sarlavha almashinuvi kaliti: bosqich yoki "vaqti o'tdi" o'zgarsa —
  /// yangi sarlavha pastdan suriladi.
  var titleKey: String { "\(phase)|\(stale)" }

  var tone: Tone {
    if stale {
      switch kind {
      case .deadline, .delivery: return .alert
      case .call: return .muted
      default: return .progress
      }
    }
    switch kind {
    case .urgent, .order, .duty:
      if phase == "cancelled" { return .muted }
      return phase == "done" ? .done : .progress
    case .call:
      if phase == "ended" { return .alert }
      if phase == "reconnecting" { return .muted }
      // Uchrashuv to'xtatilgan (pauza): sanoq qotgan — ko'k, "jonli" yashil emas.
      return state.pausedAt != nil ? .progress : .live
    case .deadline:
      switch phase {
      case "expired": return .alert
      case "answered", "accepted": return .done
      case "declined", "taken", "reassigned", "cancelled": return .muted
      default: return .progress
      }
    case .support:
      return phase == "closed" ? .done : .progress
    case .delivery:
      switch phase {
      case "overdue", "expired": return .alert
      case "delivered", "done": return .done
      case "cancelled": return .muted
      default: return .progress
      }
    }
  }

  var accent: Color {
    switch tone {
    case .progress, .done: return LAColor.blue
    case .live: return LAColor.green
    case .alert: return LAColor.red
    case .muted: return LAColor.gray
    }
  }

  var symbol: String {
    if stale {
      switch kind {
      case .deadline, .delivery: return "exclamationmark.triangle.fill"
      case .call: return "phone.down.fill"
      case .order: return "arrow.triangle.2.circlepath"
      default: return "bell.fill"
      }
    }
    switch kind {
    case .urgent: return urgentSymbol
    case .call: return callSymbol
    case .deadline: return deadlineSymbol
    case .support: return supportSymbol
    case .order: return orderSymbol
    case .duty: return dutySymbol
    case .delivery: return deliverySymbol
    }
  }

  private var urgentSymbol: String {
    switch phase {
    case "queued": return "person.2.wave.2.fill"
    case "assigned": return "checkmark.shield.fill"
    case "scheduled": return "calendar"
    case "live": return "bubble.left.and.bubble.right.fill"
    case "done": return "checkmark.seal.fill"
    case "cancelled": return "xmark"
    default: return "bolt.fill"
    }
  }

  private var callSymbol: String {
    if phase == "ended" { return "phone.down.fill" }
    if phase == "reconnecting" { return "antenna.radiowaves.left.and.right" }
    if state.pausedAt != nil && phase == "live" { return "pause.fill" }
    if state.muted && phase == "live" { return "mic.slash.fill" }
    return state.video ? "video.fill" : "phone.fill"
  }

  private var deadlineSymbol: String {
    switch phase {
    case "expired": return "exclamationmark.triangle.fill"
    case "answered", "accepted": return "checkmark"
    case "declined", "cancelled": return "xmark"
    case "taken", "reassigned": return "arrow.uturn.right"
    default: return "hourglass"
    }
  }

  private var supportSymbol: String {
    switch phase {
    case "ai": return "sparkles"
    case "replied": return "bubble.left.and.text.bubble.right.fill"
    case "confirm": return "hand.thumbsup.fill"
    case "closed": return "checkmark.circle.fill"
    default: return "headphones"
    }
  }

  private var orderSymbol: String {
    switch phase {
    case "accepted": return "checkmark.shield.fill"
    case "choose": return "arrow.triangle.branch"
    case "working": return "briefcase.fill"
    case "review": return "doc.text.magnifyingglass"
    case "rate": return "star.fill"
    case "done": return "checkmark.seal.fill"
    case "cancelled": return "xmark"
    default: return "hourglass"
    }
  }

  private var dutySymbol: String {
    switch phase {
    case "scheduled": return "calendar"
    case "waiting": return "person.wave.2.fill"
    case "live": return state.video ? "video.fill" : "phone.fill"
    case "done": return "checkmark.seal.fill"
    case "cancelled": return "xmark"
    default: return "bolt.fill"
    }
  }

  private var deliverySymbol: String {
    switch phase {
    case "overdue", "expired": return "exclamationmark.triangle.fill"
    case "delivered", "done": return "checkmark.seal.fill"
    case "cancelled": return "xmark"
    default: return "tray.and.arrow.up.fill"
    }
  }

  /// Ixcham ko'rinishda belgi rangi (ovoz o'chiq bo'lsa qizil).
  var leadingTint: Color {
    kind == .call && state.muted && phase == "live" && state.pausedAt == nil && !stale ? LAColor.red : accent
  }

  /// Pauza: taymer va halqa shu paytda qotadi (yakunlangan yoki vaqti
  /// o'tganda — yo'q).
  var pausedAt: Date? { finished || stale ? nil : state.pausedAt }

  /// Taymer "hozir"i: pauzada — to'xtagan payt.
  var clockNow: Date { min(now, pausedAt ?? now) }

  /// Teskari sanoq oxiri (kelajakda bo'lsa).
  var countdownEnd: Date? {
    guard !finished, !stale, let end = state.endsAt, end > clockNow else { return nil }
    return end
  }

  /// O'sib boruvchi taymer boshi.
  var countUpStart: Date? {
    guard !finished, !stale, state.endsAt == nil else { return nil }
    return state.startedAt
  }

  var hasClock: Bool { countdownEnd != nil || countUpStart != nil }

  /// Taymer soat bilan ("1:42:10") — joy kengroq kerak.
  var clockIsLong: Bool {
    if let end = countdownEnd { return end.timeIntervalSince(clockNow) >= 3600 }
    if let start = countUpStart { return clockNow.timeIntervalSince(start) >= 3000 }
    return false
  }

  /// Muddat halqasi: oynaning boshi va oxiri. Qo'ng'iroqda (avatar) va
  /// yordamda — yo'q; boshqa turlarda oyna boshi (`startedAt`) berilsa.
  var ring: ClosedRange<Date>? {
    guard kind != .call, kind != .support, let end = countdownEnd else { return nil }
    if let start = state.startedAt, start < end { return start...end }
    // Javob muddati: eski holatlarda oyna boshi bo'lmasa — 30 daqiqa.
    return kind == .deadline ? end.addingTimeInterval(-1800)...end : nil
  }

  /// Pauzadagi halqaning qolgan ulushi (0…1).
  func ringFraction(_ range: ClosedRange<Date>) -> Double {
    let total = range.upperBound.timeIntervalSince(range.lowerBound)
    guard total > 0 else { return 0 }
    let left = range.upperBound.timeIntervalSince(clockNow)
    return min(1, max(0, left / total))
  }

  /// "+N": yana nechta shu turdagi ish kutmoqda (javob muddati, buyurtma,
  /// Tezkor ish, topshirish). Yordamda `count` — o'qilmaganlar ([unread]).
  var extraCount: Int {
    switch kind {
    case .deadline, .order, .duty, .delivery: return finished ? 0 : max(0, state.count)
    default: return 0
    }
  }

  var extraLabel: String { state.countLabel.isEmpty ? "+\(extraCount)" : state.countLabel }

  /// Yordam: o'qilmagan javoblar soni.
  var unread: Int { kind == .support ? max(0, state.count) : 0 }

  /// Tugmalar (ko'pi bilan 2 ta). Yakunlanganda va javob muddati o'tganda —
  /// yo'q (javob berib bo'lmaydi); boshqa vaqti o'tgan holatda qoladi
  /// ("Uchrashuv vaqti keldi" — "Kirish").
  var actions: [TezkorActivityAttributes.Action] {
    guard !finished, !(kind == .deadline && stale) else { return [] }
    return Array(attributes.actions.filter { !$0.label.isEmpty && !$0.route.isEmpty }.prefix(2))
  }

  /// Pastki qator: "+N" va tugmalar.
  var showsFooter: Bool { extraCount > 0 || !actions.isEmpty }

  var initials: String {
    let parts = state.person.split(whereSeparator: { $0 == " " }).prefix(2)
    return parts.compactMap { $0.first.map { String($0).uppercased() } }.joined()
  }

  var showsPerson: Bool { !initials.isEmpty }
  var showsSteps: Bool { !attributes.steps.isEmpty && state.step >= 0 }

  /// Qisqa yorliq faqat taymer ham, qadamlar ham bo'lmaganda (takrorlanmasin).
  var showsBadge: Bool { !state.badge.isEmpty && !hasClock && !showsSteps }
}

// MARK: - Harakat (iOS 17+; 16.x da — oddiy almashinuv)

/// Belgi: yangilanishda eski belgi yangisiga "almashadi".
@available(iOS 16.2, *)
struct LASymbol: View {
  let name: String
  var size: CGFloat
  var weight: Font.Weight = .semibold
  var color: Color

  var body: some View {
    if #available(iOS 17.0, *) {
      glyph.contentTransition(.symbolEffect(.replace))
    } else {
      glyph
    }
  }

  private var glyph: some View {
    Image(systemName: name)
      .font(.system(size: size, weight: weight))
      .foregroundStyle(color)
  }
}

/// Son o'zgarganda raqamlar aylanadi ("+2" → "+3").
@available(iOS 16.2, *)
struct LANumericChange: ViewModifier {
  let value: Int

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      content.contentTransition(.numericText(value: Double(value)))
    } else {
      content.contentTransition(.numericText())
    }
  }
}

/// Qiymat o'zgarganda silliq o'tish (qadamlar chizig'i).
@available(iOS 16.2, *)
struct LASmoothChange<Value: Equatable>: ViewModifier {
  let value: Value

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      content.animation(.smooth(duration: 0.8), value: value)
    } else {
      content.animation(.easeInOut(duration: 0.8), value: value)
    }
  }
}

/// Paydo bo'lish: kichikdan kattalashib, xiralikdan chiqadi ("+2", belgi
/// almashinuvi).
@available(iOS 16.2, *)
extension AnyTransition {
  static var laPop: AnyTransition { .scale(scale: 0.6).combined(with: .opacity) }
}

// MARK: - Kichik bo'laklar

@available(iOS 16.2, *)
struct LAClock: View {
  let model: LiveModel
  var size: CGFloat = 15
  var weight: Font.Weight = .semibold

  var body: some View {
    Group {
      if let end = model.countdownEnd {
        Text(timerInterval: model.clockNow...end, pauseTime: model.pausedAt, countsDown: true)
      } else if let start = model.countUpStart {
        if let paused = model.pausedAt, paused >= start {
          Text(timerInterval: start...paused.addingTimeInterval(86_400), pauseTime: paused, countsDown: false)
        } else {
          Text(start, style: .timer)
        }
      }
    }
    .font(.system(size: size, weight: weight, design: .rounded))
    .monospacedDigit()
    .foregroundStyle(model.accent)
    .contentTransition(.numericText(countsDown: model.countdownEnd != nil))
    .lineLimit(1)
  }
}

@available(iOS 16.2, *)
struct LAIconBadge: View {
  let symbol: String
  let accent: Color
  var size: CGFloat = 44
  var dim = false

  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        .fill(fill)
      RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        .strokeBorder(Color.white.opacity(dim ? 0.1 : 0.18), lineWidth: 0.8)
      LASymbol(name: symbol, size: size * 0.44, color: .white)
    }
    .frame(width: size, height: size)
  }

  private var fill: AnyShapeStyle {
    // Doim yoniq ekranda (AOD) yorqin gradient emas — xira tekis rang.
    if dim { return AnyShapeStyle(accent.opacity(0.3)) }
    return AnyShapeStyle(LinearGradient(colors: [accent, accent.opacity(0.62)], startPoint: .topLeading, endPoint: .bottomTrailing))
  }
}

/// Bosh harflar doirasi, burchagida holat belgisi.
@available(iOS 16.2, *)
struct LAAvatar: View {
  let model: LiveModel
  var size: CGFloat = 44
  var dim = false

  var body: some View {
    ZStack(alignment: .bottomTrailing) {
      Circle()
        .fill(
          LinearGradient(
            colors: [model.accent.opacity(dim ? 0.4 : 0.95), model.accent.opacity(dim ? 0.25 : 0.55)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        )
        .overlay(
          Text(model.initials)
            .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
        )
        .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8))
        .frame(width: size, height: size)
      ZStack {
        Circle().fill(Color.black)
        Circle().fill(model.leadingTint)
          .padding(1.6)
        LASymbol(name: model.symbol, size: size * 0.18, weight: .bold, color: .white)
      }
      .frame(width: size * 0.42, height: size * 0.42)
      .offset(x: size * 0.06, y: size * 0.06)
    }
  }
}

/// Muddat halqasi: vaqt o'tgani sari tizimning o'zi kamaytiradi (pauzada
/// qotgan ulush chiziladi).
@available(iOS 16.2, *)
struct LARing: View {
  let model: LiveModel
  let range: ClosedRange<Date>
  var size: CGFloat = 44
  var iconSize: CGFloat = 16

  #if DEBUG
  @Environment(\.laStaticRings) private var staticRings
  #else
  private let staticRings = false
  #endif

  var body: some View {
    ZStack {
      if model.pausedAt != nil || staticRings {
        let width = max(2.5, size * 0.09)
        Circle()
          .stroke(model.accent.opacity(0.25), lineWidth: width)
          .padding(width / 2)
        Circle()
          .trim(from: 0, to: model.ringFraction(range))
          .stroke(model.accent, style: StrokeStyle(lineWidth: width, lineCap: .round))
          .rotationEffect(.degrees(-90))
          .padding(width / 2)
      } else {
        ProgressView(timerInterval: range, countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() })
          .progressViewStyle(.circular)
          .tint(model.accent)
      }
      LASymbol(name: model.symbol, size: iconSize, color: model.accent)
    }
    .frame(width: size, height: size)
  }
}

/// Bosqichlar chizig'i: o'tilganlari rangli, joriysi yorqin.
@available(iOS 16.2, *)
struct LASteps: View {
  let model: LiveModel
  var labels = true

  var body: some View {
    let steps = model.attributes.steps
    let current = min(model.state.step, steps.count - 1)
    VStack(spacing: 6) {
      HStack(spacing: 4) {
        ForEach(steps.indices, id: \.self) { i in
          Capsule()
            .fill(i <= current ? model.accent : LAColor.track)
            .frame(height: 4)
            .opacity(i < current ? 0.7 : 1)
        }
      }
      .modifier(LASmoothChange(value: current))
      if labels {
        HStack(spacing: 4) {
          ForEach(steps.indices, id: \.self) { i in
            Text(steps[i])
              .font(.system(size: 10, weight: i == current ? .semibold : .medium))
              .foregroundStyle(i <= current ? Color.white : LAColor.secondary)
              .lineLimit(1)
              .minimumScaleFactor(0.8)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
      }
    }
  }
}

/// O'qilmaganlar soni doirada (yordam).
@available(iOS 16.2, *)
struct LACount: View {
  let count: Int
  let accent: Color
  var size: CGFloat = 20

  var body: some View {
    Text(count > 99 ? "99+" : "\(count)")
      .font(.system(size: size * 0.6, weight: .bold, design: .rounded))
      .foregroundStyle(.white)
      .modifier(LANumericChange(value: count))
      .padding(.horizontal, size * 0.3)
      .frame(minWidth: size, minHeight: size)
      .background(Capsule().fill(accent))
  }
}

/// "+2 buyurtma" (ixchamda — "+2").
@available(iOS 16.2, *)
struct LAExtraChip: View {
  let model: LiveModel
  var compact = false

  var body: some View {
    Text(compact ? "+\(model.extraCount)" : model.extraLabel)
      .font(.system(size: compact ? 12 : 12.5, weight: .bold, design: .rounded))
      .foregroundStyle(model.accent)
      .lineLimit(1)
      .fixedSize()
      .modifier(LANumericChange(value: model.extraCount))
      .padding(.horizontal, compact ? 0 : 10)
      .padding(.vertical, compact ? 0 : 6)
      .background {
        if !compact {
          Capsule().fill(model.accent.opacity(0.16))
        }
      }
  }
}

/// Tugma: ilovaning shu sahifasini ochadi (`tezkorhimoya://live?route=`).
/// Asosiysi — to'q rangli, ikkinchisi — och.
@available(iOS 16.2, *)
struct LAActionButton: View {
  let model: LiveModel
  let action: TezkorActivityAttributes.Action
  let primary: Bool
  var height: CGFloat = 32
  var dim = false

  var body: some View {
    if let url = TezkorLiveLink.url(model.attributes, route: action.route) {
      Link(destination: url) {
        Text(action.label)
          .font(.system(size: 13.5, weight: .semibold))
          .foregroundStyle(filled ? Color.white : model.accent)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .padding(.horizontal, 14)
          .frame(minWidth: height * 2, minHeight: height)
          .background(Capsule().fill(filled ? model.accent : model.accent.opacity(0.18)))
      }
    }
  }

  private var filled: Bool { primary && !dim }
}

/// Pastki qator: chapda "+2 buyurtma", o'ngda tugmalar (asosiysi — chetda).
/// Hammasi sig'masa (tor ekran, uzun til) — avval ikkinchi tugma, keyin
/// "+N" tushib qoladi: tugma nomi "…" bilan kesilmaydi.
@available(iOS 16.2, *)
struct LAFooter: View {
  let model: LiveModel
  var height: CGFloat = 32
  var dim = false

  var body: some View {
    let actions = model.actions
    let extra = model.extraCount > 0
    let primary = Array(actions.prefix(1))
    ViewThatFits(in: .horizontal) {
      LAFooterRow(model: model, extra: extra, actions: actions, height: height, dim: dim)
      if actions.count > 1 {
        LAFooterRow(model: model, extra: extra, actions: primary, height: height, dim: dim)
      }
      if extra && !actions.isEmpty {
        LAFooterRow(model: model, extra: false, actions: primary, height: height, dim: dim)
      }
    }
  }
}

@available(iOS 16.2, *)
struct LAFooterRow: View {
  let model: LiveModel
  let extra: Bool
  let actions: [TezkorActivityAttributes.Action]
  var height: CGFloat = 32
  var dim = false

  var body: some View {
    HStack(spacing: 8) {
      if extra {
        LAExtraChip(model: model)
          .transition(.laPop)
      }
      Spacer(minLength: 0)
      ForEach(Array(actions.indices.reversed()), id: \.self) { i in
        LAActionButton(model: model, action: actions[i], primary: i == 0, height: height, dim: dim)
      }
    }
  }
}

// MARK: - Umumiy qatorlar (ekran qulfi va kengaygan orol bir xil tuzilgan)

/// Logo va ilova nomi.
@available(iOS 16.2, *)
struct LABrand: View {
  let model: LiveModel
  var size: CGFloat = 12.5

  var body: some View {
    HStack(spacing: 5) {
      Image("LogoMark")
        .resizable()
        .scaledToFit()
        .frame(width: size * 1.2, height: size * 1.36)
      Text(model.attributes.appName)
        .font(.system(size: size, weight: .semibold))
        .foregroundStyle(LAColor.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
  }
}

/// Tur nomi ("Tezkor advokat") — rangli kapsula.
@available(iOS 16.2, *)
struct LAKindChip: View {
  let model: LiveModel
  var size: CGFloat = 11.5

  var body: some View {
    Text(model.attributes.headline)
      .font(.system(size: size, weight: .semibold))
      .foregroundStyle(model.accent)
      .lineLimit(1)
      .minimumScaleFactor(0.65)
      .padding(.horizontal, 8)
      .padding(.vertical, 3)
      .background(Capsule().fill(model.accent.opacity(0.16)))
  }
}

/// Asosiy qator: belgi (avatar, halqa) — sarlavha va izoh — taymer (yoki
/// sanoq, yorliq). Hammasi bir chiziqda, vertikal markazda.
@available(iOS 16.2, *)
struct LAMainRow: View {
  let model: LiveModel
  var lead: CGFloat = 46
  var title: CGFloat = 17
  var subtitle: CGFloat = 13.5
  var subtitleLines = 2
  var clock: CGFloat = 24
  var dim = false

  var body: some View {
    HStack(alignment: .center, spacing: 12) {
      leadView
      VStack(alignment: .leading, spacing: 2) {
        // Sarlavha "…" bilan kesilmaydi: sig'masa ikkinchi qatorga o'tadi
        // (kerak bo'lsa biroz kichrayadi).
        Text(model.title)
          .font(.system(size: title, weight: .semibold))
          .foregroundStyle(.white)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
          .fixedSize(horizontal: false, vertical: true)
          .id(model.titleKey)
          .transition(.push(from: .bottom))
        if !model.state.subtitle.isEmpty {
          Text(model.state.subtitle)
            .font(.system(size: subtitle))
            .foregroundStyle(LAColor.secondary)
            .lineLimit(subtitleLines)
            // Joy yetmasa ("+N" va tugmalar qatori bo'lganda — bitta qator)
            // avval biroz kichrayadi, keyingina kesiladi: xizmat nomi
            // ko'proq ko'rinsin (balandlik o'zgarmaydi — ≤ 160 pt).
            .minimumScaleFactor(0.78)
            // Sig'masa keyingi qatorga o'tsin (ichma-ich stekda SwiftUI
            // aks holda bitta qatorda kesadi).
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      trailView
    }
  }

  @ViewBuilder private var leadView: some View {
    if let range = model.ring {
      LARing(model: model, range: range, size: lead, iconSize: lead * 0.37)
        .transition(.laPop)
    } else if model.showsPerson {
      LAAvatar(model: model, size: lead, dim: dim)
        .transition(.laPop)
    } else {
      LAIconBadge(symbol: model.symbol, accent: model.accent, size: lead, dim: dim)
        .transition(.laPop)
    }
  }

  @ViewBuilder private var trailView: some View {
    if model.hasClock {
      // Aniq kenglik: taymer matni bor joyni egallaydi, sarlavha uni siqmasin
      // ("29:59" — torroq, "1:42:10" — kengroq).
      let width = clock * (model.clockIsLong ? 3.3 : 2.75)
      VStack(alignment: .trailing, spacing: 1) {
        LAClock(model: model, size: clock)
          .multilineTextAlignment(.trailing)
          .minimumScaleFactor(0.7)
          .frame(width: width, alignment: .trailing)
        if !model.state.timerLabel.isEmpty {
          Text(model.state.timerLabel)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(LAColor.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(width: width, alignment: .trailing)
        }
      }
    } else if model.unread > 0 {
      LACount(count: model.unread, accent: model.accent, size: 24)
    } else if model.showsBadge {
      Text(model.state.badge)
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(model.accent)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(model.accent.opacity(0.16)))
    }
  }
}

// MARK: - Ekran qulfi

@available(iOS 16.2, *)
struct LALockScreenView: View {
  let model: LiveModel
  @Environment(\.isLuminanceReduced) private var dim

  var body: some View {
    LALockScreenContent(model: model, dim: dim)
  }
}

/// Ekran qulfi (va kengaytirilgan bildirishnoma). [dim] — doim yoniq ekran
/// (AOD): nur va yorqin to'ldirishlar yo'q, taymerlar qoladi. Balandlik
/// ≤ 160 pt (Apple chegarasi): pastki qator yoki qadamlar bo'lsa izoh bitta
/// qatorda, pastki qator bo'lsa qadam nomlari yashiriladi.
@available(iOS 16.2, *)
struct LALockScreenContent: View {
  let model: LiveModel
  var dim = false

  var body: some View {
    let footer = model.showsFooter
    let steps = model.showsSteps
    let tight = footer && steps
    VStack(alignment: .leading, spacing: tight ? 8 : (footer ? 9 : 11)) {
      HStack(spacing: 8) {
        LABrand(model: model)
        Spacer(minLength: 8)
        LAKindChip(model: model)
      }
      LAMainRow(model: model, subtitleLines: footer || steps ? 1 : 2, dim: dim)
      if steps {
        LASteps(model: model, labels: !footer)
      }
      if footer {
        LAFooter(model: model, height: 32, dim: dim)
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, tight ? 10 : (footer ? 12 : 14))
    .background(background)
  }

  private var background: some View {
    ZStack {
      LinearGradient(colors: [LAColor.night, LAColor.ink], startPoint: .topLeading, endPoint: .bottomTrailing)
      if !dim {
        RadialGradient(colors: [model.accent.opacity(0.32), .clear], center: .topTrailing, startRadius: 4, endRadius: 220)
      }
    }
  }
}

// MARK: - Apple Watch (Smart Stack) va CarPlay — `.small` (iOS 18+)

@available(iOS 16.2, *)
struct LASmallView: View {
  let model: LiveModel

  var body: some View {
    HStack(spacing: 8) {
      lead
      VStack(alignment: .leading, spacing: 1) {
        Text(model.title)
          .font(.system(size: 13, weight: .semibold))
          .foregroundStyle(.white)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
          .id(model.titleKey)
          .transition(.push(from: .bottom))
        if model.hasClock {
          LAClock(model: model, size: 16)
        } else if model.extraCount > 0 {
          LAExtraChip(model: model, compact: true)
        } else if !model.state.subtitle.isEmpty {
          Text(model.state.subtitle)
            .font(.system(size: 11))
            .foregroundStyle(LAColor.secondary)
            .lineLimit(1)
        }
      }
      Spacer(minLength: 0)
    }
    .padding(10)
  }

  @ViewBuilder private var lead: some View {
    if let range = model.ring {
      LARing(model: model, range: range, size: 32, iconSize: 12)
    } else if model.showsPerson {
      LAAvatar(model: model, size: 32)
    } else {
      LAIconBadge(symbol: model.symbol, accent: model.accent, size: 32)
    }
  }
}

// MARK: - Dynamic Island

/// Ixcham, chapda: halqa (sanoqli turlar) yoki belgi; yana kutayotganlar
/// bo'lsa — "+2" (iOS 27 tor orolda yashiriladi).
@available(iOS 16.2, *)
struct LACompactLeading: View {
  let model: LiveModel
  var limited = false

  var body: some View {
    HStack(spacing: 5) {
      if let range = model.ring {
        LARing(model: model, range: range, size: 24, iconSize: 9)
      } else {
        ZStack {
          Circle().fill(model.leadingTint.opacity(0.22))
          LASymbol(name: model.symbol, size: 11.5, weight: .bold, color: model.leadingTint)
        }
        .frame(width: 24, height: 24)
      }
      if model.extraCount > 0 && !limited {
        LAExtraChip(model: model, compact: true)
          .transition(.laPop)
      }
    }
  }
}

/// Ixcham, o'ngda: taymer (iOS 27 tor orolda — torroq), o'qilmaganlar,
/// tugagan sanoq ("0:00"), bosh harflar yoki holat belgisi.
@available(iOS 16.2, *)
struct LACompactTrailing: View {
  let model: LiveModel
  var limited = false

  private var clockWidth: CGFloat {
    if limited { return model.clockIsLong ? 50 : 40 }
    return model.clockIsLong ? 58 : 48
  }

  var body: some View {
    if model.hasClock {
      LAClock(model: model, size: limited ? 13 : 14.5)
        .multilineTextAlignment(.trailing)
        .minimumScaleFactor(0.7)
        .frame(width: clockWidth, alignment: .trailing)
    } else if model.unread > 0 {
      LACount(count: model.unread, accent: model.accent, size: 20)
    } else if model.stale && model.state.endsAt != nil {
      // Sanoq tugadi — orolda "0:00" (sabab va rang chap tomonda).
      Text("0:00")
        .font(.system(size: limited ? 13 : 14.5, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(model.accent)
        .lineLimit(1)
        .frame(width: limited ? 40 : 46, alignment: .trailing)
    } else if model.showsPerson {
      Circle()
        .fill(model.accent.opacity(0.85))
        .overlay(
          Text(model.initials)
            .font(.system(size: 9.5, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
        )
        .frame(width: 24, height: 24)
    } else {
      LASymbol(name: model.finished || model.stale ? model.symbol : "ellipsis", size: 12, weight: .bold, color: model.accent)
    }
  }
}

@available(iOS 16.2, *)
struct LAMinimal: View {
  let model: LiveModel

  var body: some View {
    if let range = model.ring {
      LARing(model: model, range: range, size: 24, iconSize: 9)
    } else {
      ZStack {
        Circle().fill(model.leadingTint.opacity(0.22))
        LASymbol(name: model.symbol, size: 11, weight: .bold, color: model.leadingTint)
      }
      .frame(width: 24, height: 24)
    }
  }
}

/// Kengaygan orol, kamera chap yonida: logo va ilova nomi.
@available(iOS 16.2, *)
struct LAExpandedLeading: View {
  let model: LiveModel

  var body: some View {
    LABrand(model: model, size: 12)
      .frame(height: 34, alignment: .center)
      .padding(.leading, 8)
  }
}

/// Kengaygan orol, kamera o'ng yonida: tur nomi.
@available(iOS 16.2, *)
struct LAExpandedTrailing: View {
  let model: LiveModel

  var body: some View {
    LAKindChip(model: model, size: 11)
      .frame(height: 34, alignment: .center)
      .padding(.trailing, 8)
  }
}

/// Kengaygan orol, pastda: ekran qulfidagi kabi asosiy qator, qadamlar yoki
/// pastki qator ("+2", tugmalar) — orol balandligi ≤ 160 pt, shuning uchun
/// pastki qator bo'lsa qadamlar faqat ekran qulfida.
@available(iOS 16.2, *)
struct LAExpandedBottom: View {
  let model: LiveModel

  var body: some View {
    let footer = model.showsFooter
    VStack(spacing: footer ? 8 : 10) {
      LAMainRow(model: model, lead: 44, title: 15.5, subtitle: 12.5, subtitleLines: 1, clock: 22)
      if model.showsSteps && !footer {
        LASteps(model: model)
      }
      if footer {
        LAFooter(model: model, height: 30)
      }
    }
    .padding(.horizontal, 8)
    .padding(.top, 6)
    .padding(.bottom, 4)
  }
}

#if DEBUG
/// Dizayn tekshiruvi: bitta namunaning hamma ko'rinishlari bitta varaqda —
/// ekran qulfi (oddiy va AOD), ixcham orol (oddiy va iOS 27 tor), minimal,
/// kengaygan orol va Apple Watch / CarPlay (`.small`). Ilova DEBUG'da
/// (`LiveActivityPreviews`) va simulyator sinovida rasmga olinadi.
@available(iOS 16.2, *)
struct LAPreviewSheet: View {
  let model: LiveModel
  var lockWidth: CGFloat = 374

  var body: some View {
    VStack(alignment: .center, spacing: 14) {
      LALockScreenContent(model: model)
        .frame(width: lockWidth)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
      LALockScreenContent(model: model, dim: true)
        .frame(width: lockWidth)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .opacity(0.72)
      HStack(spacing: 14) {
        compact(limited: false)
        compact(limited: true)
      }
      HStack(spacing: 8) {
        Capsule().fill(Color.black).frame(width: 166, height: 37)
        LAMinimal(model: model)
          .frame(width: 37, height: 37)
          .background(Circle().fill(Color.black))
        LASmallView(model: model)
          .frame(width: 170, height: 76)
          .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.ink))
      }
      VStack(spacing: 4) {
        HStack(spacing: 6) {
          LAExpandedLeading(model: model)
            .frame(maxWidth: .infinity, alignment: .leading)
          Capsule().fill(Color(white: 0.09)).frame(width: 118, height: 34)
          LAExpandedTrailing(model: model)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(height: 36)
        LAExpandedBottom(model: model)
      }
      .padding(.horizontal, 16)
      .padding(.top, 10)
      .padding(.bottom, 14)
      .frame(width: 371)
      .background(RoundedRectangle(cornerRadius: 46, style: .continuous).fill(Color.black))
    }
    .padding(18)
    .background(Color(white: 0.86))
    .environment(\.laStaticRings, true)
  }

  /// Ixcham orol: chap — kamera — o'ng (kamera hududi ~126 pt).
  private func compact(limited: Bool) -> some View {
    HStack(spacing: 0) {
      LACompactLeading(model: model, limited: limited).padding(.leading, 9)
      Spacer(minLength: limited ? 96 : 126)
      LACompactTrailing(model: model, limited: limited).padding(.trailing, 11)
    }
    .frame(height: 37)
    .fixedSize()
    .background(Capsule().fill(Color.black))
  }
}
/// `ImageRenderer` tizim halqasini (`ProgressView(timerInterval:)`) chiza
/// olmaydi — tekshiruv rasmida o'sha ulush qo'lda chiziladi.
@available(iOS 16.2, *)
private struct LAStaticRingsKey: EnvironmentKey {
  static let defaultValue = false
}

@available(iOS 16.2, *)
extension EnvironmentValues {
  var laStaticRings: Bool {
    get { self[LAStaticRingsKey.self] }
    set { self[LAStaticRingsKey.self] = newValue }
  }
}
#endif
