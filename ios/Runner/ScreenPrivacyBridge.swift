import Flutter
import UIKit

/// Hujjat namunasini ekran rasmi, ekran yozuvi va uzatishdan himoya qilish.
/// Kanal: `tezkor/screen_privacy` (Dart: `lib/core/platform/screen_privacy_channel.dart`).
///
/// iOS'da ekran rasmini taqiqlovchi ochiq API yo'q. Usul (screen_protector /
/// ScreenProtectorKit va boshqalar ishlatadigan, faqat ochiq API):
/// `isSecureTextEntry` yoqilgan `UITextField` ning ichki chizish ko'rinishini
/// (`_UITextLayoutCanvasView`) tizim ekran rasmi, ekran yozuvi, AirPlay va
/// QuickTime uzatishda chizmaydi. Flutter ko'rinishi (`FlutterView`) shu ichki
/// ko'rinishning ichiga ko'chiriladi: telefon ekranida hammasi odatdagidek,
/// rasm va yozuvda esa bo'sh. Kafolat emas — har yangi iOS'da qurilmada tekshiriladi.
///
/// - Faqat Dart so'raganda (himoyalangan sahifa ko'rinib turganda) o'rnatiladi va
///   o'chirilganda asl holiga qaytariladi — ilovaning qolgan qismi (klaviatura,
///   pastki menyu, qo'ng'iroq, ulashish oynasi) o'zgarmagan ierarxiyada ishlaydi.
///   Faqat qatlamni ko'chirish (oyna yoki Flutter qatlami) ishlatilmaydi: iOS 27
///   simulyatorida Flutter ko'rinishi oynadan uzilib, ilova qora qolgan;
///   oyna qatlami esa ba'zi qurilmalarda yiqilishga olib kelgan
///   (flutter_screenshot_blocker 1.0.3).
/// - Himoya yoqiq paytda har kadr oldidan (Core Animation yuborishidan oldingi
///   runloop kuzatuvchisi) hammasi joyida ekani tekshiriladi: UIKit Flutter
///   ko'rinishini qayta joylasa (to'liq ekranli oyna yopilganda), himoyasiz
///   kadr chiqmasdan qayta o'rnatiladi. O'rnatib bo'lmasa (ichki ko'rinish
///   nomi bo'yicha topilmadi, joylashuv mos emas yoki bosish Flutter'ga
///   yetmaydi) — asl holiga qaytadi va Dart'ga `secure: false` aytiladi (Dart
///   matnni yashiradi, "Qayta urinish").
/// - Ekran yozilayotgan yoki uzatilayotgan bo'lsa — `captured` (Dart matn
///   o'rnida tushuntirish ko'rsatadi); ekran rasmi olingach — `screenshot`.
/// - Ilova fonga o'tganda — ko'k parda (ilovalar almashtirgichi rasmi uchun).
///
/// Dart → iOS: `setSecure {on}` → `{secure, layer, captured}`.
/// iOS → Dart: `captured {captured}`, `screenshot`, `secure {secure}`.
/// Hech narsa log qilinmaydi.
final class ScreenPrivacyBridge: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  private let registrar: FlutterPluginRegistrar
  private var channel: FlutterMethodChannel?

  /// Dart himoya so'radi (himoyalangan sahifa ko'rinib turibdi).
  private var wanted = false
  private var shield: SecureCanvasShield?

  /// Flutter ko'rinishi oynada turib o'rnatib bo'lmadi — Dart qayta so'raguncha urinilmaydi.
  private var installFailed = false

  /// Dart'ga oxirgi aytilgan himoya holati.
  private var reported = false
  private var lastCaptured = false
  private var lastCaptureCheck: CFTimeInterval = 0
  private var observer: CFRunLoopObserver?
  private var cover: UIView?

  /// Ekran yozuvi holati shuncha vaqtda bir marta tekshiriladi (bildirishnomadan tashqari).
  private static let captureInterval: CFTimeInterval = 0.25

  /// Core Animation kadrni shu tartibda yuboradi; tekshiruv undan oldin.
  private static let commitOrder: CFIndex = 2_000_000

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    super.init()
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = ScreenPrivacyBridge(registrar: registrar)
    let channel = FlutterMethodChannel(name: "tezkor/screen_privacy", binaryMessenger: registrar.messenger())
    instance.channel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addSceneDelegate(instance)
    let center = NotificationCenter.default
    center.addObserver(
      instance, selector: #selector(captureChanged(_:)),
      name: UIScreen.capturedDidChangeNotification, object: nil)
    center.addObserver(
      instance, selector: #selector(screenshotTaken(_:)),
      name: UIApplication.userDidTakeScreenshotNotification, object: nil)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setSecure":
      let on = ((call.arguments as? [String: Any])?["on"] as? Bool) ?? false
      result(setSecure(on))
    #if DEBUG
    case "debugState":
      // Simulyator sayohati: himoya o'rnatilgan, joyida, bosish Flutter'ga yetadimi.
      let content = flutterView()
      var hit = "nil"
      if let content, let window = content.window {
        let point = CGPoint(x: window.bounds.midX, y: window.bounds.midY)
        if let view = window.hitTest(point, with: nil) {
          hit = view === content || view.isDescendant(of: content) ? "flutter" : String(describing: type(of: view))
        }
      }
      result([
        "wanted": wanted,
        "installed": shield != nil,
        "intact": shield?.intact ?? false,
        "canvas": shield?.canvasName ?? "",
        "cover": cover != nil,
        "failed": installFailed,
        "last": SecureCanvasShield.lastResult,
        "content": content.map { String(describing: type(of: $0)) } ?? "nil",
        "contentInWindow": content?.window != nil,
        "contentSuper": content?.superview.map { String(describing: type(of: $0)) } ?? "nil",
        "contentFrame": content.map { NSCoder.string(for: $0.convert($0.bounds, to: nil)) } ?? "",
        "hit": hit,
      ])
    case "debugSnapshot":
      // Ilova ichidan render server orqali oyna rasmi (`drawHierarchy`): himoyalangan
      // ichki ko'rinish chiqarib tashlansa — Flutter qismi bir xil rangda (bo'sh).
      let label = ((call.arguments as? [String: Any])?["label"] as? String) ?? "snapshot"
      result(debugSnapshot(label: label))
    #endif
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  #if DEBUG
  /// Oyna rasmini `tmp/la_previews/screen_privacy_<label>.png` ga saqlaydi va
  /// Flutter qismidagi ranglar sonini qaytaradi (1–2 — bo'sh).
  private func debugSnapshot(label: String) -> [String: Any] {
    guard let window = flutterView()?.window else { return ["error": "no window"] }
    let bounds = window.bounds
    let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
      _ = window.drawHierarchy(in: bounds, afterScreenUpdates: true)
    }
    var colors = Set<UInt32>()
    if let cg = image.cgImage {
      let width = cg.width, height = cg.height
      var pixels = [UInt8](repeating: 0, count: width * height * 4)
      pixels.withUnsafeMutableBytes { buffer in
        guard let base = buffer.baseAddress, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
      }
      // Holat qatoridan pastdagi to'r: 24 × 48 nuqta.
      for row in 0..<48 {
        let y = height / 8 + row * (height * 7 / 8 - 1) / 48
        for col in 0..<24 {
          let x = col * (width - 1) / 23
          let i = (y * width + x) * 4
          colors.insert(UInt32(pixels[i]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i + 2]))
        }
      }
    }
    var path = ""
    if let data = image.pngData() {
      let dir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("la_previews")
      try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      let file = dir.appendingPathComponent("screen_privacy_\(label).png")
      if (try? data.write(to: file)) != nil { path = file.path }
    }
    return ["colors": colors.count, "path": path]
  }
  #endif

  // MARK: - Himoya

  private func setSecure(_ on: Bool) -> [String: Any] {
    wanted = on
    if on {
      installFailed = false
      if shield?.intact != true { reinstall() }
      startWatching()
      reported = shield != nil
      lastCaptured = isCaptured()
      lastCaptureCheck = CACurrentMediaTime()
      return ["secure": reported, "layer": reported, "captured": lastCaptured]
    }
    stopWatching()
    shield?.restore()
    shield = nil
    reported = false
    lastCaptured = false
    removeCover()
    return ["secure": false, "layer": true, "captured": false]
  }

  /// Eskisini asl holiga qaytarib, yangisini o'rnatadi. Flutter ko'rinishi
  /// oynada bo'lmasa (to'liq ekranli oyna ostida) — o'rnatilmaydi, keyin urinadi.
  private func reinstall() {
    shield?.restore()
    shield = nil
    guard let content = flutterView() else { return }
    shield = SecureCanvasShield.install(over: content)
    installFailed = shield == nil
  }

  /// Har kadr oldidan: himoya joyidami (bo'lmasa — qayta o'rnatiladi) va
  /// ekran yozuvi holati.
  private func check() {
    guard wanted else { return }
    if shield?.intact != true && !installFailed {
      reinstall()
      if shield != nil || installFailed { report(shield != nil) }
    }
    let now = CACurrentMediaTime()
    if now - lastCaptureCheck >= Self.captureInterval {
      lastCaptureCheck = now
      pushCaptured()
    }
  }

  private func report(_ secure: Bool) {
    guard secure != reported else { return }
    reported = secure
    channel?.invokeMethod("secure", arguments: ["secure": secure])
  }

  private func startWatching() {
    guard observer == nil else { return }
    let activities = CFRunLoopActivity.beforeWaiting.rawValue | CFRunLoopActivity.exit.rawValue
    let created = CFRunLoopObserverCreateWithHandler(
      kCFAllocatorDefault, activities, true, Self.commitOrder - 1000
    ) { [weak self] _, _ in
      self?.check()
    }
    guard let created else { return }
    CFRunLoopAddObserver(CFRunLoopGetMain(), created, .commonModes)
    observer = created
  }

  private func stopWatching() {
    guard let observer else { return }
    CFRunLoopObserverInvalidate(observer)
    self.observer = nil
  }

  /// Flutter ko'rinishi (faqat oynada bo'lsa).
  private func flutterView() -> UIView? {
    if let view = registrar.viewController?.viewIfLoaded, view.window != nil { return view }
    for scene in UIApplication.shared.connectedScenes {
      guard let windowScene = scene as? UIWindowScene else { continue }
      for window in windowScene.windows {
        if let root = window.rootViewController as? FlutterViewController,
           let view = root.viewIfLoaded, view.window != nil {
          return view
        }
      }
    }
    return nil
  }

  // MARK: - Ekran yozuvi va ekran rasmi

  private func isCaptured() -> Bool {
    guard let scene = flutterView()?.window?.windowScene else { return false }
    if #available(iOS 17.0, *) {
      return scene.traitCollection.sceneCaptureState == .active
    }
    return scene.screen.isCaptured
  }

  private func pushCaptured() {
    guard wanted else { return }
    let now = isCaptured()
    guard now != lastCaptured else { return }
    lastCaptured = now
    channel?.invokeMethod("captured", arguments: ["captured": now])
  }

  @objc private func captureChanged(_ note: Notification) {
    pushCaptured()
  }

  @objc private func screenshotTaken(_ note: Notification) {
    guard wanted else { return }
    channel?.invokeMethod("screenshot", arguments: nil)
  }

  // MARK: - Sahna (fon pardasi)

  func sceneDidEnterBackground(_ scene: UIScene) {
    // Ilovalar almashtirgichi rasmi shu metod qaytgandan keyin olinadi.
    guard wanted, cover == nil, let window = flutterView()?.window else { return }
    let view = PrivacyCoverView(frame: window.bounds)
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(view)
    cover = view
  }

  func sceneWillEnterForeground(_ scene: UIScene) {
    removeCover()
  }

  func sceneDidBecomeActive(_ scene: UIScene) {
    removeCover()
    guard wanted else { return }
    check()
    pushCaptured()
  }

  private func removeCover() {
    cover?.removeFromSuperview()
    cover = nil
  }
}

/// Himoyalangan konteyner: yashirin parol maydonining ichki chizish
/// ko'rinishi (`_UITextLayoutCanvasView`, tizim uni ekran rasmi va yozuvda
/// chizmaydi) Flutter ko'rinishi turgan joyga qo'yiladi va Flutter ko'rinishi
/// uning ichiga ko'chiriladi. Ko'rinishlar va qatlamlar ierarxiyasi izchil
/// qoladi: faqat qatlamni ko'chirish (`addSublayer`) iOS 27 da Flutter
/// ko'rinishini oynadan uzib qo'yadi (simulyatorda tekshirilgan — ilova qora).
private final class SecureCanvasShield {
  private let field: SecureField
  private let canvas: UIView
  private weak var content: UIView?
  private weak var container: UIView?

  /// Flutter ko'rinishining asl tartib raqami (zaxira qaytarish uchun).
  private let index: Int

  /// Oxirgi o'rnatish natijasi (faqat tekshiruv uchun: bosqich va sababi).
  private(set) static var lastResult = ""

  private init(field: SecureField, canvas: UIView, content: UIView, container: UIView, index: Int) {
    self.field = field
    self.canvas = canvas
    self.content = content
    self.container = container
    self.index = index
  }

  /// O'rnatadi. Bo'lmasa (ichki ko'rinish topilmadi, joylashuv mos emas) —
  /// hamma narsa asl holiga qaytariladi va nil.
  static func install(over content: UIView) -> SecureCanvasShield? {
    guard content.window != nil, let container = content.superview,
          let index = container.subviews.firstIndex(of: content)
    else {
      lastResult = "container: window=\(content.window != nil) superview=\(name(content.superview))"
      return nil
    }
    let field = SecureField(frame: .zero)
    field.isSecureTextEntry = true
    field.layoutIfNeeded()
    guard let canvas = canvasView(in: field) else {
      lastResult = "noCanvas: subviews=\(field.subviews.map { name($0) }) sublayers=\(field.layer.sublayers?.count ?? 0)"
      return nil
    }
    // Qatlamlar ko'chganda hech narsa animatsiya qilinmasin.
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    defer { CATransaction.commit() }
    let frame = content.frame
    canvas.transform = .identity
    canvas.frame = frame
    canvas.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    canvas.translatesAutoresizingMaskIntoConstraints = true
    canvas.isHidden = false
    canvas.alpha = 1
    canvas.clipsToBounds = false
    // Maydonning o'z bosish/tanlash ishlovchilari Flutter'ga xalaqit bermasin;
    // ichidagi Flutter bosiladi va ekran o'quvchiga ko'rinadi.
    canvas.gestureRecognizers?.forEach { $0.isEnabled = false }
    canvas.isUserInteractionEnabled = true
    canvas.isAccessibilityElement = false
    canvas.accessibilityElementsHidden = false
    container.insertSubview(canvas, belowSubview: content)
    canvas.addSubview(content)
    content.frame = canvas.bounds
    // Ekran o'quvchi (VoiceOver) Flutter elementlarigacha yetsin.
    canvas.accessibilityElements = [content]
    let shield = SecureCanvasShield(field: field, canvas: canvas, content: content, container: container, index: index)
    let placed = content.convert(content.bounds, to: container)
    guard shield.intact, Self.same(placed, frame) else {
      lastResult = "placed: intact=\(shield.intact) window=\(content.window != nil) super=\(name(content.superview)) "
        + "canvasSuper=\(name(canvas.superview)) placed=\(placed) frame=\(frame)"
      shield.restore()
      return nil
    }
    // Bosish Flutter'ga yetadimi (release'da ham): ichki ko'rinish boshqa iOS'da
    // bosishni o'zi yutsa, sahifa "muzlab" qolardi (orqaga ham chiqib bo'lmasdi) —
    // o'rniga asl holiga qaytariladi va Dart xato kartasini ko'rsatadi.
    let probe = CGPoint(x: canvas.bounds.midX, y: canvas.bounds.midY)
    guard let hit = canvas.hitTest(probe, with: nil), hit === content || hit.isDescendant(of: content) else {
      lastResult = "hitTest: \(name(canvas.hitTest(probe, with: nil)))"
      shield.restore()
      return nil
    }
    lastResult = "ok: canvas=\(name(canvas)) frame=\(frame)"
    return shield
  }

  /// Hammasi joyida: Flutter ko'rinishi ichki ko'rinishda, u asl joyida, oynada.
  var intact: Bool {
    guard let content, let container, content.window != nil else { return false }
    return content.superview === canvas && canvas.superview === container
  }

  var canvasName: String { Self.name(canvas) }

  /// Asl holiga qaytaradi: Flutter ko'rinishi ichki ko'rinish turgan joyga
  /// (o'sha o'lcham bilan), ichki ko'rinish olib tashlanadi. Flutter
  /// ko'rinishini tizim o'zi boshqa joyga qo'ygan bo'lsa — tegilmaydi.
  func restore() {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    defer { CATransaction.commit() }
    if let content, content.superview === canvas {
      let frame = content.frame
      if let host = canvas.superview {
        host.insertSubview(content, aboveSubview: canvas)
        content.frame = canvas.convert(frame, to: host)
      } else if let container {
        // Ichki ko'rinish ierarxiyadan chiqib ketgan: Flutter asl joyiga.
        container.insertSubview(content, at: min(index, container.subviews.count))
        content.frame = container.bounds
      }
    }
    canvas.removeFromSuperview()
  }

  /// Parol maydonining himoyalangan ichki ko'rinishi — faqat nomi "CanvasView"
  /// bo'lsa (iOS 15+ `_UITextLayoutCanvasView`, eskisi `_UITextFieldCanvasView`).
  /// Taxmin qilinmaydi (masalan, "oxirgi ichki qatlam"): bunday ko'rinish
  /// ekran rasmidan himoyalangani kafolatlanmaydi. Topilmasa — nil:
  /// o'rnatilmaydi, Dart'ga `secure: false`, matn ko'rsatilmaydi ("Qayta urinish").
  private static func canvasView(in field: UITextField) -> UIView? {
    field.subviews.first(where: { name($0).contains("CanvasView") })
  }

  private static func same(_ a: CGRect, _ b: CGRect) -> Bool {
    abs(a.minX - b.minX) < 0.5 && abs(a.minY - b.minY) < 0.5
      && abs(a.width - b.width) < 0.5 && abs(a.height - b.height) < 0.5
  }

  private static func name(_ view: UIView?) -> String {
    view.map { String(describing: type(of: $0)) } ?? "nil"
  }
}

/// Yashirin parol maydoni: fokus olmaydi, bosilmaydi, ekran o'quvchiga
/// ko'rinmaydi, parolni avtomatik to'ldirish/saqlash taklif qilinmaydi.
private final class SecureField: UITextField {
  override init(frame: CGRect) {
    super.init(frame: frame)
    isUserInteractionEnabled = false
    isAccessibilityElement = false
    accessibilityElementsHidden = true
    backgroundColor = .clear
    borderStyle = .none
    textContentType = .oneTimeCode
    autocorrectionType = .no
    autocapitalizationType = .none
    spellCheckingType = .no
    // Tema almashganda ichki qatlam qayta yasalmasin (screen_protector tajribasi).
    overrideUserInterfaceStyle = .light
  }

  required init?(coder: NSCoder) {
    return nil
  }

  override var canBecomeFirstResponder: Bool { false }
  override var canBecomeFocused: Bool { false }
}

/// Fon pardasi: brend ko'ki gradienti va oq qalqon (ilovalar almashtirgichi uchun).
private final class PrivacyCoverView: UIView {
  override class var layerClass: AnyClass { CAGradientLayer.self }

  override init(frame: CGRect) {
    super.init(frame: frame)
    isUserInteractionEnabled = true
    accessibilityElementsHidden = true
    if let gradient = layer as? CAGradientLayer {
      gradient.colors = [
        UIColor(red: 0, green: 0x55 / 255.0, blue: 0xF0 / 255.0, alpha: 1).cgColor,
        UIColor(red: 0, green: 0x3F / 255.0, blue: 0xB2 / 255.0, alpha: 1).cgColor,
      ]
      gradient.startPoint = CGPoint(x: 0.5, y: 0)
      gradient.endPoint = CGPoint(x: 0.5, y: 1)
    }
    guard let image = UIImage(named: "LogoMark")?.withRenderingMode(.alwaysTemplate) else { return }
    let mark = UIImageView(image: image)
    mark.tintColor = .white
    mark.contentMode = .scaleAspectFit
    mark.translatesAutoresizingMaskIntoConstraints = false
    addSubview(mark)
    NSLayoutConstraint.activate([
      mark.centerXAnchor.constraint(equalTo: centerXAnchor),
      mark.centerYAnchor.constraint(equalTo: centerYAnchor),
      mark.heightAnchor.constraint(equalToConstant: 56),
      mark.widthAnchor.constraint(equalTo: mark.heightAnchor, multiplier: 460.0 / 512.0),
    ])
  }

  required init?(coder: NSCoder) {
    return nil
  }
}
