import ActivityKit
import Flutter
import SwiftUI
import UIKit

/// Flutter ↔ Live Activity (ActivityKit) ko'prigi. Kanal: `tezkor/live_activity`.
///
/// Dart → iOS:
/// - `supported` → Live Activity yoqilganmi (iOS 16.2+ va foydalanuvchi
///   o'chirmagan);
/// - `scheduleSupported` → rejalashtirish mumkinmi (iOS 26+ va yoqilgan);
/// - `sync {create, attributes, state, alert?, staleAt?, relevance?}` →
///   `{ok, state?, error?}`: bor bo'lsa yangilaydi (tur + id bo'yicha), yo'q
///   bo'lsa `create` da ochadi (rejalashtirilgani bo'lsa — uning o'rniga
///   darhol);
/// - `schedule {attributes, state, alert, startAt, staleAt?, relevance?}` →
///   `{ok, state?, error?}` — iOS 26+: tizim `startAt` da o'zi ochadi (ilova
///   yopiq bo'lsa ham, push'siz), alert bilan; ko'rinib turgani —
///   yangilanadi, rejalashtirilgani — yangi vaqt bilan qaytadan;
/// - `end {kind, refId, state?, dismissAfter}` → bool — yakunlaydi
///   (`dismissAfter` soniya ekran qulfida qoladi, 0 — darhol yo'qoladi);
/// - `endAll {kinds?}` — darhol yopadi (navbatdagi ochilishlar ham);
/// - `active` → `[{kind, refId, state}]` (`active`, `stale`, `pending`);
/// - `takeOpened` → bosilgan Live Activity (`{kind, id, route}`) yoki null.
///
/// Xato kodlari (`error`): `visibility` (ilova fonda — iOS faqat old fonda
/// ochadi), `denied` (sozlamada o'chiq), `limit` (tizim chegarasi), `gone`
/// (yangilanadigan Live Activity yo'q — surib yopilgan yoki tugagan),
/// `unsupported` (iOS versiyasi), `other`.
///
/// Bir Live Activity (tur + id) bo'yicha hamma amal — yaratish ham —
/// ketma-ket navbatda: darhol `end` + `show` qilinsa, tugamagan eskisi
/// yangilanib keyin yopilmaydi.
///
/// iOS → Dart: `opened` — foydalanuvchi Live Activity'ni (yoki undagi
/// tugmani) bosdi (ma'lumotni Dart `takeOpened` bilan oladi; ilova yopiq
/// bo'lganda ham yo'qolmaydi); `enablement` (bool) — foydalanuvchi
/// sozlamada Live Activity'ni yoqdi yoki o'chirdi.
final class LiveActivityBridge: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  private var channel: FlutterMethodChannel?
  private var pendingOpen: [String: String]?

  /// Har bir Live Activity uchun so'rovlar ketma-ket bajariladi; tugagan
  /// zanjir o'chiriladi (xotirada to'planmaydi).
  private var chains: [String: (id: Int, task: Task<Void, Never>)] = [:]
  private var chainSeq = 0

  /// Sozlamadagi yoqish/o'chirishni kuzatish.
  private var enablementTask: Task<Void, Never>?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = LiveActivityBridge()
    let channel = FlutterMethodChannel(name: "tezkor/live_activity", binaryMessenger: registrar.messenger())
    instance.channel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addSceneDelegate(instance)
    if #available(iOS 16.2, *) {
      instance.watchEnablement()
    }
  }

  deinit {
    enablementTask?.cancel()
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    if call.method == "takeOpened" {
      result(pendingOpen)
      pendingOpen = nil
      return
    }
    guard #available(iOS 16.2, *) else {
      switch call.method {
      case "active": result([])
      case "sync", "schedule": result(Self.failure("unsupported"))
      default: result(false)
      }
      return
    }
    switch call.method {
    case "supported":
      result(ActivityAuthorizationInfo().areActivitiesEnabled)
    case "scheduleSupported":
      if #available(iOS 26.0, *) {
        result(ActivityAuthorizationInfo().areActivitiesEnabled)
      } else {
        result(false)
      }
    case "sync":
      sync(args, result: result)
    case "schedule":
      schedule(args, result: result)
    case "end":
      end(args, result: result)
    case "endAll":
      endAll(args)
      result(nil)
    case "active":
      result(Self.listed())
    #if DEBUG
    case "debugRenderPreviews":
      let samples = args["samples"] as? [[String: Any]] ?? []
      Task { @MainActor in result(LiveActivityPreviews.render(samples)) }
    case "debugOpenURL":
      // Sinov: Live Activity bosilgandek havolani ilovaning o'zi ochadi (iOS
      // uni sahna delegati orqali qaytaradi — `simctl openurl` tasdiq so'raydi).
      if let s = args["url"] as? String, let url = URL(string: s) {
        UIApplication.shared.open(url)
      }
      result(nil)
    case "debugBackgroundWindow":
      // Dizayn sayohati: ilova fonga o'tganda ham ~25 s ishlab tursin
      // (orolni rasmga olish va yangilanishni fonda yuborish uchun).
      var task: UIBackgroundTaskIdentifier = .invalid
      task = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(task) }
      DispatchQueue.main.asyncAfter(deadline: .now() + 25) { UIApplication.shared.endBackgroundTask(task) }
      result(nil)
    #endif
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - ActivityKit

  @available(iOS 16.2, *)
  private func sync(_ args: [String: Any], result: @escaping FlutterResult) {
    let attributes = Self.attributes(args["attributes"] as? [String: Any] ?? [:])
    let content = Self.content(args)
    let alert = Self.alert(args["alert"])
    let create = args["create"] as? Bool ?? true
    let kind = attributes.kind
    let refId = attributes.refId
    enqueue(Self.key(kind, refId)) {
      if let activity = Self.find(kind, refId) {
        if create && Self.isPending(activity) {
          // "Hozir ko'rsat": rejalashtirilgani (hali boshlanmagan) yopiladi,
          // o'rniga darhol ochiladi.
          await activity.end(nil, dismissalPolicy: .immediate)
        } else {
          await activity.update(content, alertConfiguration: alert)
          result(Self.success(activity))
          return
        }
      }
      guard create else {
        // Foydalanuvchi ekran qulfidan surib yopgan (yoki tizim tugatgan) —
        // qayta ochilmaydi.
        result(Self.failure("gone"))
        return
      }
      result(Self.request(attributes, content))
    }
  }

  @available(iOS 16.2, *)
  private func schedule(_ args: [String: Any], result: @escaping FlutterResult) {
    guard #available(iOS 26.0, *) else {
      result(Self.failure("unsupported"))
      return
    }
    guard let start = Self.date(args["startAt"]) else {
      result(Self.failure("other"))
      return
    }
    let attributes = Self.attributes(args["attributes"] as? [String: Any] ?? [:])
    let content = Self.content(args)
    // Rejalashtirilgan ochilish alert'siz bo'lmaydi (ActivityKit talabi).
    let alert =
      Self.alert(args["alert"])
      ?? AlertConfiguration(title: LocalizedStringResource(stringLiteral: attributes.headline), body: "", sound: .default)
    let kind = attributes.kind
    let refId = attributes.refId
    enqueue(Self.key(kind, refId)) {
      if let activity = Self.find(kind, refId) {
        guard Self.isPending(activity) else {
          // Allaqachon ko'rinib turibdi — faqat yangilanadi.
          await activity.update(content)
          result(Self.success(activity))
          return
        }
        // Boshlanish vaqti o'zgargan bo'lishi mumkin — qaytadan.
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      guard ActivityAuthorizationInfo().areActivitiesEnabled else {
        result(Self.failure("denied"))
        return
      }
      guard start.timeIntervalSinceNow > 1 else {
        // Vaqti kelgan — darhol.
        result(Self.request(attributes, content))
        return
      }
      do {
        let activity = try Activity.request(
          attributes: attributes,
          content: content,
          pushType: nil,
          style: .standard,
          alertConfiguration: alert,
          start: start
        )
        result(Self.success(activity))
      } catch {
        result(Self.failure(Self.errorCode(error)))
      }
    }
  }

  @available(iOS 16.2, *)
  private func end(_ args: [String: Any], result: @escaping FlutterResult) {
    let kind = Self.str(args["kind"])
    let refId = Self.str(args["refId"])
    let content = (args["state"] as? [String: Any]).map { ActivityContent(state: Self.state($0), staleDate: nil) }
    let after = (args["dismissAfter"] as? NSNumber)?.doubleValue ?? 0
    enqueue(Self.key(kind, refId)) {
      guard let activity = Self.find(kind, refId) else {
        result(false)
        return
      }
      // Rejalashtirilgani (hali ko'rinmagan) ekran qulfida qolmaydi.
      let policy: ActivityUIDismissalPolicy =
        after > 0 && !Self.isPending(activity) ? .after(Date().addingTimeInterval(after)) : .immediate
      await activity.end(content, dismissalPolicy: policy)
      result(true)
    }
  }

  /// Hammasini (yoki [kinds] turlarini) darhol yopadi: ekran qulfida
  /// yakuniy holatda turganlarini ham, navbatda ochilayotganlarini ham.
  @available(iOS 16.2, *)
  private func endAll(_ args: [String: Any]) {
    let kinds = (args["kinds"] as? [String]).map(Set.init)
    var keys = Set(chains.keys)
    for activity in Activity<TezkorActivityAttributes>.activities {
      keys.insert(Self.key(activity.attributes.kind, activity.attributes.refId))
    }
    for key in keys {
      let kind = String(key.prefix { $0 != ":" })
      guard kinds?.contains(kind) ?? true else { continue }
      enqueue(key) {
        for activity in Activity<TezkorActivityAttributes>.activities
        where Self.key(activity.attributes.kind, activity.attributes.refId) == key {
          await activity.end(nil, dismissalPolicy: .immediate)
        }
      }
    }
  }

  @available(iOS 16.2, *)
  private static func request(
    _ attributes: TezkorActivityAttributes,
    _ content: ActivityContent<TezkorActivityAttributes.ContentState>
  ) -> [String: Any] {
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return failure("denied") }
    do {
      let activity = try Activity.request(attributes: attributes, content: content, pushType: nil)
      return success(activity)
    } catch {
      // Masalan, ilova fonda (`visibility`) yoki tizim limiti (`limit`) —
      // Dart sababini biladi va mos ravishda qayta urinadi.
      return failure(errorCode(error))
    }
  }

  private func enqueue(_ key: String, _ work: @escaping @MainActor () async -> Void) {
    chainSeq &+= 1
    let id = chainSeq
    let previous = chains[key]?.task
    let task = Task { @MainActor [weak self] in
      await previous?.value
      await work()
      if let self, self.chains[key]?.id == id {
        self.chains[key] = nil
      }
    }
    chains[key] = (id, task)
  }

  @available(iOS 16.2, *)
  private func watchEnablement() {
    guard enablementTask == nil else { return }
    let info = ActivityAuthorizationInfo()
    enablementTask = Task { @MainActor [weak self] in
      var last = info.areActivitiesEnabled
      for await enabled in info.activityEnablementUpdates {
        guard enabled != last else { continue }
        last = enabled
        self?.channel?.invokeMethod("enablement", arguments: enabled)
      }
    }
  }

  /// Ko'rinib turgan, eskirgan va rejalashtirilgan (iOS 26+) Live
  /// Activity'lar; yakunlanganlari — yo'q.
  @available(iOS 16.2, *)
  private static func find(_ kind: String, _ refId: String) -> Activity<TezkorActivityAttributes>? {
    Activity<TezkorActivityAttributes>.activities.first {
      $0.attributes.kind == kind && $0.attributes.refId == refId && stateName($0) != nil
    }
  }

  @available(iOS 16.2, *)
  private static func listed() -> [[String: String]] {
    Activity<TezkorActivityAttributes>.activities.compactMap { activity in
      guard let state = stateName(activity) else { return nil }
      return ["kind": activity.attributes.kind, "refId": activity.attributes.refId, "state": state]
    }
  }

  @available(iOS 16.2, *)
  private static func stateName(_ activity: Activity<TezkorActivityAttributes>) -> String? {
    switch activity.activityState {
    case .active: return "active"
    case .stale: return "stale"
    default: return isPending(activity) ? "pending" : nil
    }
  }

  @available(iOS 16.2, *)
  private static func isPending(_ activity: Activity<TezkorActivityAttributes>) -> Bool {
    if #available(iOS 26.0, *) {
      return activity.activityState == .pending
    }
    return false
  }

  @available(iOS 16.2, *)
  private static func success(_ activity: Activity<TezkorActivityAttributes>) -> [String: Any] {
    ["ok": true, "state": stateName(activity) ?? "active"]
  }

  private static func failure(_ code: String) -> [String: Any] { ["ok": false, "error": code] }

  @available(iOS 16.2, *)
  private static func errorCode(_ error: Error) -> String {
    guard let e = error as? ActivityAuthorizationError else { return "other" }
    switch e {
    case .visibility: return "visibility"
    case .denied: return "denied"
    case .globalMaximumExceeded, .targetMaximumExceeded: return "limit"
    case .unsupported, .unsupportedTarget: return "unsupported"
    default: return "other"
    }
  }

  private static func key(_ kind: String, _ refId: String) -> String { "\(kind):\(refId)" }

  // MARK: - Bosilganda (tezkorhimoya://live?kind=&id=&route=)

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    URLContexts.contains { open($0.url) }
  }

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    // Faqat ko'rib chiqiladi — ulanishni boshqa delegatlarga qoldiradi.
    connectionOptions?.urlContexts.forEach { _ = open($0.url) }
    return false
  }

  private func open(_ url: URL) -> Bool {
    guard url.scheme == "tezkorhimoya", url.host == "live" else { return false }
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    var payload: [String: String] = [:]
    for name in ["kind", "id", "route"] {
      payload[name] = items.first { $0.name == name }?.value ?? ""
    }
    pendingOpen = payload
    channel?.invokeMethod("opened", arguments: nil)
    return true
  }

  // MARK: - Dart xaritasidan o'qish

  static func str(_ v: Any?) -> String { v as? String ?? "" }

  static func date(_ v: Any?) -> Date? {
    guard let n = v as? NSNumber else { return nil }
    return Date(timeIntervalSince1970: n.doubleValue / 1000)
  }

  @available(iOS 16.2, *)
  static func content(_ args: [String: Any]) -> ActivityContent<TezkorActivityAttributes.ContentState> {
    ActivityContent(
      state: state(args["state"] as? [String: Any] ?? [:]),
      staleDate: date(args["staleAt"]),
      relevanceScore: (args["relevance"] as? NSNumber)?.doubleValue ?? 0
    )
  }

  @available(iOS 16.2, *)
  static func alert(_ v: Any?) -> AlertConfiguration? {
    guard let a = v as? [String: Any] else { return nil }
    return AlertConfiguration(
      title: LocalizedStringResource(stringLiteral: str(a["title"])),
      body: LocalizedStringResource(stringLiteral: str(a["body"])),
      sound: .default
    )
  }

  @available(iOS 16.2, *)
  static func attributes(_ m: [String: Any]) -> TezkorActivityAttributes {
    let actions = (m["actions"] as? [[String: Any]] ?? []).prefix(2).map {
      TezkorActivityAttributes.Action(label: str($0["label"]), route: str($0["route"]))
    }
    return TezkorActivityAttributes(
      kind: str(m["kind"]),
      refId: str(m["refId"]),
      appName: str(m["appName"]),
      headline: str(m["headline"]),
      steps: m["steps"] as? [String] ?? [],
      route: str(m["route"]),
      staleText: str(m["staleText"]),
      actions: Array(actions)
    )
  }

  @available(iOS 16.2, *)
  static func state(_ m: [String: Any]) -> TezkorActivityAttributes.ContentState {
    var s = TezkorActivityAttributes.ContentState(phase: str(m["phase"]), title: str(m["title"]))
    s.subtitle = str(m["subtitle"])
    s.badge = str(m["badge"])
    s.person = str(m["person"])
    s.startedAt = date(m["startedAt"])
    s.endsAt = date(m["endsAt"])
    s.step = (m["step"] as? NSNumber)?.intValue ?? -1
    s.muted = m["muted"] as? Bool ?? false
    s.video = m["video"] as? Bool ?? false
    s.count = (m["count"] as? NSNumber)?.intValue ?? 0
    s.timerLabel = str(m["timerLabel"])
    s.countLabel = str(m["countLabel"])
    s.pausedAt = date(m["pausedAt"])
    return s
  }
}

#if DEBUG
/// Dizayn tekshiruvi: Live Activity ko'rinishlarini PNG qiladi
/// (`LAPreviewSheet` — `LiveActivityViews.swift`). Namunalarni integratsiya
/// testi beradi (`integration_test/live_activity_tour_test.dart`).
enum LiveActivityPreviews {
  @MainActor
  static func render(_ samples: [[String: Any]]) -> [String] {
    guard #available(iOS 16.2, *) else { return [] }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("la_previews", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    var out: [String] = []
    for sample in samples {
      let model = LiveModel(
        attributes: LiveActivityBridge.attributes(sample["attributes"] as? [String: Any] ?? [:]),
        state: LiveActivityBridge.state(sample["state"] as? [String: Any] ?? [:]),
        isStale: sample["isStale"] as? Bool ?? false
      )
      let renderer = ImageRenderer(content: LAPreviewSheet(model: model))
      renderer.scale = 3
      guard let data = renderer.uiImage?.pngData() else { continue }
      let url = dir.appendingPathComponent("\(LiveActivityBridge.str(sample["name"])).png")
      if (try? data.write(to: url)) != nil { out.append(url.path) }
    }
    return out
  }
}
#endif
